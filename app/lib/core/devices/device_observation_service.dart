import 'dart:async';

import 'package:adb/adb.dart';
import 'package:fscrcpy/core/companion/companion_exception.dart';
import 'package:fscrcpy/core/companion/companion_service.dart';
import 'package:fscrcpy/core/companion/companion_update.dart';
import 'package:fscrcpy/core/devices/device_assessment.dart';
import 'package:fscrcpy/core/devices/device_calls.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/devices/device_notifications.dart';
import 'package:fscrcpy/core/devices/device_observation.dart';
import 'package:fscrcpy/core/devices/device_record_storage.dart';
import 'package:fscrcpy/core/devices/models/observed_device_snapshot.dart';
import 'package:fscrcpy/core/devices/models/device_observation_event.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/core/settings/app_text.dart';
import 'package:fscrcpy/core/devices/models/device_record.dart';

DeviceNotificationsSnapshot _unknownNotifications(
  String device,
  DeviceObservationPhase phase,
  String reason,
) => DeviceNotificationsSnapshot(
  deviceId: device,
  status: phase == .stopped ? .stopped : .unknown,
  reason: reason,
);

DeviceCallsSnapshot _unknownCalls(
  String device,
  DeviceObservationPhase phase,
  String reason,
) => DeviceCallsSnapshot(
  deviceId: device,
  status: phase == .stopped ? .stopped : .unknown,
  reason: reason,
);

DeviceCapability _unknownCapability(
  DeviceFeature feature,
  DeviceObservationPhase phase,
  AppText reason,
) => DeviceCapability(
  feature: feature,
  status: phase == .stopped ? .stopped : .unknown,
  reason: reason,
);

final class _Observation {
  _Observation(this.device, this.wanted)
    : phase = wanted ? .waitingConnection : .stopped {
    clear(
      AppText(
        'sysDeviceObservationNotStarted',
        (l10n) => l10n.sysDeviceObservationNotStarted,
      ),
    );
  }
  final String device;
  bool wanted;
  bool intentCommitted = true;
  DeviceObservationPhase phase;
  int epoch = 0, failures = 0;
  DeviceConnection? connection;
  AdbCancellation? operation;
  AdbCancellation admission = AdbCancellation();
  Timer? retry;
  final revisions = <CompanionObservationSection, int>{
    .notifications: 0,
    .calls: 0,
  };
  late DeviceNotificationsSnapshot notifications;
  late DeviceCallsSnapshot calls;
  late DeviceCapability notificationCapability, callCapability;
  bool get limited =>
      notifications.status == .limited || calls.status == .limited;

  void clear(AppText reason) {
    for (final section in revisions.keys) {
      revisions[section] = revisions[section]! + 1;
    }
    notifications = _unknownNotifications(device, phase, '$reason');
    calls = _unknownCalls(device, phase, '$reason');
    notificationCapability = _unknownCapability(.notifications, phase, reason);
    callCapability = _unknownCapability(.calls, phase, reason);
  }

  void invalidate(AppText reason) {
    epoch++;
    retry?.cancel();
    retry = null;
    operation?.cancel();
    operation = null;
    admission.cancel();
    admission = AdbCancellation();
    phase = wanted ? .waitingConnection : .stopped;
    clear(reason);
  }
}

/// 设备记录持久化观察意图，本对象只持有本次连接的监听和快照。
/// 列表与状态读取不会部署服务；通知动作必须属于当前实时观察代次。
final class DeviceObservationService
    implements DeviceObservation, DeviceCalls, DeviceNotifications {
  DeviceObservationService({
    required this.companion,
    required this.records,
    required this.onChanged,
  }) {
    _subscription = companion.updates.listen(_update);
  }
  final CompanionService companion;
  final DeviceRecordStorage records;
  final void Function(DeviceObservationEvent) onChanged;
  late final StreamSubscription<CompanionUpdate> _subscription;
  final _observations = <String, _Observation>{};
  final _tails = <String, Future<void>>{};
  final _tasks = <Future<void>>{};
  bool _closed = false, _paused = false;
  Future<void>? _closing;

  DeviceRecord _record(String device) => records.current.devices.firstWhere(
    (record) => record.id == device,
    orElse: () =>
        throw CompanionException('not_found', l10n.sysDeviceLocalRecordGone),
  );
  _Observation _state(String device) => _observations.putIfAbsent(
    device,
    () => _Observation(device, _record(device).observationWanted),
  );
  bool _valid(
    String device,
    _Observation state,
    int epoch,
    DeviceConnection connection,
  ) =>
      !_closed &&
      !_paused &&
      identical(_observations[device], state) &&
      state.epoch == epoch &&
      identical(state.connection, connection) &&
      identical(companion.currentConnection(device), connection) &&
      companion.hasActive(device);

  DeviceObservationSnapshot currentSnapshot(String device) {
    _record(device);
    final state = _state(device);
    final live =
        !_closed &&
        !_paused &&
        state.connection != null &&
        identical(companion.currentConnection(device), state.connection) &&
        companion.hasActive(device);
    final phase =
        !live &&
            {
              DeviceObservationPhase.observing,
              DeviceObservationPhase.limited,
            }.contains(state.phase)
        ? (companion.currentConnection(device) == null
              ? DeviceObservationPhase.waitingConnection
              : DeviceObservationPhase.failed)
        : state.phase;
    return DeviceObservationSnapshot(
      deviceId: device,
      wanted: state.wanted,
      phase: phase,
      generation: state.epoch,
      notificationsLive:
          live &&
          {
            DeviceObservationPhase.observing,
            DeviceObservationPhase.limited,
          }.contains(phase) &&
          state.notifications.live,
      callsLive:
          live &&
          {
            DeviceObservationPhase.observing,
            DeviceObservationPhase.limited,
          }.contains(phase) &&
          state.calls.live,
    );
  }

  List<DeviceObservationSnapshot> currentSnapshots() => [
    for (final record in records.current.devices) currentSnapshot(record.id),
  ];

  List<ObservedDeviceSnapshot> currentObservedDevices() => [
    for (final observation in currentSnapshots()) _observedDevice(observation),
  ];

  ObservedDeviceSnapshot _observedDevice(
    DeviceObservationSnapshot observation,
  ) => ObservedDeviceSnapshot(
    observation: observation,
    notifications: _currentNotifications(observation),
    calls: _currentCalls(observation),
  );

  DeviceNotificationsSnapshot _currentNotifications(
    DeviceObservationSnapshot snapshot,
  ) {
    final state = _state(snapshot.deviceId);
    return snapshot.phase != state.phase
        ? _unknownNotifications(
            snapshot.deviceId,
            snapshot.phase,
            l10n.sysDeviceObservationStale,
          )
        : state.notifications;
  }

  DeviceCallsSnapshot _currentCalls(DeviceObservationSnapshot snapshot) {
    final state = _state(snapshot.deviceId);
    return snapshot.phase != state.phase
        ? _unknownCalls(
            snapshot.deviceId,
            snapshot.phase,
            l10n.sysDeviceObservationStale,
          )
        : state.calls;
  }

  /// 当前连接的只读功能事实；保留远端控制能力限制，不部署或发起新观察。
  List<DeviceCapability> currentCapabilities(String device) {
    final snapshot = currentSnapshot(device);
    final state = _state(device);
    return List.unmodifiable([
      if (snapshot.phase == state.phase) ...[
        state.notificationCapability,
        state.callCapability,
      ] else
        for (final feature in [
          DeviceFeature.notifications,
          DeviceFeature.calls,
        ])
          _unknownCapability(
            feature,
            snapshot.phase,
            AppText(
              'sysDeviceObservationStale',
              (l10n) => l10n.sysDeviceObservationStale,
            ),
          ),
    ]);
  }

  DeviceCapability _reportedCapability(
    DeviceFeature feature,
    Map<String, Object?> raw,
  ) {
    final status = DeviceFeatureStatus.fromExternal(
      raw['controlStatus'] as String? ?? raw['status'] as String?,
    );
    return DeviceCapability(
      feature: feature,
      status: status,
      // 手机端的 reason 是中文诊断文字；说明按状态在本机生成。
      reason: switch (status) {
        .available => AppText(
          'sysDeviceLiveStatusVerified',
          (l10n) => l10n.sysDeviceLiveStatusVerified,
        ),
        .stopped => AppText(
          'sysDeviceObservationStopped',
          (l10n) => l10n.sysDeviceObservationStopped,
        ),
        .limited ||
        .unavailable when raw['live'] == true && feature == .calls => AppText(
          'sysDeviceCallsAggregateOnly',
          (l10n) => l10n.sysDeviceCallsAggregateOnly,
        ),
        .limited when raw['live'] == true && raw['truncated'] == true =>
          AppText(
            'sysDeviceNotificationsPartial',
            (l10n) => l10n.sysDeviceNotificationsPartial,
          ),
        _ => AppText(
          'sysDeviceLiveStatusUnavailable',
          (l10n) => l10n.sysDeviceLiveStatusUnavailable,
        ),
      },
    );
  }

  void _admit({String? device, AdbCancellation? cancellation}) {
    if (_closed) {
      throw CompanionException('closed', l10n.sysDeviceObservationOwnerClosed);
    }
    cancellation?.check();
    if (device != null) {
      if (device.isEmpty || device.contains('\u0000')) {
        throw CompanionException(
          'invalid_argument',
          l10n.sysDeviceSpecifyDevice,
        );
      }
      _record(device);
    }
  }

  @override
  Future<List<DeviceObservationSnapshot>> readObservations({
    AdbCancellation? cancellation,
  }) async {
    _admit(cancellation: cancellation);
    return List.unmodifiable(currentSnapshots());
  }

  @override
  Future<DeviceObservationSnapshot> readObservation(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async {
    _admit(device: deviceId, cancellation: cancellation);
    return currentSnapshot(deviceId);
  }

  @override
  Future<DeviceObservationSnapshot> startObservation(
    String deviceId, {
    bool allowStart = true,
    AdbCancellation? cancellation,
  }) async {
    _admit(device: deviceId, cancellation: cancellation);
    return _track(
      _setWanted(deviceId, true, cancellation, allowStart: allowStart),
    );
  }

  @override
  Future<DeviceObservationSnapshot> stopObservation(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async {
    _admit(device: deviceId, cancellation: cancellation);
    return _track(_setWanted(deviceId, false, cancellation, allowStart: false));
  }

  @override
  Future<DeviceCallsSnapshot> readCalls(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async {
    _admit(device: deviceId, cancellation: cancellation);
    await _track(_refreshSection(deviceId, .calls, cancellation));
    return _currentCalls(currentSnapshot(deviceId));
  }

  @override
  Future<void> requestCurrentCallUi(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async {
    _admit(device: deviceId, cancellation: cancellation);
    final raw = await _track(
      _requestObserved(deviceId, .calls, 'calls.open', const {}, cancellation),
    );
    _confirmCallUi(raw, 'currentSystemCall');
  }

  @override
  Future<void> requestPhoneApp(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async {
    _admit(device: deviceId, cancellation: cancellation);
    final connection = companion.requireConnection(deviceId);
    final raw = await companion.request(
      deviceId,
      'calls.openPhoneApp',
      const {},
      allowStart: true,
      expectedConnection: connection,
      cancellation: cancellation,
    );
    cancellation?.check();
    if (_closed) {
      throw CompanionException('cancelled', l10n.sysDevicePhoneEntryClosed);
    }
    _confirmCallUi(raw, 'phoneApp');
  }

  void _confirmCallUi(Map<String, Object?> raw, String target) {
    if (raw case {'target': final String actual, 'acceptedBySystem': true}
        when actual == target) {
      return;
    }
    throw CompanionException(
      'call_ui_unconfirmed',
      target == 'phoneApp'
          ? l10n.sysDevicePhoneAppUnconfirmed
          : l10n.sysDeviceCallScreenUnconfirmed,
    );
  }

  void _publish(String device) {
    if (records.current.find(device) != null) {
      _emitEvent(
        DeviceObservationChanged(_observedDevice(currentSnapshot(device))),
      );
    }
  }

  Future<T> _track<T>(Future<T> action) {
    late final Future<void> settled;
    settled = action.then<void>((_) {}, onError: (Object _) {}).whenComplete(
      () {
        _tasks.remove(settled);
      },
    );
    _tasks.add(settled);
    return action;
  }

  Future<T> _serial<T>(String device, Future<T> Function() action) {
    final result = (_tails[device] ?? Future<void>.value()).then(
      (_) => action(),
    );
    _tails[device] = result.then<void>((_) {}, onError: (Object _) {});
    return result;
  }

  @override
  Future<DeviceNotificationsSnapshot> readNotifications(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async {
    _admit(device: deviceId, cancellation: cancellation);
    await _track(_refreshSection(deviceId, .notifications, cancellation));
    return _currentNotifications(currentSnapshot(deviceId));
  }

  @override
  Future<DeviceNotificationOpening> openNotification(
    String deviceId,
    String notificationId, {
    AdbCancellation? cancellation,
  }) async {
    _admit(device: deviceId, cancellation: cancellation);
    _validateNotificationId(notificationId);
    final raw = await _track(
      _requestObserved(deviceId, .notifications, 'notifications.open', {
        'notificationId': notificationId,
      }, cancellation),
    );
    return (
      located: raw['located'] == true,
      message: switch (raw) {
        {'message': final String message} => message,
        _ => null,
      },
    );
  }

  @override
  Future<bool> dismissNotification(
    String deviceId,
    String notificationId, {
    AdbCancellation? cancellation,
  }) async {
    _admit(device: deviceId, cancellation: cancellation);
    _validateNotificationId(notificationId);
    final raw = await _track(
      _requestObserved(deviceId, .notifications, 'notifications.dismiss', {
        'notificationId': notificationId,
      }, cancellation),
    );
    return raw['dismissed'] == true;
  }

  void _validateNotificationId(String id) {
    if (id.isEmpty || id.contains('\u0000')) {
      throw CompanionException(
        'invalid_argument',
        l10n.sysDeviceSpecifyNotification,
      );
    }
  }

  Future<DeviceObservationSnapshot> _setWanted(
    String device,
    bool wanted,
    AdbCancellation? cancellation, {
    required bool allowStart,
  }) {
    final state = _state(device);
    // 同步撤销旧回执；持久化失败也不能恢复旧动作准入。
    state.wanted = wanted;
    state.intentCommitted = false;
    state.invalidate(
      wanted
          ? AppText(
              'sysDeviceObservationStarting',
              (l10n) => l10n.sysDeviceObservationStarting,
            )
          : AppText(
              'sysDeviceObservationStopped',
              (l10n) => l10n.sysDeviceObservationStopped,
            ),
    );
    final epoch = state.epoch;
    return _serial(device, () async {
      try {
        await records.setObservationWanted(device, wanted);
      } catch (error) {
        if (!_closed && state.epoch == epoch) {
          _failed(device, state, error, retry: false);
        }
        rethrow;
      }
      if (_closed || state.epoch != epoch) {
        throw CompanionException(
          'cancelled',
          l10n.sysDeviceObservationIntentReplaced,
        );
      }
      state.intentCommitted = true;
      cancellation?.check();
      _publish(device);
      final connection = companion.currentConnection(device);
      state.connection = connection;
      if (_paused || connection == null) return currentSnapshot(device);
      if (!wanted && !companion.hasActive(device)) {
        return currentSnapshot(device);
      }
      await _bind(
        device,
        state,
        connection,
        epoch,
        allowStart: wanted && allowStart,
        cancellation: cancellation,
      );
      return currentSnapshot(device);
    });
  }

  Future<void> _bind(
    String device,
    _Observation state,
    DeviceConnection connection,
    int epoch, {
    required bool allowStart,
    AdbCancellation? cancellation,
  }) async {
    if (_closed || _paused || !state.intentCommitted || state.epoch != epoch) {
      return;
    }
    state.connection = connection;
    state.phase = state.wanted ? .starting : .stopped;
    final operation = state.operation = AdbCancellation();
    final unsubscribe = cancellation?.onCancel(operation.cancel);
    final revisions = Map<CompanionObservationSection, int>.from(
      state.revisions,
    );
    _publish(device);
    try {
      final response = await companion.request(
        device,
        'observation.set',
        {'enabled': state.wanted, 'epoch': epoch},
        allowStart: allowStart,
        expectedConnection: connection,
        cancellation: operation,
      );
      if (!_valid(device, state, epoch, connection)) {
        throw CompanionException(
          'cancelled',
          l10n.sysDeviceObservationReceiptStale,
        );
      }
      if (response['observationEpoch'] is! int ||
          response['observationEpoch'] != epoch ||
          response['observationEnabled'] != state.wanted ||
          response['cleanupConfirmed'] != true) {
        throw CompanionException(
          'observation_cleanup_unknown',
          l10n.sysDeviceObservationSwitchUnknown,
        );
      }
      for (final section in revisions.keys) {
        final raw = response[section.name];
        if (raw is! Map<String, Object?>) {
          throw CompanionException(
            'protocol_error',
            l10n.sysDeviceObservationSnapshotNoSections,
          );
        }
        if (state.revisions[section] == revisions[section]) {
          _acceptSection(state, section, raw);
        }
      }
      state.failures = 0;
      state.phase = !state.wanted
          ? .stopped
          : state.limited
          ? .limited
          : .observing;
      _publish(device);
    } catch (error) {
      if (!_closed && state.epoch == epoch) {
        _failed(device, state, error, retry: state.wanted && allowStart);
      }
      rethrow;
    } finally {
      unsubscribe?.call();
      if (identical(state.operation, operation)) state.operation = null;
    }
  }

  void _acceptSection(
    _Observation state,
    CompanionObservationSection section,
    Map<String, Object?> raw,
  ) {
    final name = section.name;
    if (raw[name] is! List<Object?> ||
        raw['status'] is! String ||
        raw['live'] is! bool ||
        (raw[name]! as List<Object?>).any(
          (value) => value is! Map<String, Object?>,
        )) {
      throw CompanionException(
        'protocol_error',
        l10n.sysDeviceObservationSectionInvalid,
      );
    }
    try {
      switch (section) {
        case .notifications:
          final snapshot = DeviceNotificationsSnapshot.fromJson({
            ...raw,
            'deviceId': state.device,
          });
          final capability = _reportedCapability(.notifications, raw);
          state.notifications = snapshot;
          state.notificationCapability = capability;
        case .calls:
          final snapshot = DeviceCallsSnapshot.fromJson({
            ...raw,
            'deviceId': state.device,
            'calls': [
              for (final call in raw['calls']! as List<Object?>)
                {
                  ...call! as Map<String, Object?>,
                  'deviceName': deviceDisplayName(
                    _record(state.device).name,
                    _record(state.device).model,
                  ),
                },
            ],
          });
          final capability = _reportedCapability(.calls, raw);
          state.calls = snapshot;
          state.callCapability = capability;
      }
    } on TypeError {
      throw CompanionException(
        'protocol_error',
        l10n.sysDeviceObservationFieldInvalid,
      );
    }
  }

  bool _sectionLive(
    DeviceObservationSnapshot snapshot,
    CompanionObservationSection section,
  ) => switch (section) {
    .notifications => snapshot.notificationsLive,
    .calls => snapshot.callsLive,
  };

  Future<void> _refreshSection(
    String device,
    CompanionObservationSection section,
    AdbCancellation? cancellation,
  ) async {
    final state = _state(device);
    final snapshot = currentSnapshot(device);
    if (!state.wanted || !_sectionLive(snapshot, section)) {
      return;
    }
    final epoch = state.epoch, revision = state.revisions[section];
    final response = await _requestObserved(
      device,
      section,
      switch (section) {
        .notifications => 'notifications.list',
        .calls => 'calls.list',
      },
      const {},
      cancellation,
    );
    if (response['observationEpoch'] is! int ||
        response['observationEpoch'] != epoch ||
        response['observationEnabled'] != true) {
      throw CompanionException(
        'cancelled',
        l10n.sysDeviceSnapshotGenerationStale,
      );
    }
    if (state.revisions[section] == revision) {
      _acceptSection(state, section, response);
    }
  }

  Future<Map<String, Object?>> _requestObserved(
    String device,
    CompanionObservationSection section,
    String name,
    Map<String, Object?> params,
    AdbCancellation? cancellation,
  ) async {
    final state = _state(device);
    final snapshot = currentSnapshot(device);
    if (_paused || !state.wanted || !_sectionLive(snapshot, section)) {
      throw CompanionException(
        'observation_required',
        l10n.sysDeviceObservationRequired,
      );
    }
    final epoch = state.epoch;
    final connection = state.connection!;
    final operation = AdbCancellation();
    final removeIntent = state.admission.onCancel(operation.cancel);
    final removeCaller = cancellation?.onCancel(operation.cancel);
    late final Map<String, Object?> response;
    try {
      response = await companion.request(
        device,
        name,
        params,
        allowStart: false,
        expectedConnection: connection,
        cancellation: operation,
      );
    } finally {
      removeIntent();
      removeCaller?.call();
    }
    if (!_valid(device, state, epoch, connection) ||
        !state.wanted ||
        !{
          DeviceObservationPhase.observing,
          DeviceObservationPhase.limited,
        }.contains(state.phase)) {
      throw CompanionException(
        'cancelled',
        l10n.sysDeviceObservationTargetStale,
      );
    }
    return response;
  }

  void _update(CompanionUpdate update) {
    final state = _observations[update.device];
    if (state == null || !identical(state.connection, update.connection)) {
      return;
    }
    if (update is CompanionConnectionLost) {
      if (!_closed) {
        _failed(
          update.device,
          state,
          CompanionException(
            'disconnected',
            l10n.sysDeviceCompanionDisconnected,
          ),
          retry: state.wanted,
        );
      }
      return;
    }
    if (update is! CompanionObservationUpdate) return;
    if (!_valid(update.device, state, state.epoch, update.connection) ||
        !state.wanted ||
        !{
          DeviceObservationPhase.starting,
          DeviceObservationPhase.observing,
          DeviceObservationPhase.limited,
        }.contains(state.phase) ||
        update.data['observationEpoch'] is! int ||
        update.data['observationEpoch'] != state.epoch ||
        update.data['observationEnabled'] != true) {
      return;
    }
    final section = update.section;
    state.revisions[section] = state.revisions[section]! + 1;
    try {
      _acceptSection(state, section, update.data);
    } on CompanionException catch (error) {
      _failed(update.device, state, error, retry: false);
      return;
    }
    if (state.phase != DeviceObservationPhase.starting) {
      state.phase = state.limited ? .limited : .observing;
    }
    final observed = _observedDevice(currentSnapshot(update.device));
    _emitEvent(
      section == CompanionObservationSection.notifications
          ? DeviceNotificationsChanged(observed.notifications)
          : DeviceCallsChanged(observed.calls, incoming: update.incoming),
    );
    _publish(update.device);
  }

  void _emitEvent(DeviceObservationEvent event) {
    try {
      onChanged(event);
    } catch (error, stack) {
      Zone.current.handleUncaughtError(error, stack);
    }
  }

  void _failed(
    String device,
    _Observation state,
    Object error, {
    required bool retry,
  }) {
    state.admission.cancel();
    state.admission = AdbCancellation();
    state.phase = companion.currentConnection(device) == null && state.wanted
        ? DeviceObservationPhase.waitingConnection
        : DeviceObservationPhase.failed;
    state.clear(
      error is CompanionException
          ? AppText.verbatim(error.message)
          : AppText(
              'sysDeviceObservationIncomplete',
              (l10n) => l10n.sysDeviceObservationIncomplete,
            ),
    );
    _publish(device);
    state.retry?.cancel();
    if (!retry ||
        _closed ||
        _paused ||
        !state.wanted ||
        !state.intentCommitted) {
      return;
    }
    final failures = ++state.failures;
    final epoch = state.epoch;
    state.retry = Timer(
      Duration(seconds: 1 << (failures > 5 ? 5 : failures)),
      () {
        if (_closed || _paused || state.epoch != epoch || !state.wanted) return;
        final connection = companion.currentConnection(device);
        if (connection == null) return;
        state.invalidate(
          AppText(
            'sysDeviceObservationRechecking',
            (l10n) => l10n.sysDeviceObservationRechecking,
          ),
        );
        _track(_bind(device, state, connection, state.epoch, allowStart: true))
            .ignore();
      },
    );
  }

  /// 明确的连接发布钩子，恢复持久 wanted；列表读取不能替代此入口。
  Future<void> connectionChanged(String device) =>
      _track(_connectionChanged(device));
  Future<void> _connectionChanged(String device) async {
    final state = _state(device), old = _observations[device]?.connection;
    state.invalidate(
      AppText(
        'sysDeviceObservationConnectionChanged',
        (l10n) => l10n.sysDeviceObservationConnectionChanged,
      ),
    );
    final epoch = state.epoch;
    state.connection = null;
    _publish(device);
    // 旧连接清理失败不能挡住新连接上的观察：照常绑定（部署前会再试一次清理，
    // 仍失败时按退避自动重试），清理失败在绑定之后单独报告。
    Object? cleanupFailure;
    StackTrace? cleanupTrace;
    if (old != null) {
      try {
        await companion.stopForConnection(device, old);
      } catch (error, stack) {
        cleanupFailure = error;
        cleanupTrace = stack;
      }
    }
    if (!_closed &&
        !_paused &&
        state.wanted &&
        state.intentCommitted &&
        state.epoch == epoch) {
      final connection = companion.currentConnection(device);
      if (connection != null) {
        await _bind(device, state, connection, epoch, allowStart: true);
      }
    }
    if (cleanupFailure != null) {
      Error.throwWithStackTrace(cleanupFailure, cleanupTrace!);
    }
  }

  void pause() {
    _paused = true;
    for (final entry in _observations.entries) {
      entry.value.invalidate(
        AppText(
          'sysDeviceLiveStatePaused',
          (l10n) => l10n.sysDeviceLiveStatePaused,
        ),
      );
      _publish(entry.key);
    }
  }

  /// 恢复只核验现存助手；不会因前台恢复而重新部署已结束的观察。
  Future<void> resume() async {
    if (_closed) {
      throw CompanionException('closed', l10n.sysDeviceObservationOwnerClosed);
    }
    _paused = false;
    for (final entry in _observations.entries.toList()) {
      final state = entry.value,
          connection = companion.currentConnection(entry.key);
      if (!state.wanted ||
          !state.intentCommitted ||
          connection == null ||
          !companion.hasActive(entry.key)) {
        continue;
      }
      await _track(
        _bind(entry.key, state, connection, state.epoch, allowStart: false),
      );
    }
  }

  Future<void> stopForConnection(
    String device,
    DeviceConnection connection,
  ) async {
    final state = _observations[device];
    if (state != null && identical(state.connection, connection)) {
      state.invalidate(
        AppText(
          'sysDeviceObservationConnectionStopped',
          (l10n) => l10n.sysDeviceObservationConnectionStopped,
        ),
      );
      state.connection = null;
      _publish(device);
    }
    await companion.stopForConnection(device, connection);
  }

  /// 记录删除前由应用调用，撤销该记录的定时恢复和所有迟到回执。
  Future<void> forget(String device) async {
    final state = _observations.remove(device);
    if (state == null) return;
    state.invalidate(
      AppText('sysDeviceRecordDeleted', (l10n) => l10n.sysDeviceRecordDeleted),
    );
    final connection = state.connection;
    if (connection != null) {
      await companion.stopForConnection(device, connection);
    }
  }

  Future<void> close() {
    if (_closing case final pending?) return pending;
    _closed = true;
    for (final state in _observations.values) {
      state.invalidate(
        AppText(
          'sysDeviceObservationOwnerClosed',
          (l10n) => l10n.sysDeviceObservationOwnerClosed,
        ),
      );
    }
    return _closing = _close().catchError((Object error, StackTrace stack) {
      _closing = null;
      Error.throwWithStackTrace(error, stack);
    });
  }

  Future<void> _close() async {
    await Future.wait(_tasks.toList());
    Object? failure;
    StackTrace? trace;
    for (final entry in _observations.entries) {
      final state = entry.value, connection = state.connection;
      if (connection == null || !companion.hasActive(entry.key)) continue;
      try {
        final result = await companion.request(
          entry.key,
          'observation.set',
          {'enabled': false, 'epoch': state.epoch},
          allowStart: false,
          expectedConnection: connection,
        );
        if (result['observationEnabled'] != false ||
            result['cleanupConfirmed'] != true ||
            result['observationEpoch'] != state.epoch) {
          throw CompanionException(
            'observation_cleanup_unknown',
            l10n.sysDeviceObservationStopUnknown,
          );
        }
        state.connection = null;
      } catch (error, stack) {
        failure ??= error;
        trace ??= stack;
      }
    }
    if (failure != null) Error.throwWithStackTrace(failure, trace!);
    await _subscription.cancel();
  }
}

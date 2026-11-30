import 'package:adb/adb.dart';
import 'package:fscrcpy/core/activities/activity_management.dart';
import 'package:fscrcpy/core/control/models/session_activity.dart';
import 'package:fscrcpy/core/devices/device_reader.dart';
import 'package:fscrcpy/core/devices/models/observed_device_snapshot.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_reporter.dart';
import 'package:fscrcpy/core/errors/request_failure.dart' show RequestFailure;
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/media/remote_audio.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/core/settings/app_text.dart';
import 'package:fscrcpy/core/devices/models/device_record.dart';

/// 活动只是资源所有者的只读组合；停止操作交给原能力并等待其实际关闭。
final class ActivityCatalog implements ActivityManagement {
  ActivityCatalog({
    required this._readRevision,
    required this.diagnostics,
    required this._devices,
    required this._readSessions,
    required this._readAudio,
    required this._readObservations,
    required this._transfers,
    required this._disconnectDevice,
    required this._stopVideo,
    required this._stopAudio,
    required this._stopObservation,
    required this._isDisposed,
  });
  final DiagnosticReporter diagnostics;
  final int Function() _readRevision;
  final DeviceReader _devices;
  final Future<List<SessionActivity>> Function({String? deviceId})
  _readSessions;
  final List<DeviceAudioSnapshot> Function() _readAudio;
  final List<ObservedDeviceSnapshot> Function() _readObservations;
  final FileTransfers _transfers;
  final Future<void> Function(String) _disconnectDevice;
  final Future<void> Function(String) _stopVideo;
  final Future<void> Function(DeviceAudioTarget) _stopAudio;
  final Future<void> Function(String) _stopObservation;
  final bool Function() _isDisposed;

  @override
  Future<ActivityCollection> readActivities({String? deviceId}) =>
      _activityOperation(
        'activities.list',
        () => _readActivities(deviceId: deviceId),
      );
  @override
  Future<void> stopActivity(ActivityTarget target) =>
      _activityOperation('activities.stop', () => _stopActivity(target));

  Future<T> _activityOperation<T>(
    String label,
    Future<T> Function() action,
  ) async {
    final watch = Stopwatch()..start();
    try {
      return await action();
    } catch (error, stack) {
      final failure = error is AdbException
          ? RequestFailure(error.code, error.message)
          : error;
      diagnostics.command(
        label,
        const {},
        watch.elapsedMilliseconds,
        error: failure,
      );
      Error.throwWithStackTrace(failure, stack);
    }
  }

  Future<ActivityCollection> _readActivities({String? deviceId}) async {
    _checkOpen();
    if (deviceId != null) _checkId(deviceId);
    for (var attempt = 0; attempt < 4; attempt++) {
      final before = _readRevision();
      final sessions = await _readSessions(deviceId: deviceId);
      final transfers = await _transfers.readTransfers();
      final devices = await _devices.readDevices();
      _checkOpen();
      final observations = _readObservations().map(
        (value) => value.observation,
      );
      final sources = _readAudio();
      if (before != _readRevision()) continue;
      final names = {
        for (final device in devices)
          device.id: deviceDisplayName(device.name, device.model),
      };
      ActivitySnapshot activity(
        ActivityTarget target,
        String device,
        AppText name,
        String status,
        AppText impact,
      ) => ActivitySnapshot(
        target: target,
        deviceId: device,
        deviceName: switch (names[device]) {
          final name? => AppText.verbatim(name),
          null => AppText(
            'coreActivitiesAndroidDevice',
            (l10n) => l10n.coreActivitiesAndroidDevice,
          ),
        },
        name: name,
        status: status,
        stopImpact: impact,
      );
      final result = [
        for (final device in devices)
          if (device.connectionId != null)
            activity(
              ActivityTarget.connection(device.id),
              device.id,
              AppText(
                'coreActivitiesConnection',
                (l10n) => l10n.coreActivitiesConnection,
              ),
              'connected',
              AppText(
                'coreActivitiesConnectionStopImpact',
                (l10n) => l10n.coreActivitiesConnectionStopImpact,
              ),
            ),
        for (final session in sessions)
          activity(
            ActivityTarget.session(session.sessionId),
            session.deviceId,
            AppText.verbatim(session.name),
            session.status,
            AppText(
              'coreActivitiesSessionStopImpact',
              (l10n) => l10n.coreActivitiesSessionStopImpact,
            ),
          ),
        for (final observation in observations)
          if (observation.wanted)
            activity(
              ActivityTarget.observation(observation.deviceId),
              observation.deviceId,
              AppText(
                'coreActivitiesObservation',
                (l10n) => l10n.coreActivitiesObservation,
              ),
              observation.phase.name,
              AppText(
                'coreActivitiesObservationStopImpact',
                (l10n) => l10n.coreActivitiesObservationStopImpact,
              ),
            ),
        for (final source in sources)
          if (source.status != DeviceAudioStatus.stopped &&
              source.status != DeviceAudioStatus.error)
            activity(
              ActivityTarget.audio(
                DeviceAudioTarget(
                  deviceId: source.deviceId,
                  sourceId: source.sourceId,
                ),
              ),
              source.deviceId,
              AppText(
                'coreActivitiesAudio',
                (l10n) => l10n.coreActivitiesAudio,
              ),
              source.status.name,
              AppText(
                'coreActivitiesAudioStopImpact',
                (l10n) => l10n.coreActivitiesAudioStopImpact,
              ),
            ),
        for (final transfer in transfers.transfers)
          if (!const {
                FileTransferStatus.completed,
                FileTransferStatus.skipped,
                FileTransferStatus.failed,
                FileTransferStatus.cancelled,
                FileTransferStatus.interrupted,
              }.contains(transfer.status) ||
              transfer.cleanupPending ||
              transferAwaitsReconnect(transfer.status, transfer.errorCode))
            activity(
              ActivityTarget.transfer(transfer.id),
              transfer.deviceId,
              AppText.verbatim(transfer.name),
              transfer.status.name,
              AppText(
                'coreActivitiesTransferStopImpact',
                (l10n) => l10n.coreActivitiesTransferStopImpact,
              ),
            ),
      ];
      return ActivityCollection(
        activities: [
          for (final item in result)
            if (deviceId == null || item.deviceId == deviceId) item,
        ],
        pendingApplications: [
          for (final session in sessions)
            if (session.needsLaunchReview) session,
        ],
      );
    }
    throw RequestFailure('state_busy', l10n.coreActivitiesBusy);
  }

  Future<void> _stopActivity(ActivityTarget target) async {
    _checkOpen();
    // 无效的身份必须先拒绝，不能取消任何正在进行的连接或媒体意图。
    switch (target) {
      case ConnectionActivity(:final deviceId):
        _checkId(deviceId);
        await _disconnectDevice(deviceId);
      case SessionActivityTarget(:final sessionId):
        _checkId(sessionId);
        await _stopVideo(sessionId);
      case ObservationActivity(:final deviceId):
        _checkId(deviceId);
        await _stopObservation(deviceId);
      case TransferActivity(:final transferId):
        _checkId(transferId);
        await _transfers.cancelTransfer(FileTransferTarget.task(transferId));
      case AudioActivity(:final source):
        _checkId(source.deviceId);
        final id = source.sourceId;
        if (id == null) {
          throw RequestFailure(
            'invalid_argument',
            l10n.coreActivitiesAudioSourceRequired,
          );
        }
        _checkId(id);
        final current = _readAudio()
            .where(
              (item) => item.sourceId == id && item.deviceId == source.deviceId,
            )
            .firstOrNull;
        if (current == null) {
          throw RequestFailure(
            'not_found',
            l10n.coreActivitiesAudioSourceEnded,
          );
        }
        await _stopAudio(source);
    }
  }

  void _checkOpen() {
    if (_isDisposed()) {
      throw RequestFailure('disposed', l10n.coreActivitiesAppClosed);
    }
  }
}

void _checkId(String id) {
  if (id.isEmpty || id.contains('\u0000')) {
    throw RequestFailure('invalid_argument', l10n.coreActivitiesInvalidTarget);
  }
}

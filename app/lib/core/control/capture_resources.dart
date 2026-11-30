import 'dart:async';

import 'package:scrcpy/scrcpy.dart';
import 'package:fscrcpy/core/activities/models/activity_cleanup_failed.dart';
import 'package:fscrcpy/core/control/app_launch_journal.dart';
import 'package:fscrcpy/core/control/control_session_service.dart';
import 'package:fscrcpy/core/control/device_wake_service.dart';
import 'package:fscrcpy/core/control/media_capture.dart';
import 'package:fscrcpy/core/control/models/keep_awake_snapshot.dart';
import 'package:fscrcpy/core/control/models/device_keep_awake_changed.dart';
import 'package:fscrcpy/core/control/models/session_activity.dart';
import 'package:fscrcpy/core/control/models/video_session.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/devices/device_record_storage.dart';
import 'package:fscrcpy/core/devices/scrcpy_server_queries.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_reporter.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/events/models/app_event.dart';
import 'package:fscrcpy/core/media/models/video_session_changed.dart';
import 'package:fscrcpy/core/media/device_audio_service.dart';
import 'package:fscrcpy/core/media/models/device_audio_changed.dart';
import 'package:fscrcpy/core/media/models/recovered_video_session.dart';
import 'package:fscrcpy/core/media/models/video_session_view.dart';
import 'package:fscrcpy/core/media/remote_audio.dart';
import 'package:fscrcpy/core/settings/app_settings.dart';
import 'package:fscrcpy/core/settings/models/settings_changed.dart';
import 'package:fscrcpy/utils/ordered_disposal.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/core/devices/models/device_record.dart';

/// 控制捕获、设备音源与共享唤醒租约的所有者。
/// 只读空快照及关闭路径不会创建尚未使用的捕获能力。
final class CaptureResources {
  CaptureResources({
    required this._scrcpy,
    required this._readServerQueries,
    required this.requireConnection,
    required this.connectionForDevice,
    required this._records,
    required this._preferences,
    required this._launches,
    required this._diagnostics,
    required this.isDisposed,
    required this.isStateUnverified,
    required this.onChanged,
    required this.onCleanupFailure,
  });

  final ScrcpyClient _scrcpy;
  final ScrcpyServerQueries Function() _readServerQueries;
  final DeviceConnection Function(String) requireConnection;
  final DeviceConnection? Function(String) connectionForDevice;
  final DeviceRecordStorage _records;
  final AppSettings _preferences;
  final AppLaunchJournal _launches;
  final DiagnosticReporter _diagnostics;
  final bool Function() isDisposed;
  final bool Function() isStateUnverified;
  final void Function(AppEvent) onChanged;
  final void Function(ActivityCleanupFailed) onCleanupFailure;
  final _cleanup = <Future<void>>{};

  /// 按设备记下已退休的连接句柄：原连接关闭时手机上的捕获残留只能经后继连接清理。
  final _retiredConnections = <String, Set<String>>{};
  final _residueCleaning = Map<DeviceConnection, Future<void>>.identity();
  bool _closed = false;
  void _checkCreation() {
    if (_closed || isDisposed()) {
      throw RequestFailure('disposed', l10n.sysControlCaptureClosed);
    }
  }

  MediaCapture? _capture;
  MediaCapture get capture {
    if (_capture == null) _checkCreation();
    return _capture ??= MediaCapture(
      sessions: () => sessions,
      audio: () => audio,
      currentWake: () => _wake,
      readWake: readWake,
      connectionForDevice: connectionForDevice,
      preferences: _preferences,
      scrcpy: _scrcpy,
    );
  }

  ControlSessionService? _sessions;
  ControlSessionService get sessions {
    if (_sessions == null) _checkCreation();
    return _sessions ??= ControlSessionService(
      scrcpy: _scrcpy,
      requireConnection: requireConnection,
      launches: _launches,
      onClipboardFailure: _diagnostics.clipboardFailure,
      requireClipboardAccess: () {
        if (isDisposed()) {
          throw RequestFailure('disposed', l10n.sysControlConnectionUiClosed);
        }
        if (isStateUnverified()) {
          throw RequestFailure(
            'state_unverified',
            l10n.sysControlStateVerifying,
          );
        }
      },
      serverQueries: _readServerQueries,
      settings: () => _preferences.settings,
      onClipboardChanged: _publish,
      onSessionChanged: _publishSession,
      onAudioEligibilityChanged: (id) {
        // 同步撤准入后记录实际排空，回调不等待其他设备，也不丢弃失败所有者。
        if (_audio case final audio?) {
          observeCleanup(audio.eligibilityChanged(id));
        }
        // 关闭最后窗口或未启用偏好时，只排空已有租约，不为通知创建新执行者。
        final needsWake =
            !_closed &&
            !isDisposed() &&
            _preferences.settings.deviceSettings[id]?.stayAwake == true &&
            (_sessions?.hasAudioOwner(id) ?? false);
        final wake = _wake ?? (needsWake ? keepAwake : null);
        if (wake != null) observeCleanup(wake.windowsChanged(id));
      },
    );
  }

  DeviceAudioService? _audio;
  DeviceAudioService get audio {
    if (_audio == null) _checkCreation();
    return _audio ??= DeviceAudioService(
      scrcpy: _scrcpy,
      requireConnection: requireConnection,
      hasAudioOwner: (id) => _sessions?.hasAudioOwner(id) ?? false,
      deviceName: (id) => switch (_records.current.find(id)) {
        final record? => deviceDisplayName(record.name, record.model),
        null => l10n.sysDeviceDefaultName,
      },
      apiLevel: (id) => _records.current.find(id)?.apiLevel,
      onChanged: (DeviceAudioChanged change) {
        if (!_closed && !isDisposed()) {
          onChanged(change);
        }
      },
    );
  }

  DeviceWakeService? _wake;
  DeviceWakeService get keepAwake {
    if (_wake == null) _checkCreation();
    return _wake ??= DeviceWakeService(
      scrcpy: _scrcpy,
      requireConnection: requireConnection,
      hasWindowOwner: (id) => _sessions?.hasAudioOwner(id) ?? false,
      keepAwakeEnabled: (deviceId) =>
          _preferences.settings.deviceSettings[deviceId]?.stayAwake == true,
      onChanged: _wakeChanged,
    );
  }

  List<VideoSessionSnapshot> currentSessions() =>
      _sessions?.currentSessions() ?? [];
  Future<List<VideoSessionSnapshot>> readSessions({String? deviceId}) async {
    if (_sessions case final sessions?) {
      return sessions.readSessions(deviceId: deviceId);
    }
    final records = await _launches.unresolved(deviceId: deviceId);
    // 等待存储期间可能首次打开控制页；已有会话须由同一所有者合并，不能丢失。
    if (_sessions case final sessions?) {
      return sessions.readSessions(deviceId: deviceId);
    }
    return List.unmodifiable([for (final record in records) record.snapshot]);
  }

  Future<List<RecoveredVideoSession>> readRecoverySessions() async => [
    for (final session in await readSessions())
      RecoveredVideoSession(
        session: session,
        keepAwake: readWake(session.deviceId),
      ),
  ];
  Future<List<SessionActivity>> readActivitySessions({
    String? deviceId,
  }) async => List.unmodifiable([
    for (final session in await readSessions(deviceId: deviceId))
      session.activity,
  ]);
  List<DeviceAudioSnapshot> audioSnapshots({bool activeOnly = false}) =>
      _audio?.snapshots(activeOnly: activeOnly) ?? [];
  KeepAwakeSnapshot readWake(String deviceId) =>
      _wake?.readWake(deviceId) ??
      KeepAwakeSnapshot.withoutLease(
        deviceId: deviceId,
        enabled:
            _preferences.settings.deviceSettings[deviceId]?.stayAwake == true,
        hasWindowOwner: _sessions?.hasAudioOwner(deviceId) ?? false,
      );

  void _publishSession(
    VideoSessionChange change,
    VideoSessionSnapshot session,
  ) {
    if (_closed || isDisposed()) return;
    onChanged(
      VideoSessionChanged(
        change,
        VideoSessionView(session: session, wake: readWake(session.deviceId)),
      ),
    );
  }

  void observeCleanup(Future<void> work) {
    _cleanup.add(work);
    unawaited(
      work.then<void>(
        (_) => _cleanup.remove(work),
        onError: (Object error, StackTrace stack) {
          _cleanup.remove(work);
          onCleanupFailure(ActivityCleanupFailed('$error'));
        },
      ),
    );
  }

  void _publish(AppEvent event) {
    if (_closed || isDisposed()) return;
    onChanged(event);
  }

  void _wakeChanged(DeviceKeepAwakeChanged change) {
    if (_closed || isDisposed()) return;
    onChanged(change);
    for (final session
        in _sessions?.currentSessions(deviceId: change.deviceId) ??
            <VideoSessionSnapshot>[]) {
      _publishSession(.updated, session);
    }
  }

  void handleApplicationEvent(RuntimeEvent event) {
    if (_closed || isDisposed() || event.data is! SettingsChanged) return;
    final devices = _records.current.devices.map((record) => record.id);
    // 「保持手机唤醒」立即作用于已打开的窗口：首次开启时也要创建执行者，不能等下一次开关窗口。
    final needsWake = devices.any(
      (id) =>
          _preferences.settings.deviceSettings[id]?.stayAwake == true &&
          (_sessions?.hasAudioOwner(id) ?? false),
    );
    final wake = _wake ?? (needsWake ? keepAwake : null);
    if (wake != null) observeCleanup(wake.settingsChanged(devices));
  }

  Future<void> stopForConnection(
    String deviceId,
    DeviceConnection connection,
  ) async {
    // 经这条连接清理旧残留的工作先结束，之后才能断开它；失败已记入诊断。
    await _residueCleaning[connection];
    await Future.wait([
      if (_sessions case final sessions?)
        sessions.stopForConnection(deviceId, connection),
      if (_audio case final audio?)
        audio.stopForConnection(deviceId, connection),
      if (_wake case final wake?) wake.stopForConnection(deviceId, connection),
    ], eagerError: true);
    // 原连接已关闭时，捕获在本机释放后即停止，手机残留由后继连接清理；没有残留时清理不访问手机。
    (_retiredConnections[deviceId] ??= {}).add(connection.device.id);
  }

  /// 新连接准入后调用：经它清理同一台手机此前已退休连接留下的捕获残留。
  /// 不阻塞连接；结果和失败记入诊断，失败的残留留到下次连接再清理。
  void cleanResidue(String deviceId, DeviceConnection connection) {
    final retired = _retiredConnections[deviceId];
    if (retired == null || retired.isEmpty || _closed || isDisposed()) return;
    if (_residueCleaning.containsKey(connection)) return;
    final work = () async {
      var cleaned = 0;
      for (final id in retired.toList()) {
        if (id == connection.device.id) continue;
        try {
          cleaned += await _scrcpy.cleanConnectionResidue(
            id,
            connection.device,
          );
          retired.remove(id);
        } catch (error) {
          _diagnostics.captureResidue(deviceId, error: error);
        }
      }
      _diagnostics.captureResidue(deviceId, cleaned: cleaned);
    }();
    _residueCleaning[connection] = work;
    unawaited(work.whenComplete(() => _residueCleaning.remove(connection)));
  }

  OrderedDisposal? _disposal;
  Future<void> close() {
    _closed = true;
    _disposal ??= OrderedDisposal([
      () async => await _sessions?.close(),
      () async => await _audio?.close(),
      () async => await _wake?.close(),
      () async => await Future.wait(_cleanup.toList()),
      () async => await Future.wait(_residueCleaning.values.toList()),
    ]);
    return _disposal!.run();
  }
}

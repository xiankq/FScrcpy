import 'dart:async';
import 'dart:io';

import 'package:scrcpy_connect/core/control/capture_resources.dart';
import 'package:scrcpy_connect/core/devices/device_resources.dart';
import 'package:scrcpy_connect/core/diagnostics/diagnostic_reporter.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/events/runtime_events.dart';
import 'package:scrcpy_connect/core/files/file_resources.dart';
import 'package:scrcpy_connect/core/lifecycle/app_lifetime.dart';
import 'package:scrcpy_connect/core/media/media_playback.dart';
import 'package:scrcpy_connect/core/platform/background_policy.dart';
import 'package:scrcpy_connect/core/recovery/state_recovery.dart';
import 'package:scrcpy_connect/core/settings/app_settings.dart';
import 'package:scrcpy_connect/utils/ordered_disposal.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 协调应用启停、连接退休与有序关闭；依赖由 bootstrap 装配。
final class AppLifecycle {
  AppLifecycle({
    required this._lifetime,
    required this._closeHost,
    required this._connections,
    required this._readCaptures,
    required this._files,
    required this._events,
    required this._stateRecovery,
    required this._preferences,
    required this._platformEvents,
    required this._readVisible,
    required this._background,
    required this._media,
    required this._diagnostics,
  });

  final AppLifetime _lifetime;
  final Future<void> Function() _closeHost;
  final DeviceResources _connections;
  final CaptureResources? Function() _readCaptures;
  final FileResources _files;
  final RuntimeEvents _events;
  final StateRecovery _stateRecovery;
  final AppSettings _preferences;
  final Stream<dynamic>? _platformEvents;
  final Future<bool> Function()? _readVisible;
  final BackgroundPolicy _background;
  final MediaPlayback _media;
  final DiagnosticReporter _diagnostics;

  Future<void> setVisible(bool visible) async {
    if (_disposed) return;
    _connections.reconnections.setVisible(_reconnectWhileHidden || visible);
    if (!Platform.isAndroid) await _media.setVisible(visible);
  }

  /// 桌面关闭主窗口后进程留在托盘或菜单栏继续运行，窗口不可见不影响自动重连。
  static final _reconnectWhileHidden =
      Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  bool get _disposed => _lifetime.ended;
  bool get isDisposed => _disposed;
  Future<void> activate() async {
    await _files.transfers.reconcileShares();
    await _events.attach(
      files: [_files.transfers.events],
      sharing: _files.sharing?.events,
      platform: _platformEvents,
    );
    if (_readVisible case final readVisible?) {
      final visible = await readVisible();
      await _media.setVisible(visible);
      _connections.reconnections.setVisible(_reconnectWhileHidden || visible);
      await _files.attachSharing();
    }
    // isolate 重启会丢失播放器及一次性媒体流；回收孤立捕获，不能接管未经核验的播放。
    await _media.retireUnownedAudio();
    final settings = await _preferences.read();
    // 宿主的「已停止」只约束后台服务的自动启动，并会一直保留到用户在设置里重新开启。
    // 不能据此停止自动重连：设备记录仍保留连接意图，列表会一直停在「等待重连」。
    // 通知里的停止在发生时已由 connections.stopped 写进设备记录。
    await _background.apply(settings.backgroundKeepAlive, automatic: true);
    // 由已挂载的应用视图报告可见性，首次报告前不安排自动重连。
    _connections.reconnections.setVisible(false);
    // 可信快照先建立屏幕偏好和旧连接身份，再允许第一次自动重连。
    await _stateRecovery.refresh();
    await _connections.reconnections.start();
  }

  Stream<RuntimeEvent> get events => _events.stream;

  Future<void> reconcileState() async {
    if (_disposed) {
      throw RequestFailure('disposed', l10n.coreLifecycleConnectionViewClosed);
    }
    final watch = Stopwatch()..start();
    try {
      await _stateRecovery.refresh();
    } catch (error) {
      _diagnostics.command(
        'state.reconcile',
        const {},
        watch.elapsedMilliseconds,
        error: error,
      );
      rethrow;
    }
  }

  OrderedDisposal? _disposal;

  /// 结束当前应用所有者；关闭失败保留原对象，下一次调用继续排空。
  Future<void> dispose() {
    _disposal ??= _prepareDisposal();
    return _disposal!.run();
  }

  OrderedDisposal _prepareDisposal() {
    _lifetime.end();
    _files.stopAdmission();
    _media.stopAdmission();
    _stateRecovery.dispose();
    final resources = OrderedDisposal([
      _connections.stopAdmission,
      _files.close,
      _events.detach,
      _media.dispose,
      _connections.close,
      () async => await _readCaptures()?.close(),
      _events.close,
    ]);
    return OrderedDisposal([
      () async {
        // 独立模块尽量排空；任一失败时保留宿主，重试原模块后才能释放执行域。
        await resources.run();
        await _closeHost();
      },
    ]);
  }
}

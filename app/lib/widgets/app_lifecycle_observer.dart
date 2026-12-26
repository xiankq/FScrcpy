import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:flutter/widgets.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log.dart';
import 'package:fscrcpy/core/diagnostics/models/diagnostic_record.dart';

/// 应用视图拥有引擎可见性与退出请求；数据层只接收可见状态和关闭操作。
final class AppLifecycleObserver {
  AppLifecycleObserver({
    required this.setVisible,
    required this.shutdown,
    this.confirmQuit,
    this.diagnostics,
  });

  /// 退出时等待清理的上限。到时仍未完成的资源留到下次启动时由恢复流程回收。
  static const quitTimeout = Duration(seconds: 5);
  final DiagnosticLog? diagnostics;
  final Future<void> Function(bool)? setVisible;
  final Future<void> Function()? shutdown;

  /// 退出前需要用户决定时给出；返回 false 取消这次退出。
  final Future<bool> Function()? confirmQuit;
  AppLifecycleListener? _listener;
  bool _disposed = false;

  Future<void> attach() async {
    _listener = AppLifecycleListener(
      onExitRequested: Platform.isAndroid || Platform.isIOS
          ? null
          : requestExit,
      onStateChange: (state) => unawaited(_apply(state)),
    );
    final state = WidgetsBinding.instance.lifecycleState;
    if (state != null) await _apply(state);
  }

  /// 用户确认后，桌面退出总是成功：清理有时限，超时或失败只记入诊断，不阻止退出。
  /// 没收尾的连接、服务器和手机上的临时程序在下次启动时按恢复记录清理。
  Future<AppExitResponse> requestExit() async {
    if (await confirmQuit?.call() == false) return AppExitResponse.cancel;
    final watch = Stopwatch()..start();
    try {
      await Future<void>.sync(() => shutdown?.call()).timeout(quitTimeout);
    } on TimeoutException {
      diagnostics?.record(
        DiagnosticArea.app,
        'app.quit.timeout',
        level: LogLevel.warning,
        fields: {'elapsedMs': watch.elapsedMilliseconds},
      );
    } catch (error) {
      diagnostics?.record(
        DiagnosticArea.app,
        'app.quit.failed',
        level: LogLevel.error,
        fields: {
          'errorType': error.runtimeType.toString(),
          'elapsedMs': watch.elapsedMilliseconds,
        },
      );
    }
    try {
      await diagnostics?.flush().timeout(const Duration(seconds: 1));
    } catch (_) {
      // 诊断写盘失败或超时不阻止退出；内存中的记录随进程结束。
    }
    return AppExitResponse.exit;
  }

  Future<void> _apply(AppLifecycleState state) async {
    if (_disposed) return;
    diagnostics?.record(
      DiagnosticArea.app,
      'app.lifecycle',
      fields: {'status': state.name},
    );
    if (state != AppLifecycleState.resumed) unawaited(diagnostics?.flush());
    final visible =
        state == AppLifecycleState.resumed ||
        state == AppLifecycleState.inactive;
    await setVisible?.call(visible);
  }

  void dispose() {
    _disposed = true;
    _listener?.dispose();
    unawaited(setVisible?.call(false));
  }
}

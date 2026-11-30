import 'package:scrcpy_connect/core/control/remote_control.dart';
import 'package:scrcpy_connect/core/diagnostics/diagnostic_reporter.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/recovery/state_recovery.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 控制输入的应用准入；恢复期间仍允许精确会话的 UP/CANCEL 释放已有输入。
final class ControlOperations implements RemoteControl {
  ControlOperations({
    required this._sessions,
    required this.isDisposed,
    required this.isStateUnverified,
    required this._diagnostics,
  });

  final RemoteControl _sessions;
  final bool Function() isDisposed;
  final bool Function() isStateUnverified;
  final DiagnosticReporter _diagnostics;

  @override
  Future<ControlReceipt> sendControl(
    ControlTarget target,
    ControlAction action,
  ) async {
    if (isDisposed()) {
      throw RequestFailure('disposed', l10n.sysControlConnectionUiClosed);
    }
    // 保留结构拒绝先于状态屏障的顺序；范围与原生执行仍由捕获所有者核验。
    for (final value in [?target.sessionId, ?target.deviceId]) {
      if (value.isEmpty || value.contains('\u0000')) {
        throw RequestFailure('invalid_argument', l10n.sysControlInvalidTarget);
      }
    }
    if (action.isInput && target.captureGeneration == null) {
      throw RequestFailure(
        'invalid_argument',
        l10n.sysControlMissingCaptureGeneration,
      );
    }
    if (isStateUnverified() && needsVerifiedControl(target, action)) {
      throw RequestFailure('state_unverified', l10n.sysControlStateVerifying);
    }
    final watch = Stopwatch()..start();
    try {
      return await _sessions.sendControl(target, action);
    } catch (error) {
      _diagnostics.controlFailed(
        target,
        action,
        error,
        watch.elapsedMilliseconds,
      );
      rethrow;
    }
  }
}

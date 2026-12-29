import 'dart:async';

import 'package:fscrcpy/core/control/models/video_session.dart';
import 'package:fscrcpy/core/devices/models/device_list_changed.dart';
import 'package:fscrcpy/core/events/models/app_event.dart';
import 'package:fscrcpy/core/media/models/video_session_view.dart';
import 'package:fscrcpy/core/recovery/models/recovery_event.dart';
import 'package:fscrcpy/pages/control/models/remote_session_event.dart';
import 'package:fscrcpy/pages/control/remote_connection_recovery.dart';
import 'package:fscrcpy/pages/control/remote_window.dart';
import 'package:fscrcpy/widgets/remote_failure.dart';
import 'package:fscrcpy/styles/locale.dart';

export 'models/remote_session_event.dart';

/// 单个控制页面的启动、连接恢复和状态核验。
/// 窗口保留精确会话与租约；页面保留渲染、焦点和可见性操作。
class RemoteSessionLifecycle {
  RemoteSessionLifecycle({
    required this.window,
    required this.packageName,
    required this.existingSession,
    required this.foreground,
    required this.routeCurrent,
    required this.reconciliationPending,
    required this.reconcile,
    required this.releaseInputs,
    required this.onChanged,
    required this.onFocusLost,
  });

  final RemoteWindow window;
  final String? packageName;
  final VideoSessionView? existingSession;
  final bool Function() foreground, routeCurrent, reconciliationPending;
  final Future<void> Function() reconcile, releaseInputs;
  final void Function() onChanged, onFocusLost;
  final _connection = RemoteConnectionRecovery();
  bool _retired = false;
  bool _reopenAfterCheck = false;
  int _reconciliationGeneration = 0;

  bool get _current => !_retired && window.isCurrent;
  bool get recoveryPending => _connection.pending;
  bool get _canRecover =>
      _current &&
      window.presentation.canRecoverConnection(
        foreground: foreground(),
        phoneScreen: packageName == null && window.destination == null,
        reconciliationPending: reconciliationPending(),
        routeCurrent: routeCurrent(),
      );

  Future<RemoteWindowOpened?> start({
    bool recoveringConnection = false,
    required Future<VideoSessionPlan?> Function(bool Function() current)
    prepare,
  }) async {
    if (!_current) return null;
    final presentation = window.presentation;
    if (presentation.appLaunchUnknown) {
      await checkAppLaunch();
      return null;
    }
    if ((!recoveringConnection &&
            presentation.reconcileOnly &&
            !presentation.sessionEnded) ||
        reconciliationPending()) {
      // 用户按一次「检查连接」要完成整件事：核验结束后由 [takeReopenAfterCheck]
      // 接着恢复原会话，原会话已结束时重新打开。
      _reopenAfterCheck = !recoveringConnection;
      await reconcileState();
      return null;
    }
    final opening = window.open(
      packageName: packageName,
      existing: existingSession,
      recoveringConnection: recoveringConnection,
      releaseInputs: releaseInputs,
      canProceed: () => _allowStart(recoveringConnection),
      prepare: prepare,
    );
    onChanged();
    final opened = await opening;
    if (!_current) return null;
    onChanged();
    return opened != null && presentation.acceptsStart(opened.ticket)
        ? opened
        : null;
  }

  bool _allowStart(bool recovering) {
    if (!recovering || _canRecover) return true;
    _connection.defer();
    window.presentation.deferStart();
    onChanged();
    return false;
  }

  /// 核验完成时消耗用户在核验前按下的重新连接；只消耗一次。
  bool takeReopenAfterCheck() {
    final reopen = _reopenAfterCheck && _current;
    _reopenAfterCheck = false;
    return reopen;
  }

  void viewed() {
    if (_current &&
        packageName == null &&
        window.destination == null &&
        !window.presentation.appLaunchUnknown) {
      _connection.viewed();
    }
  }

  /// 同步消耗恢复意图并撤销旧绑定，调用者随后只启动一次恢复。
  bool takeConnectionRecovery() {
    if (!_canRecover || window.presentation.connecting || !_connection.take()) {
      return false;
    }
    window.presentation.suppressInitialAction();
    window.abandonEndedSession();
    return true;
  }

  RemoteSessionEvent acceptEvent(RuntimeEvent event) {
    if (!_current) return .handled;
    final presentation = window.presentation;
    final stopped = _connection.acceptEvent(
      event,
      deviceId: window.deviceId,
      sessionId: presentation.sessionId,
      phoneScreen: packageName == null && window.destination == null,
    );
    if (stopped) {
      // 明确停止作废准备中的恢复，迟到连接与启动回执均不能撤销。
      if (window.recoveringConnection) {
        window.cancelRecovery();
        onChanged();
      }
      return .handled;
    }
    switch (event.data) {
      case DeviceListChanged(:final devices):
        final device = devices
            .where((d) => d.id == window.deviceId)
            .firstOrNull;
        return device?.status == .connected ? .connected : .disconnected;
      case RecoveryStarted():
        markStateUnknown();
        return .handled;
      case RecoveryFailed():
        // 底层原因只进诊断；用户看到的是统一的核对失败说明。
        markStateUnknown(reason: (l10n) => l10n.commonRecoveryCheckFailed);
        return .handled;
      case RecoveryCompleted(:final snapshot):
        final changed = presentation.reconcile(
          snapshot,
          packageName: packageName,
          deviceId: window.deviceId,
        );
        if (!changed) return .handled;
        _reconciliationGeneration++;
        onChanged();
        return .reconciled;
      default:
        return .unhandled;
    }
  }

  int markStateUnknown({Localized? reason, VideoSessionView? initialSession}) {
    _reconciliationGeneration++;
    onFocusLost();
    final presentation = window.presentation;
    final epoch = presentation.beginReconciliation(
      initialSession: initialSession,
      reason: reason,
    );
    unawaited(releaseInputs());
    presentation.replaceBinding();
    onChanged();
    return epoch;
  }

  Future<void> reconcileState() async {
    if (!_current) return;
    final epoch = markStateUnknown();
    final generation = _reconciliationGeneration;
    try {
      // 命令回执不能解除门禁，只有完整核验事件可以恢复原会话。
      if (!_current) return;
      await reconcile();
    } catch (failure) {
      if (_current &&
          generation == _reconciliationGeneration &&
          window.presentation.acceptsReconciliation(epoch)) {
        _reopenAfterCheck = false;
        window.presentation.reportError((_) => remoteFailure(failure));
        onChanged();
      }
    }
  }

  Future<void> checkAppLaunch() async {
    if (!_current) return;
    final checking = window.checkAppLaunch(packageName);
    onChanged();
    await checking;
    if (_current) onChanged();
  }

  void retire() {
    if (_retired) return;
    _retired = true;
    _reopenAfterCheck = false;
    _connection.stop();
    markStateUnknown(reason: (l10n) => l10n.controlSourceChanged);
  }

  void dispose() {
    _retired = true;
    _connection.stop();
  }
}

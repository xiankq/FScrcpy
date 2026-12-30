import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/control/models/keep_awake_snapshot.dart';
import 'package:fscrcpy/pages/control/remote_presentation.dart';
import 'package:fscrcpy/widgets/dialogs.dart' show FeedbackAction, showFeedback;
import 'package:fscrcpy/styles/locale.dart';

/// 提示的去重、排队和可见性由远控视图持有；会话只提供当前状态。
final class RemoteNotices {
  RemoteNotices({required this.presentation, required this.isVisible});
  final RemotePresentation presentation;
  final bool Function() isVisible;
  final messengerKey = GlobalKey<ScaffoldMessengerState>();
  RemoteBinding? _binding;
  (String, String)? _errorKey;
  // 排队中的提示在弹出时才生成文字，排队期间切换语言也用新语言。
  Localized? _pending;
  bool _scheduled = false;
  bool _disposed = false;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _tail;

  void show(
    String message, {
    FeedbackAction? action,
    FeedbackAction? secondary,
    Widget? leading,
  }) {
    if (_disposed) return;
    final messenger = messengerKey.currentState;
    final notice = messenger == null
        ? null
        : showFeedback(
            messenger,
            message,
            action: action,
            secondary: secondary,
            leading: leading,
          );
    if (notice == null) return;
    _tail = notice;
    unawaited(
      notice.closed.then((_) {
        if (_disposed) return;
        if (identical(_tail, notice)) _tail = null;
        flush();
      }),
    );
  }

  void consume(KeepAwakeSnapshot receipt) {
    if (_disposed || presentation.exiting) return;
    final binding = presentation.binding;
    if (_binding != binding) {
      _binding = binding;
      _errorKey = null;
      _pending = null;
    }
    final error = receipt.keepActiveError;
    if (error == null) {
      _errorKey = null;
      _pending = null;
      return;
    }
    final key = (error.code, error.reason);
    if (_errorKey == key) return;
    _errorKey = key;
    _pending = (l10n) => l10n.controlKeepAwakeUnconfirmed;
    flush();
  }

  void flush() {
    if (_disposed || _pending == null || _scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (_disposed || presentation.exiting) return;
      if (_binding != presentation.binding) {
        _pending = null;
        return;
      }
      if (!isVisible() ||
          presentation.covered ||
          presentation.stateUnverified ||
          presentation.sessionEnded) {
        return;
      }
      final message = _pending;
      // 未展示的提示留在本队列，前一条结束后重新核对绑定，避免旧提示排进 SnackBar 队列。
      if (messengerKey.currentState == null ||
          message == null ||
          _tail != null) {
        return;
      }
      _pending = null;
      show(message(l10n));
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  void dispose() {
    _disposed = true;
    _pending = null;
    _tail = null;
  }
}

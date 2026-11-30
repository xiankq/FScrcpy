import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:scrcpy_connect/pages/control/remote_window.dart';

/// 当前远控窗口的屏幕状态轮询；旧连接的迟到回执不能更新当前画面。
class RemoteScreenState {
  RemoteScreenState({
    required this.window,
    required this.foreground,
    required this.onChanged,
  });

  final RemoteWindow window;
  final bool Function() foreground;
  final VoidCallback onChanged;
  Timer? _timer;
  bool? _screenOn;
  bool? _screenLocked;
  bool _reading = false;
  bool _disposed = false;
  int _generation = 0;

  bool? get screenOn => _screenOn;
  bool? get screenLocked => _screenLocked;

  void start() {
    if (_disposed || _timer != null) return;
    _timer = Timer.periodic(
      const Duration(seconds: 3),
      (_) => unawaited(refresh()),
    );
    unawaited(refresh());
  }

  Future<void> refresh() async {
    final presentation = window.presentation;
    if (_disposed ||
        !window.isCurrent ||
        presentation.exiting ||
        !foreground() ||
        presentation.covered ||
        _reading) {
      return;
    }
    _reading = true;
    final generation = ++_generation;
    final connection = window.connectionId();
    final inspection = window.inspection;
    try {
      final result = await inspection.readScreenState(
        window.deviceId,
        connectionId: connection,
      );
      if (_disposed ||
          presentation.exiting ||
          generation != _generation ||
          !window.isCurrent ||
          !foreground() ||
          presentation.covered) {
        return;
      }
      final currentConnection = window.connectionId();
      if (connection != currentConnection ||
          result.deviceId != window.deviceId ||
          (connection != null && result.connectionId != connection)) {
        return;
      }
      _update(result.value.screenOn, result.value.locked);
    } catch (_) {
      if (!_disposed && generation == _generation && window.isCurrent) {
        _update(null, null);
      }
    } finally {
      _reading = false;
    }
  }

  void invalidate() {
    if (_disposed) return;
    _generation++;
    _update(null, null);
  }

  /// 轮询每 3 秒一次；状态没变时不通知，远控页不跟着重建。
  void _update(bool? screenOn, bool? locked) {
    if (screenOn == _screenOn && locked == _screenLocked) return;
    _screenOn = screenOn;
    _screenLocked = locked;
    onChanged();
  }

  void dispose() {
    _disposed = true;
    _timer?.cancel();
  }
}

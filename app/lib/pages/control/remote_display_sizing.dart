import 'package:fscrcpy/core/control/virtual_display_policy.dart';

import 'dart:async';

import 'package:flutter/foundation.dart' show ValueChanged, VoidCallback;
import 'package:flutter/widgets.dart' show Size;
import 'package:fscrcpy/core/control/remote_control.dart';
import 'package:fscrcpy/core/control/remote_display_settings.dart';
import 'package:fscrcpy/core/control/video_display.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/pages/control/remote_input_owner.dart';
import 'package:fscrcpy/pages/control/remote_presentation.dart';
import 'package:fscrcpy/pages/control/remote_window.dart';
import 'package:fscrcpy/core/media/models/video_session_view.dart';

/// 单个远控窗口的尺寸适配，持有防抖、输入法过渡和在途调整状态。
class RemoteDisplaySizing {
  RemoteDisplaySizing({
    required this.window,
    required this.displays,
    required this.inputs,
    required this.foreground,
    required this.onChanged,
    required this.onFailure,
  });

  final RemoteWindow window;
  final VideoDisplayControl displays;
  final RemoteInputOwner inputs;
  final bool Function() foreground;
  final VoidCallback onChanged;
  final ValueChanged<Object> onFailure;
  final _initialViewport = Completer<Size>();
  Size? _viewport;
  ({int width, int height})? _requested;
  ({int width, int height})? _scheduled;
  RemoteBinding? _scheduledBinding;
  ({int width, int height})? _lastGeometry;
  Timer? _timer;
  bool _auto = false;
  bool pixelFit = false;
  bool _virtual = false;
  ({int width, int height})? _failedTarget;

  ({int width, int height})? _dimensions(Size size) {
    final target = pixelFit
        ? RemoteDisplaySettings.windowPixels(size)
        : const RemoteDisplaySettings(
            DevicePreferences(remoteAspectRatio: ScreenAspectRatio.automatic),
          ).dimensions(size);
    if (target == null || !_virtual) return target;
    return VirtualDisplayPolicy.fit(
      target,
      window.presentation.session?.session.quality?.maxSize ?? 0,
    );
  }

  bool _resizing = false;
  bool _waitingForIme = false;
  bool _keyboardVisible = false;
  Size? _imeRequestedWindowSize;
  bool _disposed = false;

  Future<Size> get initialViewport => _initialViewport.future;
  bool get _imeBlocked => _waitingForIme || _keyboardVisible;
  bool get _hasInputAuthority =>
      window.isCurrent &&
      window.presentation.canSendInput(
        foreground: foreground(),
        ownerCurrent: window.view?.isCurrent == true,
      );
  bool get canSendInput => !_disposed && !_resizing && _hasInputAuthority;

  void bind(VideoSessionView view) {
    final session = view.session;
    cancel();
    _failedTarget = null;
    _requested = null;
    _lastGeometry = null;
    _virtual =
        session.packageName != null || session.destination?.desktop == true;
    _auto = session.displayAuto;
    if (session.displayWidth case final width?) {
      if (session.displayHeight case final height?) {
        _requested = (width: width, height: height);
      }
    }
  }

  void requestIme(Size windowSize) {
    _waitingForIme = true;
    _imeRequestedWindowSize = windowSize;
    _timer?.cancel();
  }

  void finishIme() {
    if (_disposed || !_waitingForIme) return;
    _waitingForIme = false;
    onChanged();
  }

  void observeInsets({
    required bool keyboardVisible,
    required Size windowSize,
  }) {
    _keyboardVisible = keyboardVisible;
    // 硬件键盘可能没有 inset；宿主真实尺寸变化仍须结束同窗口的输入法等待。
    if (keyboardVisible ||
        (_waitingForIme && _imeRequestedWindowSize != windowSize)) {
      _waitingForIme = false;
    }
    if (_imeBlocked) _timer?.cancel();
  }

  void reconsider({bool retry = false}) {
    if (retry) _failedTarget = null;
    if (_viewport case final size?) observeViewport(size);
  }

  void observeViewport(Size size) {
    if (_disposed) return;
    if (_imeBlocked) {
      _timer?.cancel();
      return;
    }
    if (size.isEmpty || !size.width.isFinite || !size.height.isFinite) return;
    _viewport = size;
    if (!_initialViewport.isCompleted) _initialViewport.complete(size);
    if (!_auto || window.presentation.sessionId.isEmpty || !canSendInput) {
      return;
    }
    final target = _dimensions(size);
    if (target != _failedTarget) _failedTarget = null;
    if (target == null || target == _requested || target == _failedTarget) {
      cancel();
      return;
    }
    final binding = window.presentation.binding;
    // 5.2 对虚拟屏在首条请求后合并 300 ms，拖动中按周期送最新值。
    // 整机仍只在拖动结束后修改系统分辨率。
    if (_timer?.isActive == true &&
        _scheduledBinding == binding &&
        (_virtual || _scheduled == target)) {
      _scheduled = target;
      return;
    }
    _timer?.cancel();
    _scheduled = target;
    _scheduledBinding = binding;
    _timer = Timer(Duration(milliseconds: _virtual ? 80 : 250), () async {
      final latest = _scheduled;
      if (latest == null) return;
      if (!canSendInput ||
          binding != window.presentation.binding ||
          _imeBlocked) {
        return;
      }
      _resizing = true;
      onChanged();
      try {
        await inputs.releaseInputs();
        if (_disposed ||
            !_hasInputAuthority ||
            binding != window.presentation.binding ||
            _imeBlocked) {
          return;
        }
        await displays.resizeDisplay(
          ControlTarget(
            sessionId: binding.$1,
            captureGeneration:
                window.presentation.session?.session.captureGeneration,
          ),
          latest,
        );
        if (binding == window.presentation.binding) _requested = latest;
      } catch (failure) {
        if (!_disposed && binding == window.presentation.binding) {
          _failedTarget = latest;
          onFailure(failure);
        }
      } finally {
        if (!_disposed) {
          _resizing = false;
          onChanged();
          reconsider();
        }
      }
    });
  }

  void observeGeometry() {
    if (!_auto || _viewport == null || _virtual) return;
    final session = window.presentation.session;
    final width = session?.session.width;
    final height = session?.session.height;
    if (width == null || height == null || width <= 0 || height <= 0) return;
    final geometry = (width: width, height: height);
    if (geometry == _lastGeometry) return;
    _lastGeometry = geometry;
    final target = _dimensions(_viewport!);
    if (target != null &&
        (width / height - target.width / target.height).abs() > .005) {
      // 手机旋转改变自然坐标映射，视口未变也要重新适配。
      _requested = null;
      reconsider();
    }
  }

  void cancel() {
    _timer?.cancel();
    _scheduled = null;
    _scheduledBinding = null;
  }

  void dispose() {
    _disposed = true;
    cancel();
    if (!_initialViewport.isCompleted) _initialViewport.complete(Size.zero);
  }
}

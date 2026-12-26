import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:fscrcpy/core/control/models/app_launch_record.dart';
import 'package:fscrcpy/core/control/remote_control.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/pages/control/remote_input_queue.dart';
import 'package:fscrcpy/pages/control/remote_presentation.dart';
import 'package:fscrcpy/pages/control/remote_trackpad_gesture.dart';
import 'package:fscrcpy/pages/control/remote_window.dart';
import 'package:fscrcpy/utils/source_coordinates.dart';
import 'package:fscrcpy/widgets/remote_failure.dart';

class _HeldKey {
  _HeldKey(this.binding);

  final RemoteBinding binding;
}

/// 单窗口输入所有者：捕获绑定和采集代际，维护手势、持键与组合编辑，并有序排空释放。
/// 页面只提供当前准入资格与呈现通知，不持有协议输入集合或队列。
class RemoteInputOwner {
  RemoteInputOwner({
    required this.window,
    required this._foreground,
    required this._enabled,
    required this._onChanged,
    required this._onUnknownLaunch,
    this._mouseShortcuts,
    this.onClipboardShortcut,
    this.onZoom,
  }) : _control = window.control {
    // 输入法可能只结束组合而不改文字，因此不能仅依赖控件的 onChanged。
    text.addListener(_textChanged);
  }

  final RemoteWindow window;
  final RemoteControl _control;
  final bool Function() _foreground;
  final bool Function() _enabled;
  final void Function() _onChanged;
  final void Function(AppLaunchRecord) _onUnknownLaunch;

  /// 鼠标右键返回、中键回主屏幕；关闭时屏蔽右键和中键。
  final bool Function()? _mouseShortcuts;

  /// 用户按了复制、剪切或粘贴快捷键。
  final VoidCallback? onClipboardShortcut;

  /// 放大（1）、缩小（-1）或恢复默认大小（0）当前窗口；没有桌面窗口时为空。
  final void Function(int direction)? onZoom;
  bool _disposed = false;
  static const inputSentinel = '\u200B';
  final text = TextEditingController(text: inputSentinel);
  final _activePointers = <int>{};
  final _pointerPositions = <int, ControlTouch>{};
  final _heldKeys = <int, _HeldKey>{};
  final _keyRepeats = <int, int>{};
  final _trackpads = <int, RemoteTrackpadGesture>{};
  final _mirrored = <int>{};
  final _bindingCaptures = <RemoteBinding, int>{};
  String _previousText = inputSentinel;
  bool _resettingText = false;
  RemotePresentation get presentation => window.presentation;
  String get sessionId => presentation.sessionId;
  bool get canSendInput => !_disposed && _enabled();
  late final _inputQueue = RemoteInputQueue(
    dispatch: _dispatchInput,
    admits: _admitsInput,
  );
  Future<void> get idle => _inputQueue.idle;

  Future<void> releaseInputs({RemoteBinding? binding}) {
    final outgoing = binding ?? presentation.binding;
    resetTextInput();
    var completion = releasePointers(binding: binding);
    final keys = Map<int, _HeldKey>.from(_heldKeys);
    _heldKeys.clear();
    _keyRepeats.clear();
    if (!presentation.controlAvailable && binding == null) return completion;
    for (final entry in keys.entries) {
      if (entry.value.binding != outgoing) {
        continue;
      }
      completion = send(
        ControlAction.key(entry.key, action: .up),
        binding: outgoing,
      );
    }
    return completion;
  }

  Future<void> releasePointers({RemoteBinding? binding}) {
    final releases = _pointerPositions.values.toList();
    _activePointers.clear();
    _pointerPositions.clear();
    _trackpads.clear();
    _mirrored.clear();
    if (!presentation.controlAvailable && binding == null) {
      return presentation.reconcileOnly ? idle : Future<void>.value();
    }
    // 物理按键松开可能已入队但持有记录已移除，停止或替换会话前仍需排空输入。
    Future<void> completion = idle;
    for (final params in releases) {
      completion = send(
        params.copyWith(action: .cancel, pressure: 0),
        binding: binding,
      );
    }
    return completion;
  }

  Future<void> send(ControlAction action, {RemoteBinding? binding}) {
    final outgoing = binding ?? presentation.binding;
    final currentCapture = presentation.session?.session.captureGeneration;
    if (outgoing == presentation.binding && currentCapture != null) {
      _bindingCaptures[outgoing] = currentCapture;
      while (_bindingCaptures.length > 32) {
        _bindingCaptures.remove(_bindingCaptures.keys.first);
      }
    }
    final target = ControlTarget(
      sessionId: outgoing.$1,
      captureGeneration: action.isInput ? _bindingCaptures[outgoing] : null,
      deviceId: action is ControlLaunchApplication ? window.deviceId : null,
    );
    return _inputQueue
        .enqueue(action, target, outgoing)
        .then<void>(
          (_) {},
          onError: (Object error, StackTrace stack) {
            if (error is! RequestFailure || error.code != 'control_busy') {
              Error.throwWithStackTrace(error, stack);
            }
            if (!_disposed && outgoing == presentation.binding) {
              presentation.revokeControl();
              presentation.failInput(
                (l10n) => l10n.controlInputBusy,
                error.code,
              );
              _onChanged();
            }
          },
        );
  }

  bool _admitsInput(
    ControlAction action,
    ControlTarget target,
    RemoteBinding binding,
  ) =>
      (action.isRelease || window.isCurrent) &&
      presentation.admitsQueuedInput(
        binding,
        action,
        foreground: _foreground(),
        ownerCurrent: window.view?.isCurrent == true,
      );

  Future<void> _dispatchInput(
    ControlAction action,
    ControlTarget target,
    RemoteBinding binding,
  ) async {
    try {
      await _control.sendControl(target, action);
    } catch (error) {
      if (!_disposed &&
          !presentation.exiting &&
          target.sessionId == sessionId) {
        if (action is ControlLaunchApplication && error is AppLaunchUncertain) {
          final record = error.record;
          if (record.unresolved &&
              record.operationId != target.sessionId &&
              record.sessionId == target.sessionId &&
              record.deviceId == window.deviceId &&
              record.packageName == action.packageName) {
            _onUnknownLaunch(record);
            return;
          }
        }
        if (binding != presentation.binding) return;
        if ([
          'not_found',
          'disconnected',
          'not_connected',
          'session_required',
        ].contains(remoteFailureCode(error))) {
          presentation.revokeControl();
        }
        unawaited(releaseInputs());
        presentation.failInput(
          (_) => remoteFailure(error),
          remoteFailureCode(error),
        );
        _onChanged();
      }
    }
  }

  void pointer(
    PointerEvent event,
    ControlTouchAction action,
    Size viewport,
    Size source,
  ) {
    if (!canSendInput) {
      return;
    }
    if (action == .down) {
      // 只有落在画面里的按下才开始手势。
      if (sourcePoint(event.localPosition, viewport, source) == null) return;
      if (_mouseNavigation(event)) return;
      _activePointers.add(event.pointer);
      if (event.kind == PointerDeviceKind.mouse &&
          event.buttons == kPrimaryButton &&
          HardwareKeyboard.instance.isControlPressed) {
        _mirrored.add(event.pointer);
      }
    }
    if (!_activePointers.contains(event.pointer)) return;
    // 中途移出画面时贴着边缘继续：快速滑动常在窗外松手，取消会让手机上的翻页弹回去。
    final point = sourcePoint(
      event.localPosition,
      viewport,
      source,
      clamp: true,
    );
    if (point == null) return;
    if (_mirrored.contains(event.pointer)) {
      _touch(event.pointer, action, point, source);
      _touch(
        event.pointer + _mirrorPointer,
        action,
        Offset(source.width - 1 - point.dx, source.height - 1 - point.dy),
        source,
      );
      if (action == .up || action == .cancel) {
        _activePointers.remove(event.pointer);
        _mirrored.remove(event.pointer);
      }
      return;
    }
    final previousButtons = _pointerPositions[event.pointer]?.buttons ?? 0;
    final changedButtons = (previousButtons ^ event.buttons) & 31;
    final wireAction =
        event.kind == PointerDeviceKind.mouse &&
            action == .move &&
            changedButtons != 0
        ? (event.buttons & changedButtons != 0
              ? ControlTouchAction.down
              : ControlTouchAction.up)
        : action;
    final params = ControlTouch(
      (
        x: point.dx.round().clamp(0, source.width.round() - 1),
        y: point.dy.round().clamp(0, source.height.round() - 1),
        width: source.width.round(),
        height: source.height.round(),
      ),
      action: wireAction,
      pointerId: event.pointer,
      pressure: wireAction == .up || wireAction == .cancel
          ? 0
          : _normalizedPressure(event),
      mouse: event.kind == PointerDeviceKind.mouse,
      buttons: event.kind == PointerDeviceKind.mouse ? event.buttons & 31 : 0,
      actionButton:
          event.kind == PointerDeviceKind.mouse &&
              (wireAction == .down || wireAction == .up)
          ? changedButtons
          : 0,
    );
    if (action == .down || action == .move) {
      _pointerPositions[event.pointer] = params;
    }
    unawaited(send(params));
    if (action == .up || action == .cancel) {
      _activePointers.remove(event.pointer);
      _pointerPositions.remove(event.pointer);
    }
  }

  /// 第二根手指的触点编号偏移：Ctrl＋拖动和触控板捏合共用。
  static const _mirrorPointer = 1 << 40;

  bool _mouseNavigation(PointerEvent event) {
    if (event.kind != PointerDeviceKind.mouse) return false;
    if (_mouseShortcuts?.call() == false) {
      return event.buttons == kSecondaryButton ||
          event.buttons == kMiddleMouseButton;
    }
    final code = switch (event.buttons) {
      kSecondaryButton || kBackMouseButton => 4,
      kMiddleMouseButton => 3,
      _ => null,
    };
    if (code == null) return false;
    _press(code);
    return true;
  }

  void _touch(
    int pointerId,
    ControlTouchAction action,
    Offset point,
    Size source,
  ) {
    final params = ControlTouch(
      (
        x: point.dx.round().clamp(0, source.width.round() - 1),
        y: point.dy.round().clamp(0, source.height.round() - 1),
        width: source.width.round(),
        height: source.height.round(),
      ),
      action: action,
      pointerId: pointerId,
      pressure: action == .up || action == .cancel ? 0 : 1,
    );
    if (action == .up || action == .cancel) {
      _pointerPositions.remove(pointerId);
    } else {
      _pointerPositions[pointerId] = params;
    }
    unawaited(send(params));
  }

  /// 触控板双指手势。系统把它和滚轮分开上报，滚轮见 [scroll]。
  void trackpad(PointerEvent event, Size viewport, Size source) {
    switch (event) {
      case PointerPanZoomStartEvent():
        final origin = sourcePoint(event.localPosition, viewport, source);
        if (!canSendInput || origin == null) return;
        _trackpads[event.pointer] = RemoteTrackpadGesture(
          origin: origin,
          source: source,
          perPixel: math.max(
            source.width / viewport.width,
            source.height / viewport.height,
          ),
        );
      case PointerPanZoomUpdateEvent(:final localPan, :final scale):
        final gesture = _trackpads[event.pointer];
        if (gesture == null || !canSendInput) return;
        _fingers(event.pointer, gesture, gesture.update(localPan, scale));
      case PointerPanZoomEndEvent():
        final gesture = _trackpads.remove(event.pointer);
        if (gesture == null || !canSendInput) return;
        _fingers(event.pointer, gesture, gesture.end());
      default:
    }
  }

  void _fingers(
    int pointer,
    RemoteTrackpadGesture gesture,
    List<RemoteFinger> fingers,
  ) {
    for (final (:finger, :action, :point) in fingers) {
      _touch(pointer + finger * _mirrorPointer, action, point, gesture.source);
    }
  }

  double _normalizedPressure(PointerEvent event) {
    final span = event.pressureMax - event.pressureMin;
    if (!event.pressure.isFinite || !span.isFinite || span <= 0) return 1;
    return ((event.pressure - event.pressureMin) / span).clamp(0.0, 1.0);
  }

  void hover(PointerHoverEvent event, Size viewport, Size source) {
    if (!canSendInput || event.kind != PointerDeviceKind.mouse) return;
    final point = sourcePoint(event.localPosition, viewport, source);
    if (point == null) return;
    unawaited(
      send(
        ControlAction.touch(
          (
            x: point.dx.round().clamp(0, source.width.round() - 1),
            y: point.dy.round().clamp(0, source.height.round() - 1),
            width: source.width.round(),
            height: source.height.round(),
          ),
          action: .hover,
          mouse: true,
          pointerId: 0,
          pressure: 0,
          buttons: event.buttons & 31,
        ),
      ),
    );
  }

  void scroll(PointerSignalEvent event, Size viewport, Size source) {
    if (!canSendInput || event is! PointerScrollEvent) return;
    final point = sourcePoint(event.localPosition, viewport, source);
    if (point == null) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      unawaited(
        send(
          ControlAction.scroll(
            (
              x: point.dx.round().clamp(0, source.width.round() - 1),
              y: point.dy.round().clamp(0, source.height.round() - 1),
              width: source.width.round(),
              height: source.height.round(),
            ),
            // Flutter 普通滚轮一格对应 20 逻辑像素。
            horizontal: -event.scrollDelta.dx / 20,
            vertical: -event.scrollDelta.dy / 20,
            buttons: event.buttons & 31,
          ),
        ),
      );
    });
  }

  void resetTextInput() {
    _previousText = inputSentinel;
    _resettingText = true;
    text.value = const TextEditingValue(
      text: inputSentinel,
      selection: TextSelection.collapsed(offset: 1),
    );
    _resettingText = false;
  }

  void _textChanged() {
    if (_resettingText) return;
    if (!canSendInput) {
      resetTextInput();
      return;
    }
    // 只发送已提交的输入法文字，拼音和候选组合保留在本机。
    if (text.value.composing.isValid && !text.value.composing.isCollapsed) {
      return;
    }
    final next = text.text;
    final before = _previousText.characters.toList();
    final after = next.characters.toList();
    var common = 0;
    while (common < before.length &&
        common < after.length &&
        before[common] == after[common]) {
      common++;
    }
    for (var i = common; i < before.length; i++) {
      unawaited(send(const ControlAction.key(67, action: .down)));
      unawaited(send(const ControlAction.key(67, action: .up)));
    }
    final added = after.skip(common).join().replaceAll(inputSentinel, '');
    if (added.isNotEmpty) {
      unawaited(send(ControlAction.text(added)));
    }
    _previousText = next;
    if (after.length > 128) {
      final retained =
          '$inputSentinel${after.skip(after.length - 64).join().replaceAll(inputSentinel, '')}';
      _previousText = retained;
      _resettingText = true;
      text.value = TextEditingValue(
        text: retained,
        selection: TextSelection.collapsed(offset: retained.length),
      );
      _resettingText = false;
    }
    // 保留一个不可见字符，使本机缓冲区清空后退格仍能删除远端已有文字。
    if (next.isEmpty) {
      resetTextInput();
    }
  }

  KeyEventResult key(KeyEvent event, {required bool ime}) {
    final codes = {
      LogicalKeyboardKey.escape: 4,
      LogicalKeyboardKey.goBack: 4,
      LogicalKeyboardKey.enter: 66,
      LogicalKeyboardKey.backspace: 67,
      LogicalKeyboardKey.tab: 61,
      LogicalKeyboardKey.arrowUp: 19,
      LogicalKeyboardKey.arrowDown: 20,
      LogicalKeyboardKey.arrowLeft: 21,
      LogicalKeyboardKey.arrowRight: 22,
      LogicalKeyboardKey.home: 122,
      LogicalKeyboardKey.end: 123,
      LogicalKeyboardKey.pageUp: 92,
      LogicalKeyboardKey.pageDown: 93,
      LogicalKeyboardKey.insert: 124,
      LogicalKeyboardKey.controlLeft: 113,
      LogicalKeyboardKey.controlRight: 114,
      LogicalKeyboardKey.shiftLeft: 59,
      LogicalKeyboardKey.shiftRight: 60,
      LogicalKeyboardKey.altLeft: 57,
      LogicalKeyboardKey.altRight: 58,
      LogicalKeyboardKey.metaLeft: 117,
      LogicalKeyboardKey.metaRight: 118,
      LogicalKeyboardKey.space: 62,
      LogicalKeyboardKey.minus: 69,
      LogicalKeyboardKey.equal: 70,
      LogicalKeyboardKey.bracketLeft: 71,
      LogicalKeyboardKey.bracketRight: 72,
      LogicalKeyboardKey.backslash: 73,
      LogicalKeyboardKey.semicolon: 74,
      LogicalKeyboardKey.quote: 75,
      LogicalKeyboardKey.slash: 76,
      LogicalKeyboardKey.backquote: 68,
      LogicalKeyboardKey.comma: 55,
      LogicalKeyboardKey.period: 56,
      LogicalKeyboardKey.delete: 112,
    };
    final logical = event.logicalKey.keyId;
    final code =
        codes[event.logicalKey] ??
        (logical >= 0x61 && logical <= 0x7a ? logical - 0x61 + 29 : null) ??
        (logical >= 0x30 && logical <= 0x39 ? logical - 0x30 + 7 : null) ??
        (event.logicalKey.keyId >= LogicalKeyboardKey.f1.keyId &&
                event.logicalKey.keyId <= LogicalKeyboardKey.f12.keyId
            ? event.logicalKey.keyId - LogicalKeyboardKey.f1.keyId + 131
            : null);
    final keyboard = HardwareKeyboard.instance;
    final metaState =
        (keyboard.isShiftPressed ? 0x1 : 0) |
        (keyboard.isAltPressed ? 0x2 : 0) |
        (keyboard.isControlPressed ? 0x1000 : 0) |
        (keyboard.isMetaPressed && !_apple ? 0x10000 : 0) |
        (keyboard.lockModesEnabled.contains(KeyboardLockMode.capsLock)
            ? 0x100000
            : 0) |
        (keyboard.lockModesEnabled.contains(KeyboardLockMode.numLock)
            ? 0x200000
            : 0);

    if (event is KeyUpEvent && code != null) {
      final held = _heldKeys.remove(code);
      _keyRepeats.remove(code);
      if (held == null) return KeyEventResult.ignored;
      if (held.binding == presentation.binding &&
          presentation.controlAvailable) {
        unawaited(
          send(ControlAction.key(code, action: .up, metaState: metaState)),
        );
      }
      return KeyEventResult.handled;
    }
    if (!canSendInput) return KeyEventResult.ignored;
    final composing =
        ime &&
        text.value.composing.isValid &&
        !text.value.composing.isCollapsed;
    // 正在选字：方向键、回车、退格和 Esc 都归本机输入法。
    if (composing) return KeyEventResult.ignored;
    if (_shortcut(event, code, metaState) case final result?) return result;
    // 用本机输入法时，文字、回车和退格由输入框交给手机，其余按键照常发送。
    if (ime &&
        !_imePassThrough.contains(code) &&
        (code == null || !keyboard.isControlPressed || keyboard.isAltPressed)) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent &&
        event.character?.isNotEmpty == true &&
        event.character!.runes.any((rune) => rune > 127) &&
        !keyboard.isControlPressed &&
        !keyboard.isAltPressed &&
        !keyboard.isMetaPressed) {
      unawaited(send(ControlAction.text(event.character!)));
      return KeyEventResult.handled;
    }
    if (code != null) {
      if (event is KeyRepeatEvent && !_heldKeys.containsKey(code)) {
        return KeyEventResult.ignored;
      }
      _heldKeys[code] = _HeldKey(presentation.binding);
      final repeat = event is KeyRepeatEvent ? (_keyRepeats[code] ?? 0) + 1 : 0;
      _keyRepeats[code] = repeat;
      unawaited(
        send(
          ControlAction.key(
            code,
            action: event is KeyUpEvent ? .up : .down,
            repeat: repeat,
            metaState: metaState,
          ),
        ),
      );
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent && event.character?.isNotEmpty == true) {
      unawaited(send(ControlAction.text(event.character!)));
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  static bool get _apple =>
      defaultTargetPlatform == TargetPlatform.macOS ||
      defaultTargetPlatform == TargetPlatform.iOS;

  static const _imePassThrough = {
    4, // 返回
    19, 20, 21, 22, // 方向键
    61, // Tab
    92, 93, 122, 123, // 翻页、行首、行尾
    112, // 向后删除
  };

  /// 主控的快捷键：Mac 和 iPad 用 ⌘，其他平台用 Ctrl 和 Alt，结果相同。
  /// 返回空表示不是快捷键，按普通按键处理。
  KeyEventResult? _shortcut(KeyEvent event, int? code, int metaState) {
    final keyboard = HardwareKeyboard.instance;
    final key = event.logicalKey;
    if (_apple) {
      // ⌘ 本身不发给手机：安卓把单独按下它当作打开搜索或应用列表。
      if (key == LogicalKeyboardKey.metaLeft ||
          key == LogicalKeyboardKey.metaRight) {
        return KeyEventResult.ignored;
      }
      if (!keyboard.isMetaPressed) return null;
      // 留给系统和应用菜单。
      if (_systemKeys.contains(key)) return KeyEventResult.ignored;
    }
    final navigate = _apple ? keyboard.isMetaPressed : keyboard.isAltPressed;
    if (navigate) {
      final target = switch (key) {
        LogicalKeyboardKey.digit1 => 3,
        LogicalKeyboardKey.digit2 => 187,
        _ => null,
      };
      if (target != null) {
        if (event is KeyDownEvent) _press(target);
        return KeyEventResult.handled;
      }
      final zoom = switch (key) {
        LogicalKeyboardKey.equal ||
        LogicalKeyboardKey.add ||
        LogicalKeyboardKey.numpadAdd => 1,
        LogicalKeyboardKey.minus || LogicalKeyboardKey.numpadSubtract => -1,
        LogicalKeyboardKey.digit0 => 0,
        _ => null,
      };
      if (zoom != null && onZoom != null) {
        onZoom!(zoom);
        return KeyEventResult.handled;
      }
    }
    final edit = _apple
        ? keyboard.isMetaPressed
        : keyboard.isControlPressed && !keyboard.isAltPressed;
    if (!edit) return null;
    if (key == LogicalKeyboardKey.keyV && !keyboard.isShiftPressed) {
      if (event is KeyDownEvent) unawaited(paste());
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent &&
        (key == LogicalKeyboardKey.keyC || key == LogicalKeyboardKey.keyX)) {
      onClipboardShortcut?.call();
    }
    if (!_apple || code == null) return null;
    // macOS 按住 ⌘ 时不上报字母键抬起，按下和抬起一起发。
    _press(code, metaState: metaState | 0x1000);
    return KeyEventResult.handled;
  }

  static final _systemKeys = {
    LogicalKeyboardKey.keyQ,
    LogicalKeyboardKey.keyW,
    LogicalKeyboardKey.keyH,
    LogicalKeyboardKey.keyM,
    LogicalKeyboardKey.comma,
    LogicalKeyboardKey.backquote,
    LogicalKeyboardKey.tab,
  };

  void _press(int code, {int metaState = 0}) {
    unawaited(
      send(ControlAction.key(code, action: .down, metaState: metaState)),
    );
    unawaited(send(ControlAction.key(code, action: .up, metaState: metaState)));
  }

  /// 把本机剪贴板的文字粘贴到手机当前的输入框；本机没有文字时让手机粘贴它自己的内容。
  Future<void> paste() async {
    final binding = presentation.binding;
    final local = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    if (!canSendInput || binding != presentation.binding) return;
    if (local == null || local.isEmpty) {
      _press(50, metaState: 0x1000);
      return;
    }
    unawaited(send(ControlAction.paste(local), binding: binding));
    onClipboardShortcut?.call();
  }

  Future<void> tapKey(int code) async {
    final held = _HeldKey(presentation.binding);
    _heldKeys[code] = held;
    try {
      await send(ControlAction.key(code, action: .down), binding: held.binding);
    } finally {
      // 生命周期已排队释放或新按键接管后，旧工具动作不能再次释放，更不能继承新捕获。
      if (identical(_heldKeys[code], held)) {
        _heldKeys.remove(code);
        await send(ControlAction.key(code, action: .up), binding: held.binding);
      }
    }
  }

  void dispose({required Future<void> afterInput}) {
    if (_disposed) return;
    _disposed = true;
    text.removeListener(_textChanged);
    text.dispose();
    unawaited(afterInput.whenComplete(_inputQueue.close));
  }
}

import 'dart:math' as math;
import 'dart:ui';

import 'package:fscrcpy/core/control/models/control_action.dart';

typedef RemoteFinger = ({int finger, ControlTouchAction action, Offset point});

/// 触控板双指手势换成手机上的手指：滑动是一根手指拖动，捏合是两根手指开合。
///
/// 不换成滚轮：滚轮没有惯性，桌面翻页、相册和地图也不按手指的方式响应。
/// 坐标都是手机画面像素；[perPixel] 是主控一个逻辑像素对应的画面像素数。
final class RemoteTrackpadGesture {
  RemoteTrackpadGesture({
    required Offset origin,
    required this.source,
    required this.perPixel,
  }) : _start = _inside(origin, source);

  /// 手指落点离边缘至少这么远，避免贴边滑动触发手机的返回和回桌面手势。
  static const _edge = .08;
  static const _panSlop = 3.0;
  static const _pinchSlop = .04;

  final Size source;
  final double perPixel;
  final Offset _start;
  Offset _base = Offset.zero;
  Offset? _finger;
  (Offset, Offset)? _pinch;

  static Offset _inside(Offset point, Size source) => Offset(
    point.dx.clamp(source.width * _edge, source.width * (1 - _edge)),
    point.dy.clamp(source.height * _edge, source.height * (1 - _edge)),
  );

  List<RemoteFinger> update(Offset pan, double scale) {
    if (_pinch == null && _finger == null) {
      if ((scale - 1).abs() > _pinchSlop) return _movePinch(scale);
      if (pan.distance < _panSlop) return const [];
      _base = pan;
      _finger = _start;
      return [(finger: 0, action: .down, point: _start)];
    }
    if (_pinch != null) return _movePinch(scale);
    final target = _start + (pan - _base) * perPixel;
    final inside = Offset(
      target.dx.clamp(1, source.width - 2),
      target.dy.clamp(1, source.height - 2),
    );
    _finger = inside;
    if (inside == target) {
      return [(finger: 0, action: .move, point: inside)];
    }
    // 手指到了画面边缘还在滑：抬起后从起点重新按下，长列表可以一直滑下去。
    _base = pan;
    _finger = _start;
    return [
      (finger: 0, action: .move, point: inside),
      (finger: 0, action: .up, point: inside),
      (finger: 0, action: .down, point: _start),
    ];
  }

  List<RemoteFinger> _movePinch(double scale) {
    final side = math.min(source.width, source.height);
    final reach = Offset((side * .18 * scale).clamp(side * .03, side * .42), 0);
    final center = Offset(
      _start.dx.clamp(side * .45, source.width - side * .45),
      _start.dy,
    );
    final action = _pinch == null
        ? ControlTouchAction.down
        : ControlTouchAction.move;
    final fingers = (center - reach, center + reach);
    _pinch = fingers;
    return [
      (finger: 0, action: action, point: fingers.$1),
      (finger: 1, action: action, point: fingers.$2),
    ];
  }

  List<RemoteFinger> end() {
    if (_pinch case (final first, final second)) {
      _pinch = null;
      return [
        (finger: 1, action: .up, point: second),
        (finger: 0, action: .up, point: first),
      ];
    }
    final finger = _finger;
    _finger = null;
    return finger == null
        ? const []
        : [(finger: 0, action: .up, point: finger)];
  }
}

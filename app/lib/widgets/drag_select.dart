import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// 列表项向 [DragSelectRegion] 报告自己是谁；不能选的项不包这一层。
class DragSelectItem extends StatelessWidget {
  const DragSelectItem({super.key, required this.id, required this.child});

  final String id;
  final Widget child;

  @override
  Widget build(BuildContext context) => MetaData(
    metaData: _DragSelectTarget(id, context),
    behavior: HitTestBehavior.translucent,
    child: child,
  );
}

final class _DragSelectTarget {
  const _DragSelectTarget(this.id, this.context);
  final String id;
  final BuildContext context;
}

/// 长按进入选择，手指不抬起继续拖动就一路连选，拖到边缘自动滚动。
///
/// 文件和相册共用；[order] 是当前看得到的顺序，连选按它取首尾之间的条目。
class DragSelectRegion extends StatefulWidget {
  const DragSelectRegion({
    super.key,
    required this.order,
    required this.selected,
    required this.onChanged,
    required this.child,
    this.enabled = true,
  });

  final List<String> order;
  final Set<String> selected;
  final ValueChanged<Set<String>> onChanged;
  final bool enabled;
  final Widget child;

  @override
  State<DragSelectRegion> createState() => _DragSelectRegionState();
}

class _DragSelectRegionState extends State<DragSelectRegion> {
  Set<String> _base = const {};
  String? _from, _last;
  Offset? _pointer;
  EdgeDraggingAutoScroller? _scroller;

  _DragSelectTarget? _at(Offset position) {
    final result = HitTestResult();
    WidgetsBinding.instance.hitTestInView(
      result,
      position,
      View.of(context).viewId,
    );
    for (final entry in result.path) {
      if (entry.target case RenderMetaData(
        metaData: final _DragSelectTarget target,
      )) {
        return target;
      }
    }
    return null;
  }

  void _begin(LongPressStartDetails details) {
    final target = _at(details.globalPosition);
    if (target == null) return;
    HapticFeedback.mediumImpact();
    _base = widget.selected;
    _from = _last = target.id;
    _pointer = details.globalPosition;
    final scrollable = Scrollable.maybeOf(target.context);
    _scroller = scrollable == null
        ? null
        : EdgeDraggingAutoScroller(
            scrollable,
            velocityScalar: 20,
            onScrollViewScrolled: () {
              _extend();
              _scrollAtEdge();
            },
          );
    widget.onChanged({..._base, target.id});
  }

  void _move(LongPressMoveUpdateDetails details) {
    if (_from == null) return;
    _pointer = details.globalPosition;
    _extend();
    _scrollAtEdge();
  }

  void _scrollAtEdge() {
    if (_pointer case final pointer?) {
      _scroller?.startAutoScrollIfNecessary(
        Rect.fromCenter(center: pointer, width: 1, height: 96),
      );
    }
  }

  void _extend() {
    final from = _from, pointer = _pointer;
    if (from == null || pointer == null) return;
    final id = _at(pointer)?.id;
    if (id == null || id == _last) return;
    final start = widget.order.indexOf(from), end = widget.order.indexOf(id);
    if (start < 0 || end < 0) return;
    _last = id;
    HapticFeedback.selectionClick();
    widget.onChanged({
      ..._base,
      ...widget.order.getRange(math.min(start, end), math.max(start, end) + 1),
    });
  }

  void _end() {
    _scroller?.stopAutoScroll();
    _scroller = null;
    _from = _last = null;
    _pointer = null;
  }

  @override
  void dispose() {
    _scroller?.stopAutoScroll();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.translucent,
    excludeFromSemantics: true,
    onLongPressStart: widget.enabled ? _begin : null,
    onLongPressMoveUpdate: widget.enabled ? _move : null,
    onLongPressEnd: widget.enabled ? (_) => _end() : null,
    onLongPressCancel: widget.enabled ? _end : null,
    child: widget.child,
  );
}

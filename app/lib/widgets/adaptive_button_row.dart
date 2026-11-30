import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// 等宽并排的一组按钮；任一按钮的标签在等分宽度里排不下一行时，改为上下排列、各自撑满。
///
/// 是否并排按每个按钮的实际最大固有宽度判断（标签、图形和内距都按当前语言和字号量出），
/// 不按语言或固定宽度。用于工作台概览的主次按钮、确认框的动作区（design.md「按钮」
/// 「菜单、确认框与抽屉」）。
class AdaptiveButtonRow extends MultiChildRenderObjectWidget {
  const AdaptiveButtonRow({
    super.key,
    required super.children,
    this.spacing = 0,
    this.reverseWhenStacked = false,
  });

  /// 并排时的横向间距与上下排列时的纵向间距。
  final double spacing;

  /// 上下排列时倒序：确认框里取消放在最下（design.md「菜单、确认框与抽屉」）。
  final bool reverseWhenStacked;

  @override
  RenderAdaptiveButtonRow createRenderObject(BuildContext context) =>
      RenderAdaptiveButtonRow(
        spacing: spacing,
        reverseWhenStacked: reverseWhenStacked,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderAdaptiveButtonRow renderObject,
  ) {
    renderObject
      ..spacing = spacing
      ..reverseWhenStacked = reverseWhenStacked;
  }
}

class _ButtonRowParentData extends ContainerBoxParentData<RenderBox> {}

/// [AdaptiveButtonRow] 的排版。[stacked] 供布局检查报告按钮是否改为上下排列。
class RenderAdaptiveButtonRow extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _ButtonRowParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _ButtonRowParentData> {
  RenderAdaptiveButtonRow({
    required this._spacing,
    required this._reverseWhenStacked,
  });

  double _spacing;
  set spacing(double value) {
    if (value == _spacing) return;
    _spacing = value;
    markNeedsLayout();
  }

  bool _reverseWhenStacked;
  set reverseWhenStacked(bool value) {
    if (value == _reverseWhenStacked) return;
    _reverseWhenStacked = value;
    markNeedsLayout();
  }

  /// 最近一次排版是否为上下排列。
  bool get stacked => _stacked;
  bool _stacked = false;

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _ButtonRowParentData) {
      child.parentData = _ButtonRowParentData();
    }
  }

  List<RenderBox> get _children {
    final list = <RenderBox>[];
    var child = firstChild;
    while (child != null) {
      list.add(child);
      child = childAfter(child);
    }
    return list;
  }

  double _widest(List<RenderBox> children) => children.fold(
    0.0,
    (widest, child) =>
        math.max(widest, child.getMaxIntrinsicWidth(double.infinity)),
  );

  /// 并排时每个按钮的宽度；为 null 时上下排列。
  double? _slot(double maxWidth, List<RenderBox> children) {
    if (children.isEmpty) return 0;
    final widest = _widest(children);
    if (!maxWidth.isFinite) return widest;
    final slot =
        (maxWidth - _spacing * (children.length - 1)) / children.length;
    return children.length == 1 || widest <= slot + .5 ? slot : null;
  }

  Size _layout(
    BoxConstraints constraints,
    Size Function(RenderBox child, BoxConstraints constraints) layoutChild, {
    bool position = false,
  }) {
    final children = _children;
    if (children.isEmpty) return constraints.smallest;
    final slot = _slot(constraints.maxWidth, children);
    if (position) _stacked = slot == null;
    if (slot != null) {
      final sizes = [
        for (final child in children)
          layoutChild(child, BoxConstraints.tightFor(width: slot)),
      ];
      final height = sizes.fold(0.0, (h, s) => math.max(h, s.height));
      if (position) {
        var x = 0.0;
        for (final (i, child) in children.indexed) {
          (child.parentData! as _ButtonRowParentData).offset = Offset(
            x,
            (height - sizes[i].height) / 2,
          );
          x += slot + _spacing;
        }
      }
      return constraints.constrain(
        Size(slot * children.length + _spacing * (children.length - 1), height),
      );
    }
    final width = constraints.maxWidth;
    final ordered = _reverseWhenStacked ? children.reversed : children;
    var y = 0.0;
    for (final child in ordered) {
      final size = layoutChild(child, BoxConstraints.tightFor(width: width));
      if (position) {
        (child.parentData! as _ButtonRowParentData).offset = Offset(0, y);
      }
      y += size.height + _spacing;
    }
    return constraints.constrain(Size(width, y - _spacing));
  }

  @override
  void performLayout() {
    size = _layout(constraints, (child, constraints) {
      child.layout(constraints, parentUsesSize: true);
      return child.size;
    }, position: true);
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) => _layout(
    constraints,
    (child, constraints) => child.getDryLayout(constraints),
  );

  @override
  double computeMinIntrinsicWidth(double height) => _children.fold(
    0.0,
    (widest, child) =>
        math.max(widest, child.getMinIntrinsicWidth(double.infinity)),
  );

  @override
  double computeMaxIntrinsicWidth(double height) {
    final children = _children;
    if (children.isEmpty) return 0;
    return _widest(children) * children.length +
        _spacing * (children.length - 1);
  }

  double _height(double width) {
    final children = _children;
    if (children.isEmpty) return 0;
    final slot = _slot(width, children);
    if (slot != null) {
      return children.fold(
        0.0,
        (h, child) => math.max(h, child.getMaxIntrinsicHeight(slot)),
      );
    }
    return children.fold(
          0.0,
          (h, child) => h + child.getMaxIntrinsicHeight(width) + _spacing,
        ) -
        _spacing;
  }

  @override
  double computeMinIntrinsicHeight(double width) => _height(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _height(width);

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) =>
      defaultComputeDistanceToFirstActualBaseline(baseline);

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

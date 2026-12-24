import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// 单行标签放不下时最多缩到的比例（design.md「按钮」：单行标签）。再窄就在末尾省略。
const singleLineMinScale = .85;

/// 缩到这个比例以内看不出差别：自适应布局判断「放得下」时可以按它折算，
/// 布局检查把更小的比例报告为「被挤压」。
const singleLineComfortScale = .92;

/// 用来折算系统文字放大倍数的字号。
const _probe = 14.0;

/// 按钮、分段、标签页、chip、导航项、底栏项、页头标题和小标题的文字。
///
/// 从不换行：放得下时按原样排一行；放不下时整体缩小，最多到 [minScale]
/// （系统放大文字时最多缩回到标准字号的 [minScale]）；仍放不下才在末尾省略。行高不随缩放变化，缩小后的字在原行高内垂直居中，基线随之移动，
/// 相邻图形和按钮高度保持不变。读屏始终读完整文字。
///
/// 样式、颜色和字重从 [style] 与外层 [DefaultTextStyle] 取得，与 [Text] 相同。
class SingleLineText extends StatelessWidget {
  const SingleLineText(
    this.data, {
    super.key,
    this.style,
    this.textAlign,
    this.semanticsLabel,
    this.minScale = singleLineMinScale,
  });

  final String data;
  final TextStyle? style;

  /// 文字比所给宽度窄时在宽度内的对齐方式；默认取外层 [DefaultTextStyle] 的对齐。
  final TextAlign? textAlign;
  final String? semanticsLabel;
  final double minScale;

  @override
  Widget build(BuildContext context) {
    final align = textAlign ?? DefaultTextStyle.of(context).textAlign;
    // 系统放大文字时可以缩回到接近标准字号，再省略：大字下标签仍完整
    // （design.md「文字」：200% 文字时关键动作不截断）。
    final enlarged = MediaQuery.textScalerOf(context).scale(_probe) / _probe;
    return _SingleLineFit(
      minScale: enlarged > 1 ? minScale / enlarged : minScale,
      textAlign: align ?? TextAlign.start,
      textDirection: Directionality.of(context),
      child: Text(
        data,
        style: style,
        textAlign: align,
        semanticsLabel: semanticsLabel,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

/// 不可拆开的数据片段（地址、序列号等）：作为一个整体参与换行，自身放不下一行时
/// 按 [SingleLineText] 缩小或省略，而不是从中间断开。
InlineSpan unbreakableSpan(String token, {TextStyle? style}) => WidgetSpan(
  alignment: PlaceholderAlignment.baseline,
  baseline: TextBaseline.alphabetic,
  child: SingleLineText(token, style: style),
);

/// [text] 中第一次出现的 [token] 换成 [unbreakableSpan]，其余部分照常换行。
/// [token] 不在 [text] 中时返回整段普通文字。
TextSpan textKeepingToken(String text, String? token, {TextStyle? style}) {
  final at = token == null || token.isEmpty ? -1 : text.indexOf(token);
  if (at < 0) return TextSpan(text: text, style: style);
  return TextSpan(
    style: style,
    children: [
      if (at > 0) TextSpan(text: text.substring(0, at)),
      unbreakableSpan(token!, style: style),
      if (at + token.length < text.length)
        TextSpan(text: text.substring(at + token.length)),
    ],
  );
}

class _SingleLineFit extends SingleChildRenderObjectWidget {
  const _SingleLineFit({
    required this.minScale,
    required this.textAlign,
    required this.textDirection,
    required super.child,
  });

  final double minScale;
  final TextAlign textAlign;
  final TextDirection textDirection;

  @override
  RenderSingleLineText createRenderObject(BuildContext context) =>
      RenderSingleLineText(
        minScale: minScale,
        textAlign: textAlign,
        textDirection: textDirection,
      );

  @override
  void updateRenderObject(
    BuildContext context,
    RenderSingleLineText renderObject,
  ) {
    renderObject
      ..minScale = minScale
      ..textAlign = textAlign
      ..textDirection = textDirection;
  }
}

/// [SingleLineText] 的排版：子文字按无限宽排一行，放不下时缩小或省略。
///
/// 公开 [scale] 与 [ellipsized]，供布局检查（`test_tools/layout_audit`）报告被挤压的标签。
class RenderSingleLineText extends RenderBox
    with RenderObjectWithChildMixin<RenderBox> {
  RenderSingleLineText({
    required this._minScale,
    required this._textAlign,
    required this._textDirection,
  });

  double _minScale;
  set minScale(double value) {
    if (value == _minScale) return;
    _minScale = value;
    markNeedsLayout();
  }

  TextAlign _textAlign;
  set textAlign(TextAlign value) {
    if (value == _textAlign) return;
    _textAlign = value;
    markNeedsLayout();
  }

  TextDirection _textDirection;
  set textDirection(TextDirection value) {
    if (value == _textDirection) return;
    _textDirection = value;
    markNeedsLayout();
  }

  /// 文字实际绘制的比例：1 为原大小。
  double get scale => _scale;
  double _scale = 1;

  /// 缩到 [singleLineMinScale] 仍放不下，末尾被省略。
  bool get ellipsized => _ellipsized;
  bool _ellipsized = false;

  /// 原大小排一行所需的宽度。
  double get naturalWidth => _naturalWidth;
  double _naturalWidth = 0;

  Offset _offset = Offset.zero;

  static const _epsilon = .5;

  BoxConstraints _childConstraints(BoxConstraints constraints, double width) =>
      BoxConstraints(maxWidth: width, maxHeight: constraints.maxHeight);

  /// 按 [constraints] 求出：子排版宽度上限、缩放比例、是否省略。
  ({double childMaxWidth, double scale, bool ellipsized}) _fit(
    BoxConstraints constraints,
    double natural,
  ) {
    final available = constraints.maxWidth;
    if (!available.isFinite || natural <= available + _epsilon) {
      return (childMaxWidth: double.infinity, scale: 1, ellipsized: false);
    }
    final scale = available <= 0 ? 0.0 : available / natural;
    if (scale >= _minScale) {
      return (childMaxWidth: double.infinity, scale: scale, ellipsized: false);
    }
    return (
      childMaxWidth: available / _minScale,
      scale: _minScale,
      ellipsized: true,
    );
  }

  double get _horizontalFactor => switch (_textAlign) {
    TextAlign.center => .5,
    TextAlign.left => 0,
    TextAlign.right => 1,
    TextAlign.end => _textDirection == TextDirection.ltr ? 1 : 0,
    TextAlign.start ||
    TextAlign.justify => _textDirection == TextDirection.ltr ? 0 : 1,
  };

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    _naturalWidth = child.getMaxIntrinsicWidth(double.infinity);
    final fit = _fit(constraints, _naturalWidth);
    child.layout(
      _childConstraints(constraints, fit.childMaxWidth),
      parentUsesSize: true,
    );
    _scale = fit.scale;
    _ellipsized = fit.ellipsized;
    final drawn = Size(child.size.width * _scale, child.size.height);
    size = constraints.constrain(drawn);
    _offset = Offset(
      (size.width - child.size.width * _scale) * _horizontalFactor,
      (size.height - child.size.height * _scale) / 2,
    );
  }

  @override
  Size computeDryLayout(covariant BoxConstraints constraints) {
    final child = this.child;
    if (child == null) return constraints.smallest;
    final natural = child.getMaxIntrinsicWidth(double.infinity);
    final fit = _fit(constraints, natural);
    final childSize = child.getDryLayout(
      _childConstraints(constraints, fit.childMaxWidth),
    );
    return constraints.constrain(
      Size(childSize.width * fit.scale, childSize.height),
    );
  }

  @override
  double? computeDistanceToActualBaseline(TextBaseline baseline) {
    final child = this.child;
    if (child == null) return null;
    final distance = child.getDistanceToActualBaseline(baseline);
    return distance == null ? null : _offset.dy + distance * _scale;
  }

  @override
  double? computeDryBaseline(
    covariant BoxConstraints constraints,
    TextBaseline baseline,
  ) {
    final child = this.child;
    if (child == null) return null;
    final natural = child.getMaxIntrinsicWidth(double.infinity);
    final fit = _fit(constraints, natural);
    final childConstraints = _childConstraints(constraints, fit.childMaxWidth);
    final distance = child.getDryBaseline(childConstraints, baseline);
    if (distance == null) return null;
    final childSize = child.getDryLayout(childConstraints);
    final height = constraints
        .constrain(Size(childSize.width * fit.scale, childSize.height))
        .height;
    return (height - childSize.height * fit.scale) / 2 + distance * fit.scale;
  }

  @override
  double computeMinIntrinsicWidth(double height) =>
      (child?.getMaxIntrinsicWidth(double.infinity) ?? 0) * _minScale;

  @override
  double computeMaxIntrinsicWidth(double height) =>
      child?.getMaxIntrinsicWidth(double.infinity) ?? 0;

  @override
  double computeMinIntrinsicHeight(double width) =>
      child?.getMinIntrinsicHeight(double.infinity) ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) =>
      child?.getMaxIntrinsicHeight(double.infinity) ?? 0;

  Matrix4 get _transform =>
      Matrix4.translationValues(_offset.dx, _offset.dy, 0)
        ..scaleByDouble(_scale, _scale, 1, 1);

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null) return;
    if (_scale == 1) {
      layer = null;
      context.paintChild(child, offset + _offset);
      return;
    }
    layer = context.pushTransform(
      needsCompositing,
      offset,
      _transform,
      (context, offset) => context.paintChild(child, offset),
      oldLayer: layer is TransformLayer ? layer! as TransformLayer : null,
    );
  }

  @override
  void applyPaintTransform(RenderBox child, Matrix4 transform) {
    transform.multiply(_transform);
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    final child = this.child;
    if (child == null) return false;
    return result.addWithPaintTransform(
      transform: _transform,
      position: position,
      hitTest: (result, position) => child.hitTest(result, position: position),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('scale', _scale))
      ..add(
        FlagProperty('ellipsized', value: _ellipsized, ifTrue: 'ellipsized'),
      );
  }
}

/// 汉字、假名、全角符号之间本来就可以换行；泰文等不用空格分词的文字由系统按词典换行。都不算「单词」。
final _wordPattern = RegExp(
  r'[^\s\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Thai}\p{Script=Lao}\p{Script=Khmer}\p{Script=Myanmar}　-〿＀-￯]+',
  unicode: true,
);

/// [text] 中最长的、不能在中间换行的一段（拉丁单词、数字、地址）按 [style] 排出的宽度。
///
/// 自适应布局用它判断：给标题留的宽度是否至少放得下其中最长的词，放不下时改排版，
/// 而不是让词被拆到两行。
double longestWordWidth(BuildContext context, String text, TextStyle style) {
  // 在无限宽度下每个词独占一行，段落宽度就是最长行的宽度，只需排版一次。
  final words = _wordPattern.allMatches(text).map((m) => m[0]!).join('\n');
  if (words.isEmpty) return 0;
  final painter = TextPainter(
    text: TextSpan(text: words, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
  );
  try {
    painter.layout();
    return painter.width;
  } finally {
    painter.dispose();
  }
}

/// 用户数据文字（文件名、设备名、地址）：只在词间换行，最多 [maxLines] 行；
/// 其中有一个词比整行还宽时改为单行并在末尾省略，不从词中间断开。
///
/// 空格之间的部分算一个词：「screen-recording-2026.mp4」「IMG_2026.jpg」都是一个词。
class WordSafeText extends StatelessWidget {
  const WordSafeText(
    this.data, {
    super.key,
    this.style,
    this.maxLines = 2,
    this.textAlign,
  });

  final String data;
  final TextStyle? style;
  final int maxLines;
  final TextAlign? textAlign;

  @override
  Widget build(BuildContext context) {
    final effective = DefaultTextStyle.of(context).style.merge(style);
    final longest = longestWordWidth(context, data, effective);
    return LayoutBuilder(
      builder: (context, constraints) {
        final wraps = longest <= constraints.maxWidth + .5;
        return Text(
          data,
          style: style,
          textAlign: textAlign,
          maxLines: wraps ? maxLines : 1,
          softWrap: wraps,
          overflow: TextOverflow.ellipsis,
        );
      },
    );
  }
}

/// 可换行的文字里最长的词比可用宽度还宽时（大字、窄屏、长复合词），整体缩小到这个词能放下，
/// 最多缩到 [singleLineMinScale]（系统放大文字时最多缩回到标准字号的这个比例）；
/// 仍放不下才让系统在词中间换行。
class WordFitText extends StatelessWidget {
  const WordFitText(this.text, {super.key});

  final Text text;

  @override
  Widget build(BuildContext context) {
    final data = text.data;
    if (data == null) return text;
    return LayoutBuilder(
      builder: (context, constraints) {
        final style = DefaultTextStyle.of(context).style.merge(text.style);
        final word = longestWordWidth(context, data, style);
        if (word <= constraints.maxWidth) return text;
        final scaler = MediaQuery.textScalerOf(context);
        final enlarged = scaler.scale(100) / 100;
        final floor = enlarged > 1
            ? singleLineMinScale / enlarged
            : singleLineMinScale;
        // 给缩放后的字形取整留出一个逻辑像素。
        final factor = math.max(floor, (constraints.maxWidth - 1) / word);
        return MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(enlarged * factor)),
          child: text,
        );
      },
    );
  }
}

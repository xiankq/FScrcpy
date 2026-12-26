import 'package:material_ui/material_ui.dart';

/// 单行文件名：放不下时从中间省略，保留开头和扩展名，仍能认出是什么文件。
class MiddleEllipsisText extends StatelessWidget {
  const MiddleEllipsisText(this.data, {super.key, this.style});

  final String data;
  final TextStyle? style;

  /// 末尾至少保留的字数：扩展名加上几个区分版本的字。
  static const _tail = 8;

  @override
  Widget build(BuildContext context) {
    final resolved = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, constraints) => Text(
        _fit(context, resolved, constraints.maxWidth),
        style: style,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        semanticsLabel: data,
      ),
    );
  }

  String _fit(BuildContext context, TextStyle style, double width) {
    final painter = TextPainter(
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: 1,
    );
    try {
      bool fits(String text) {
        painter
          ..text = TextSpan(text: text, style: style)
          ..layout();
        return painter.width <= width;
      }

      if (fits(data)) return data;
      final glyphs = data.characters;
      final count = glyphs.length;
      if (count <= _tail + 1) return data;
      final end = glyphs.takeLast(_tail).toString();
      var low = 1, high = count - _tail;
      while (low < high) {
        final middle = (low + high + 1) >> 1;
        if (fits('${glyphs.take(middle)}…$end')) {
          low = middle;
        } else {
          high = middle - 1;
        }
      }
      return '${glyphs.take(low)}…$end';
    } finally {
      painter.dispose();
    }
  }
}

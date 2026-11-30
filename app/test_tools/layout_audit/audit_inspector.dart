import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/widgets/adaptive_button_row.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:material_ui/material_ui.dart';

/// What went wrong with a piece of text.
enum IssueKind {
  /// A Flutter layout error, e.g. "A RenderFlex overflowed by 12 pixels".
  overflow('overflow'),

  /// A line break inside a word ("Conn-ect" without a hyphen).
  wordBreak('word broken across lines'),

  /// Ellipsis, clip or fade: the reader does not see the whole text.
  truncated('truncated'),

  /// A control that should keep its label on one line wrapped it.
  wrapped('wrapped in single-line control'),

  /// An adaptive fallback moved a trailing control below its label.
  stacked('control moved below its label'),

  /// A row of buttons was wrapped onto several lines.
  buttonsWrapped('buttons wrapped onto several lines'),

  /// A [SingleLineText] label shrank noticeably (scale below
  /// [squeezedScale]) or was ellipsized: the translation is too long for its
  /// slot and should be shortened.
  squeezed('single-line label squeezed');

  const IssueKind(this.label);
  final String label;
}

final class Finding {
  Finding({
    required this.kind,
    required this.text,
    required this.role,
    required this.chain,
    this.available,
    this.needed,
    this.lines,
    this.maxLines,
    this.detail,
    this.source,
    this.scale,
    this.ellipsized = false,
  });

  final IssueKind kind;
  final String text;

  /// The single-line role the text plays (button, segment, row title...), or
  /// "text" for plain paragraphs.
  final String role;

  /// Nearest app widgets, innermost first.
  final List<String> chain;
  final double? available, needed;
  final int? lines, maxLines;
  final String? detail;

  /// `lib/...dart:line` of the widget that reported a layout error.
  final String? source;

  /// Drawing scale of a [SingleLineText] label (1 = full size).
  final double? scale;

  /// The [SingleLineText] label hit its minimum scale and lost its end.
  final bool ellipsized;

  /// Filled in by the report from the ARB reverse map.
  List<String> keys = const [];

  String get identity => '${kind.name}|$role|$text';

  Map<String, Object?> toJson() => {
    'kind': kind.name,
    'text': text,
    'role': role,
    'keys': keys,
    'chain': chain,
    'available': available?.roundTo1(),
    'needed': needed?.roundTo1(),
    'lines': lines,
    'maxLines': maxLines,
    'detail': detail,
    'source': source,
    'ellipsized': ellipsized,
    'scale': scale == null ? null : (scale! * 100).roundToDouble() / 100,
  };
}

extension on double {
  double roundTo1() => (this * 10).roundToDouble() / 10;
}

/// [SingleLineText] labels drawn below this scale are reported as squeezed.
const squeezedScale = singleLineComfortScale;

/// Roles whose labels must stay on one line.
const _singleLineRoles = {
  'button',
  'segment',
  'chip',
  'navigation',
  'tab',
  'section title',
  'page title',
  'app bar title',
  'sheet title',
  'row title',
  'row value',
  'row trailing',
};

/// Walks the settled render tree and reports text-layout problems.
final class LayoutInspector {
  LayoutInspector(this.appWidgetNames);

  /// Class names declared in `app/lib`, used to summarise ancestor chains.
  final Set<String> appWidgetNames;

  /// Every visible text seen by [inspect] (for `LAYOUT_AUDIT_DUMP`).
  final Set<String> seenTexts = {};

  List<Finding> inspect(WidgetTester tester) {
    final findings = <Finding>[];
    final view = tester.view;
    final screen = Offset.zero & (view.physicalSize / view.devicePixelRatio);
    for (final root in tester.binding.renderViews) {
      void visit(RenderObject object) {
        if (object is RenderOffstage && object.offstage) return;
        if (object is RenderOpacity && object.opacity == 0) return;
        if (object is RenderAnimatedOpacity && object.opacity.value == 0) {
          return;
        }
        if (object is RenderParagraph) {
          _paragraph(object, screen, findings);
        } else if (object is RenderWrap) {
          _wrap(object, screen, findings);
        } else if (object is RenderAdaptiveButtonRow) {
          _buttonRow(object, findings);
        }
        object.visitChildren(visit);
      }

      visit(root);
    }
    _segmentedControls(tester, findings);
    _rowActionsBelowTitle(tester, findings);
    return findings;
  }

  // ---------------------------------------------------------------- paragraphs

  void _paragraph(RenderParagraph p, Rect screen, List<Finding> out) {
    if (!p.attached || !p.hasSize || p.debugNeedsLayout) return;
    final text = p.text.toPlainText(
      includeSemanticsLabels: false,
      includePlaceholders: false,
    );
    if (text.trim().isEmpty || _iconOnly.hasMatch(text)) return;
    final rect = MatrixUtils.transformRect(
      p.getTransformTo(null),
      Offset.zero & p.size,
    );
    if (!rect.overlaps(screen) || rect.width < 1 || rect.height < 1) return;
    seenTexts.add(text);
    final element = _elementOf(p);
    final role = element == null ? 'text' : _roleOf(element);
    final chain = element == null ? const <String>[] : _chain(element);
    if (_singleLine(p) case final fit?) {
      _singleLineLabel(p, fit, text, role, chain, out);
      return;
    }
    final constraints = p.constraints;
    final widthMatters = p.softWrap || p.overflow == TextOverflow.ellipsis;
    final available = constraints.maxWidth.isFinite
        ? constraints.maxWidth
        : p.size.width;
    final needed = p.getMaxIntrinsicWidth(double.infinity);

    var placeholders = false;
    p.text.visitChildren((span) {
      if (span is PlaceholderSpan) placeholders = true;
      return !placeholders;
    });

    final hardBreaks = '\n'.allMatches(text).length + 1;
    int lines;
    final breaks = <int>[];
    if (!placeholders) {
      final painter =
          TextPainter(
            text: p.text,
            textAlign: p.textAlign,
            textDirection: p.textDirection,
            textScaler: p.textScaler,
            maxLines: p.maxLines,
            ellipsis: p.overflow == TextOverflow.ellipsis ? '…' : null,
            locale: p.locale,
            strutStyle: p.strutStyle,
            textWidthBasis: p.textWidthBasis,
            textHeightBehavior: p.textHeightBehavior,
            hyphens: p.hyphens,
          )..layout(
            minWidth: constraints.minWidth,
            maxWidth: widthMatters ? constraints.maxWidth : double.infinity,
          );
      lines = painter.computeLineMetrics().length;
      var start = 0;
      // The last visible line ends where an ellipsis cut the text: not a
      // line break, so only the ends of the lines before it count.
      for (var guard = 0; guard < lines - 1 && start < text.length; guard++) {
        final line = painter.getLineBoundary(TextPosition(offset: start));
        if (line.end <= start || line.end >= text.length) break;
        breaks.add(line.end);
        start = line.end;
      }
      painter.dispose();
    } else {
      final boxes = p.getBoxesForSelection(
        TextSelection(baseOffset: 0, extentOffset: text.length),
      );
      lines = {for (final box in boxes) box.top.round()}.length;
    }

    final truncated =
        p.didExceedMaxLines ||
        (!widthMatters && needed > available + 0.5) ||
        (p.overflow != TextOverflow.visible &&
            p.maxLines == 1 &&
            needed > available + 0.5);
    if (truncated) {
      out.add(
        Finding(
          kind: IssueKind.truncated,
          text: text,
          role: role,
          chain: chain,
          available: available,
          needed: needed,
          lines: lines,
          maxLines: p.maxLines,
          detail: 'overflow: ${p.overflow.name}',
        ),
      );
    }
    for (final at in breaks) {
      if (_wordChar(text, at - 1) && _wordChar(text, at)) {
        final word = _wordAround(text, at);
        out.add(
          Finding(
            kind: IssueKind.wordBreak,
            text: text,
            role: role,
            chain: chain,
            available: available,
            needed: needed,
            lines: lines,
            maxLines: p.maxLines,
            detail:
                'break inside "$word" (${text.substring(math.max(0, at - 12), at)}|'
                '${text.substring(at, math.min(text.length, at + 12))})',
          ),
        );
        break;
      }
    }
    if (lines > hardBreaks && _singleLineRoles.contains(role) && !truncated) {
      out.add(
        Finding(
          kind: IssueKind.wrapped,
          text: text,
          role: role,
          chain: chain,
          available: available,
          needed: needed,
          lines: lines,
          maxLines: p.maxLines,
        ),
      );
    }
  }

  /// The [SingleLineText] that lays out [p], if any (a semantics wrapper may
  /// sit in between).
  static RenderSingleLineText? _singleLine(RenderParagraph p) {
    RenderObject? current = p.parent;
    for (var depth = 0; current != null && depth < 3; depth++) {
      if (current is RenderSingleLineText) return current;
      current = current.parent;
    }
    return null;
  }

  /// Single-line labels never wrap; report them only when they had to shrink
  /// noticeably or were ellipsized.
  void _singleLineLabel(
    RenderParagraph p,
    RenderSingleLineText fit,
    String text,
    String role,
    List<String> chain,
    List<Finding> out,
  ) {
    if (!fit.hasSize) return;
    if (!fit.ellipsized && fit.scale >= squeezedScale) return;
    final available = fit.constraints.maxWidth;
    out.add(
      Finding(
        kind: IssueKind.squeezed,
        text: text,
        role: role == 'text' ? 'label' : role,
        chain: chain,
        available: available.isFinite ? available : fit.size.width,
        needed: fit.naturalWidth,
        lines: 1,
        maxLines: 1,
        scale: fit.scale,
        ellipsized: fit.ellipsized,
        detail: fit.ellipsized
            ? 'ellipsized at scale ${fit.scale.toStringAsFixed(2)}'
            : 'drawn at scale ${fit.scale.toStringAsFixed(2)}',
      ),
    );
  }

  /// Icon fonts draw private-use code points; they never wrap.
  static final _iconOnly = RegExp(
    r'^[\u{E000}-\u{F8FF}\u{F0000}-\u{10FFFF}\s]+$',
    unicode: true,
  );

  static final _letter = RegExp(r'[\p{L}\p{N}\p{M}]', unicode: true);

  /// Scripts where a break between two characters is normal.
  // 汉字、假名可以在任意字之间换行；泰文、老挝文、高棉文、缅甸文不用空格分词，
  // 换行位置由系统按词典决定，也不算拆词。
  static final _breakable = RegExp(
    r'[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Thai}\p{Script=Lao}\p{Script=Khmer}\p{Script=Myanmar}　-〿＀-￯]',
    unicode: true,
  );

  static bool _wordChar(String text, int index) {
    if (index < 0 || index >= text.length) return false;
    final char = String.fromCharCode(text.codeUnitAt(index));
    if (text.codeUnitAt(index) >= 0xD800 && text.codeUnitAt(index) <= 0xDFFF) {
      return false;
    }
    return _letter.hasMatch(char) && !_breakable.hasMatch(char);
  }

  static String _wordAround(String text, int at) {
    var start = at;
    var end = at;
    while (start > 0 && _wordChar(text, start - 1)) {
      start--;
    }
    while (end < text.length && _wordChar(text, end)) {
      end++;
    }
    return text.substring(start, end);
  }

  // --------------------------------------------------------------- roles/chain

  static Element? _elementOf(RenderObject object) {
    final creator = object.debugCreator;
    return creator is DebugCreator ? creator.element : null;
  }

  String _roleOf(Element element) {
    final seen = <Widget>{element.widget};
    String? role;
    var depth = 0;
    element.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      final name = widget.runtimeType.toString().split('<').first;
      if (widget is AppListRow) {
        if (seen.contains(widget.title)) {
          role = 'row title';
        } else if (widget.trailing != null && seen.contains(widget.trailing)) {
          role = 'row trailing';
        } else if (widget.subtitle != null && seen.contains(widget.subtitle)) {
          role = 'row subtitle';
        }
        // Text in the leading slot or elsewhere in the row: plain text.
        role ??= 'text';
        return false;
      }
      if (widget is PageFrame && element.widget is RichText) {
        final paragraph = element.widget as RichText;
        if (paragraph.text.toPlainText() == widget.title) role = 'page title';
        return role == null && depth++ < 80;
      }
      if (widget is AppBar && widget.title != null) {
        if (seen.contains(widget.title)) {
          role = 'app bar title';
          return false;
        }
      }
      role = switch (name) {
        '_TrailingValue' => 'row value',
        '_Segment' ||
        'ConnectSegmentedControl' ||
        'SegmentedButton' ||
        'CupertinoSlidingSegmentedControl' => 'segment',
        'AppButton' ||
        'GlassActionBarButton' ||
        'SolidIconButton' ||
        'GlassToolbarIconButton' ||
        'CupertinoButton' => 'button',
        'AppChip' || 'StatusTag' || 'Chip' || 'RawChip' => 'chip',
        'GlassTab' ||
        'GlassTabBar' ||
        '_NavigationDestination' ||
        '_NavigationPanel' ||
        'NavigationDestination' ||
        'NavigationRail' => 'navigation',
        'Tab' || 'TabBar' => 'tab',
        'SectionTitle' => 'section title',
        'SheetHeader' => 'sheet title',
        _ => widget is ButtonStyleButton ? 'button' : null,
      };
      seen.add(widget);
      return role == null && depth++ < 80;
    });
    return role ?? 'text';
  }

  List<String> _chain(Element element) {
    final chain = <String>[];
    element.visitAncestorElements((ancestor) {
      final name = ancestor.widget.runtimeType.toString().split('<').first;
      if (appWidgetNames.contains(name) &&
          (chain.isEmpty || chain.last != name)) {
        chain.add(name);
      }
      return chain.length < 6;
    });
    return chain;
  }

  // ------------------------------------------------------------ adaptive rules

  /// Buttons (or chips) laid out by a [Wrap] that needed more than one run.
  void _wrap(RenderWrap wrap, Rect screen, List<Finding> out) {
    if (!wrap.hasSize || wrap.direction != Axis.horizontal) return;
    final runs = <double>{};
    final labels = <String>[];
    var buttons = 0;
    RenderBox? child = wrap.firstChild;
    while (child != null) {
      final data = child.parentData! as WrapParentData;
      runs.add(data.offset.dy.roundToDouble());
      var button = false;
      void find(RenderObject object) {
        if (object is RenderParagraph) {
          final e = _elementOf(object);
          if (e != null && _roleOf(e) == 'button') {
            button = true;
            labels.add(object.text.toPlainText());
          }
        }
        object.visitChildren(find);
      }

      find(child);
      if (button) buttons++;
      child = data.nextSibling;
    }
    if (runs.length > 1 && buttons >= 2) {
      final e = _elementOf(wrap);
      out.add(
        Finding(
          kind: IssueKind.buttonsWrapped,
          text: labels.join(' | '),
          role: 'button group',
          chain: e == null ? const [] : _chain(e),
          available: wrap.size.width,
          lines: runs.length,
        ),
      );
    }
  }

  /// An [AdaptiveButtonRow] whose labels did not fit side by side.
  void _buttonRow(RenderAdaptiveButtonRow row, List<Finding> out) {
    if (!row.hasSize || !row.stacked) return;
    final labels = <String>[];
    void find(RenderObject object) {
      if (object is RenderParagraph) labels.add(object.text.toPlainText());
      object.visitChildren(find);
    }

    row.visitChildren(find);
    if (labels.length < 2) return;
    final e = _elementOf(row);
    out.add(
      Finding(
        kind: IssueKind.stacked,
        text: labels.join(' | '),
        role: 'button row',
        chain: e == null ? const [] : _chain(e),
        available: row.size.width,
        detail: 'buttons stacked: a label does not fit in an equal share',
      ),
    );
  }

  /// A segmented control that is not the trailing part of a row while the row
  /// right above it carries its label: the adaptive "stacked" fallback.
  void _segmentedControls(WidgetTester tester, List<Finding> out) {
    final controls = find.byWidgetPredicate(
      (widget) =>
          widget.runtimeType.toString().startsWith('ConnectSegmentedControl'),
    );
    for (final element in controls.evaluate()) {
      final render = element.renderObject;
      if (render is! RenderBox || !render.hasSize || !_onStage(render)) {
        continue;
      }
      var inRow = false;
      AppListRow? label;
      Element? column;
      Element? child = element;
      element.visitAncestorElements((ancestor) {
        if (ancestor.widget is AppListRow) {
          inRow = true;
          return false;
        }
        if (ancestor.widget is Column) {
          final previous = _previousSibling(ancestor, child!);
          final row = previous == null ? null : _firstRow(previous);
          if (row != null && row.trailing == null && row.value == null) {
            label = row;
            column = ancestor;
            return false;
          }
        }
        child = ancestor;
        return true;
      });
      if (inRow || label == null) continue;
      final title = label!.title;
      final labelText = title is Text ? title.data ?? '' : '$title';
      final segments = <String>[];
      var widest = 0.0;
      void visit(RenderObject object) {
        if (object is RenderParagraph) {
          segments.add(object.text.toPlainText());
          widest = math.max(
            widest,
            object.getMaxIntrinsicWidth(double.infinity),
          );
        }
        object.visitChildren(visit);
      }

      render.visitChildren(visit);
      final rowWidth = (column!.renderObject! as RenderBox).size.width;
      out.add(
        Finding(
          kind: IssueKind.stacked,
          text: labelText,
          role: 'segmented row',
          chain: _chain(element),
          available: rowWidth,
          needed: widest * segments.length,
          detail:
              'segments [${segments.join(' / ')}] shown below the row title; '
              'widest segment label ${widest.toStringAsFixed(1)}px '
              '(x${segments.length} = ${(widest * segments.length).toStringAsFixed(1)}px before padding)',
        ),
      );
    }
  }

  /// A row action rendered under the subtitle instead of in the trailing slot.
  void _rowActionsBelowTitle(WidgetTester tester, List<Finding> out) {
    final rows = find.byType(AppListRow);
    for (final element in rows.evaluate()) {
      final row = element.widget as AppListRow;
      if (row.trailing != null || row.subtitle == null) continue;
      final render = element.renderObject;
      if (render is! RenderBox || !render.hasSize || !_onStage(render)) {
        continue;
      }
      final buttons = find.descendant(
        of: find.byElementPredicate((e) => identical(e, element)),
        matching: find.byWidgetPredicate(
          (w) =>
              w is ButtonStyleButton || w.runtimeType.toString() == 'AppButton',
        ),
      );
      final found = buttons.evaluate().toList();
      if (found.isEmpty) continue;
      final title = row.title;
      final labels = <String>[];
      for (final button in found) {
        final widget = button.widget;
        if (widget.runtimeType.toString() == 'AppButton') {
          labels.add((widget as dynamic).label as String);
        }
      }
      final rowTitle = title is Text ? title.data ?? '' : '$title';
      out.add(
        Finding(
          kind: IssueKind.stacked,
          // The action label is the translated text that did not fit.
          text: labels.isEmpty ? rowTitle : labels.join(' / '),
          role: 'row action',
          chain: _chain(element),
          available: render.size.width,
          detail: 'action moved under the subtitle of row "$rowTitle"',
        ),
      );
    }
  }

  static bool _onStage(RenderObject object) {
    RenderObject? current = object;
    while (current != null) {
      if (current is RenderOffstage && current.offstage) return false;
      if (current is RenderOpacity && current.opacity == 0) return false;
      current = current.parent;
    }
    return true;
  }

  static Element? _previousSibling(Element parent, Element child) {
    Element? previous;
    Element? found;
    parent.visitChildElements((candidate) {
      if (found != null) return;
      if (identical(candidate, child)) {
        found = previous;
        return;
      }
      previous = candidate;
    });
    return found;
  }

  static AppListRow? _firstRow(Element root) {
    if (root.widget is AppListRow) return root.widget as AppListRow;
    AppListRow? result;
    var budget = 60;
    void visit(Element element) {
      if (result != null || budget-- <= 0) return;
      if (element.widget is AppListRow) {
        result = element.widget as AppListRow;
        return;
      }
      element.visitChildElements(visit);
    }

    root.visitChildElements(visit);
    return result;
  }
}

/// Collects Flutter errors (overflow and others) while a scenario runs.
final class ErrorCollector {
  final List<Finding> findings = [];

  /// Errors that are not layout overflows: the scenario itself is broken.
  final List<String> errors = [];

  /// Known framework assertions unrelated to text layout, kept for the report.
  final List<String> warnings = [];

  /// AnimatedSize with Duration.zero (reduce motion) re-dirties itself
  /// during layout. Layout still completes; listed once as a warning.
  static const _warningPatterns = ['was mutated in its own performLayout'];
  FlutterExceptionHandler? _previous;

  void start() {
    _previous = FlutterError.onError;
    FlutterError.onError = (details) {
      final message = details.exceptionAsString().split('\n').first;
      final full = details.toString();
      if (_warningPatterns.any(full.contains)) {
        final frame = RegExp(r'package:fscrcpy/(\S+?\.dart:\d+)')
            .firstMatch(details.stack.toString());
        warnings.add(
          '$message${frame == null ? '' : ' (from ${frame.group(1)})'}',
        );
        return;
      }
      if (!message.contains('overflowed')) {
        errors.add(
          '${details.exceptionAsString()}\n'
          '${details.stack.toString().split('\n').take(8).join('\n')}',
        );
        return;
      }
      final source = RegExp(r'file:///\S*/app/(lib/\S+?\.dart):(\d+)')
          .firstMatch(full);
      final widget = RegExp(
        r'The relevant error-causing widget was:\s*\n\s*(\S+)',
      ).firstMatch(full);
      findings.add(
        Finding(
          kind: IssueKind.overflow,
          text: message,
          role: details.library ?? 'flutter',
          chain: [if (widget != null) widget.group(1)!],
          source: source == null
              ? null
              : '${source.group(1)}:${source.group(2)}',
          detail: _paragraphsNear(details),
        ),
      );
    };
  }

  void stop() {
    FlutterError.onError = _previous;
  }

  /// Texts inside the overflowing render object, to say what did not fit.
  static String? _paragraphsNear(FlutterErrorDetails details) {
    RenderObject? target;
    details.informationCollector?.call().forEach((node) {
      final value = switch (node) {
        DiagnosticableNode<Object?>(:final value) => value,
        DiagnosticsProperty<Object?>(:final value) => value,
        _ => null,
      };
      if (value is RenderObject) target ??= value;
    });
    if (target == null) return null;
    final texts = <String>[];
    void visit(RenderObject object) {
      if (object is RenderParagraph) {
        texts.add(object.text.toPlainText(includeSemanticsLabels: false));
      }
      if (texts.length < 6) object.visitChildren(visit);
    }

    visit(target!);
    return texts.isEmpty ? null : 'texts inside: ${texts.join(' | ')}';
  }
}

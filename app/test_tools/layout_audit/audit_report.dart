import 'dart:convert';
import 'dart:io';

import 'audit_inspector.dart';

/// Maps rendered text back to ARB keys of one locale.
final class ArbIndex {
  ArbIndex._(this._exact, this._patterns, this._literals);

  final Map<String, List<String>> _exact;
  final List<(RegExp, String, int)> _patterns;
  final List<(String, String)> _literals;

  static ArbIndex load(String path) {
    final file = File(path);
    if (!file.existsSync()) return ArbIndex._({}, [], []);
    final json = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    final exact = <String, List<String>>{};
    final patterns = <(RegExp, String, int)>[];
    final literals = <(String, String)>[];
    for (final MapEntry(:key, :value) in json.entries) {
      if (key.startsWith('@') || value is! String) continue;
      if (!value.contains('{')) {
        (exact[value.trim()] ??= []).add(key);
        if (value.trim().length >= 8) literals.add((value.trim(), key));
        continue;
      }
      final regex = _icuToRegex(value);
      if (regex == null) continue;
      final literal = value.replaceAll(RegExp(r'\{[^{}]*\}'), '').length;
      patterns.add((RegExp('^$regex\$', dotAll: true), key, literal));
    }
    patterns.sort((a, b) => b.$3.compareTo(a.$3));
    literals.sort((a, b) => b.$1.length.compareTo(a.$1.length));
    return ArbIndex._(exact, patterns, literals);
  }

  /// Exact keys first, then placeholder matches, then the keys of the parts
  /// of a composed label ("Connected · USB"), then "contains" hints (`~key`).
  List<String> keysFor(String text) {
    final trimmed = text.trim();
    if (_exact[trimmed] case final keys?) return keys;
    final pattern = _bestPattern(trimmed);
    if (pattern != null) return [pattern];
    final parts = trimmed.split(RegExp(r' · | • |\n| \| '));
    if (parts.length > 1) {
      final keys = [
        for (final part in parts)
          _exact[part.trim()]?.first ?? _bestPattern(part.trim()),
      ];
      if (keys.any((k) => k != null)) {
        return [keys.map((k) => k ?? '?').join(' + ')];
      }
    }
    return [
      for (final (literal, key) in _literals)
        if (trimmed.contains(literal)) '~$key',
    ].take(3).toList();
  }

  /// The placeholder message that explains most of [text] with literal
  /// characters (at least 4), so "{a} {b}" does not match everything.
  String? _bestPattern(String text) {
    String? best;
    var bestLiteral = 3;
    for (final (regex, key, _) in _patterns) {
      final match = regex.firstMatch(text);
      if (match == null) continue;
      var captured = 0;
      for (var g = 1; g <= match.groupCount; g++) {
        captured += match.group(g)?.length ?? 0;
      }
      final literal = text.length - captured;
      if (literal > bestLiteral) {
        bestLiteral = literal;
        best = key;
      }
    }
    return best;
  }

  /// ICU message -> regex body. Plurals/selects become alternations of their
  /// branches; placeholders become lazy wildcards.
  static String? _icuToRegex(String message) {
    final out = StringBuffer();
    var i = 0;
    while (i < message.length) {
      final char = message[i];
      if (char == "'" && i + 1 < message.length && message[i + 1] == "'") {
        out.write("'");
        i += 2;
        continue;
      }
      if (char != '{') {
        out.write(RegExp.escape(char));
        i++;
        continue;
      }
      final end = _matching(message, i);
      if (end < 0) return null;
      final body = message.substring(i + 1, end);
      final parts = body.split(',');
      if (parts.length >= 3 &&
          ['plural', 'select', 'selectordinal'].contains(parts[1].trim())) {
        final branches = <String>[];
        final rest = body.substring(parts[0].length + parts[1].length + 2);
        var j = 0;
        while (j < rest.length) {
          final open = rest.indexOf('{', j);
          if (open < 0) break;
          final close = _matching(rest, open);
          if (close < 0) return null;
          final branch = _icuToRegex(
            rest.substring(open + 1, close).replaceAll('#', '{#}'),
          );
          if (branch == null) return null;
          branches.add(branch);
          j = close + 1;
        }
        out.write('(?:${branches.join('|')})');
      } else {
        out.write('(.+?)');
      }
      i = end + 1;
    }
    return out.toString();
  }

  static int _matching(String text, int open) {
    var depth = 0;
    for (var i = open; i < text.length; i++) {
      if (text[i] == '{') depth++;
      if (text[i] == '}' && --depth == 0) return i;
    }
    return -1;
  }
}

/// One scenario run: page x size x locale.
final class AuditRun {
  AuditRun({
    required this.locale,
    required this.page,
    required this.size,
    required this.findings,
    this.error,
    this.warnings = const [],
  });

  final String locale, page, size;
  final List<Finding> findings;
  final String? error;
  final List<String> warnings;
}

final class AuditReport {
  AuditReport({required this.fontNote});

  final String fontNote;
  final List<AuditRun> runs = [];

  void add(AuditRun run, ArbIndex index) {
    for (final finding in run.findings) {
      finding.keys = index.keysFor(finding.text);
    }
    runs.add(run);
  }

  /// Text with no ARB key is user data (device or file names): only the
  /// layout can fix it, never the translation.
  static bool _isData(Finding f) => f.keys.every((k) => k.startsWith('~'));

  static const _controls = {
    'button',
    'segment',
    'chip',
    'navigation',
    'tab',
    'section title',
    'page title',
    'app bar title',
    'sheet title',
  };

  /// 0 = fix first. Layout errors, then broken words, then controls whose
  /// label left its line, then list rows, then plain truncation; user data
  /// after all translated text.
  static int priority(Finding f) {
    final base = switch (f.kind) {
      IssueKind.overflow => 0,
      IssueKind.wordBreak => 1,
      IssueKind.stacked => 2,
      IssueKind.wrapped ||
      IssueKind.truncated when _controls.contains(f.role) => 2,
      IssueKind.wrapped || IssueKind.truncated
          when f.role.startsWith('row') && f.role != 'row subtitle' =>
        3,
      IssueKind.truncated => 4,
      IssueKind.wrapped => 4,
      IssueKind.buttonsWrapped => 5,
      // Ellipsized labels hide part of the text; scaled ones still read.
      IssueKind.squeezed => f.ellipsized ? 2 : 3,
    };
    return f.kind != IssueKind.overflow && _isData(f) ? base + 10 : base;
  }

  void write(String directory) {
    Directory(directory).createSync(recursive: true);
    final json = {
      'font': fontNote,
      'runs': [
        for (final run in runs)
          {
            'locale': run.locale,
            'page': run.page,
            'size': run.size,
            'error': run.error,
            'warnings': run.warnings,
            'findings': [for (final f in run.findings) f.toJson()],
          },
      ],
    };
    File('$directory/report.json')
        .writeAsStringSync(const JsonEncoder.withIndent('  ').convert(json));
    final markdown = _markdown();
    File('$directory/report.md').writeAsStringSync(markdown);
    // ignore: avoid_print
    print(_summary());
    // ignore: avoid_print
    print('Layout audit report: $directory/report.md (and report.json)');
  }

  String _fmt(double? value) => value == null ? '-' : value.toStringAsFixed(0);

  /// Same issue across sizes and pages collapses into one summary line.
  Map<String, List<(AuditRun, Finding)>> _grouped(String locale) {
    final groups = <String, List<(AuditRun, Finding)>>{};
    for (final run in runs.where((r) => r.locale == locale)) {
      for (final finding in run.findings) {
        (groups[finding.identity] ??= []).add((run, finding));
      }
    }
    final sorted = groups.entries.toList()
      ..sort((a, b) {
        final rank = priority(a.value.first.$2)
            .compareTo(priority(b.value.first.$2));
        if (rank != 0) return rank;
        return b.value.length.compareTo(a.value.length);
      });
    return Map.fromEntries(sorted);
  }

  List<String> get _locales => {for (final r in runs) r.locale}.toList();

  String _summary() {
    final out = StringBuffer('\n=== Layout audit ($fontNote) ===\n');
    for (final locale in _locales) {
      final groups = _grouped(locale);
      final errors = runs.where((r) => r.locale == locale && r.error != null);
      out.writeln(
        '\n[$locale] ${groups.length} distinct issues'
        '${errors.isEmpty ? '' : ', ${errors.length} scenario errors'}',
      );
      for (final entry in groups.entries.take(25)) {
        final (run, f) = entry.value.first;
        final pages = {for (final (r, _) in entry.value) r.page};
        final sizes = {for (final (r, _) in entry.value) r.size};
        out.writeln(
          '  - P${priority(f)} ${f.kind.label} [${f.role}] "${_short(f.text)}"'
          ' key=${_keys(f, ',')}'
          ' avail=${_fmt(f.available)} need=${_fmt(f.needed)}'
          '${f.scale == null ? '' : ' scale=${f.scale!.toStringAsFixed(2)}'}'
          ' | ${_list(pages)} | ${sizes.length} sizes (${sizes.first})',
        );
        if (run.error != null) out.writeln('    error: ${run.error}');
      }
      final byPage = <String, List<AuditRun>>{};
      for (final run in errors) {
        (byPage[run.page] ??= []).add(run);
      }
      for (final MapEntry(key: page, value: failed) in byPage.entries) {
        out.writeln(
          '  ! scenario error in "$page" (${failed.length} sizes): '
          '${_short(failed.first.error!, 300)}',
        );
      }
    }
    return out.toString();
  }

  String _markdown() {
    final out = StringBuffer()
      ..writeln('# Layout audit')
      ..writeln()
      ..writeln('Font: $fontNote')
      ..writeln()
      ..writeln(
        'Kinds: **overflow** (Flutter layout error), **word broken across '
        'lines**, **truncated** (ellipsis/clip/maxLines), **wrapped in '
        'single-line control**, **control moved below its label** (adaptive '
        'fallback), **buttons wrapped**, **single-line label squeezed** '
        '(a label that never wraps had to shrink below 92 % or was '
        'ellipsized; `scale` says how much — shorten the translation). '
        '`key` is the ARB key (`~key` = the '
        'text only contains that string, `(data)` = no key: user data, fix '
        'the layout). `avail` = width the text was given, `need` = width to '
        'fit on one line.',
      );
    for (final locale in _locales) {
      out
        ..writeln()
        ..writeln('## $locale')
        ..writeln()
        ..writeln('### Summary (deduplicated)')
        ..writeln()
        ..writeln(
          '| P | kind | role | text | key | avail→need | scale | pages | sizes |',
        )
        ..writeln('| --- | --- | --- | --- | --- | --- | --- | --- | --- |');
      for (final entry in _grouped(locale).entries) {
        final f = entry.value.first.$2;
        final pages = {for (final (r, _) in entry.value) r.page};
        final sizes = {for (final (r, _) in entry.value) r.size};
        out.writeln(
          '| ${priority(f)} | ${f.kind.label} | ${f.role} | ${_cell(f.text)} | '
          '${_keys(f, ', ')} | '
          '${_fmt(f.available)}→${_fmt(f.needed)} | '
          '${f.scale == null ? '-' : f.scale!.toStringAsFixed(2)} | '
          '${_list(pages)} | '
          '${sizes.join(', ')} |',
        );
      }
      out
        ..writeln()
        ..writeln('### Details');
      final pages = {
        for (final r in runs.where((r) => r.locale == locale)) r.page,
      };
      for (final page in pages) {
        out
          ..writeln()
          ..writeln('#### $page');
        for (final run in runs.where(
          (r) => r.locale == locale && r.page == page,
        )) {
          if (run.findings.isEmpty && run.error == null) continue;
          out
            ..writeln()
            ..writeln('- **${run.size}**');
          if (run.error case final error?) {
            out.writeln('  - scenario error: ${_cell(error)}');
          }
          for (final f in run.findings) {
            out.writeln(
              '  - ${f.kind.label} [${f.role}] "${_cell(f.text)}"'
              ' — key ${_keys(f, ', ')};'
              ' avail ${_fmt(f.available)}, need ${_fmt(f.needed)}'
              '${f.lines == null ? '' : ', lines ${f.lines}'}'
              '${f.maxLines == null ? '' : '/${f.maxLines}'}'
              '${f.detail == null ? '' : '; ${_cell(f.detail!)}'}'
              '${f.source == null ? '' : '; at ${f.source}'}'
              '; in ${f.chain.join(' < ')}',
            );
          }
        }
      }
    }
    final warnings = <String, Set<String>>{};
    for (final run in runs) {
      for (final warning in run.warnings) {
        (warnings[warning] ??= {}).add(run.page);
      }
    }
    if (warnings.isNotEmpty) {
      out
        ..writeln()
        ..writeln('## Flutter warnings (not text layout)')
        ..writeln();
      for (final MapEntry(key: warning, value: pages) in warnings.entries) {
        out.writeln('- ${_cell(warning)} — on ${pages.join(', ')}');
      }
    }
    return out.toString();
  }

  static String _list(Set<String> pages) => pages.length <= 3
      ? pages.join(', ')
      : '${pages.take(3).join(', ')} (+${pages.length - 3})';

  static String _keys(Finding f, String separator) => _isData(f)
      ? '(data)${f.keys.isEmpty ? '' : ' ${f.keys.join(separator)}'}'
      : f.keys.join(separator);

  static String _short(String text, [int max = 60]) {
    final flat = text.replaceAll('\n', '⏎');
    return flat.length <= max ? flat : '${flat.substring(0, max)}…';
  }

  static String _cell(String text) => _short(text, 120).replaceAll('|', r'\|');
}

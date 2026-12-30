import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

const languages = [
  'zh',
  'en',
  'zh_Hant',
  'ja',
  'ko',
  'es',
  'fr',
  'de',
  'pt',
  'ru',
  'vi',
  'th',
];
final parts = File.fromUri(Platform.script).parent;
const suffix = '_zh.json';
final areas =
    parts
        .listSync()
        .whereType<File>()
        .map((f) => p.basename(f.path))
        .where((n) => n.endsWith(suffix))
        .map((n) => n.substring(0, n.length - suffix.length))
        .toList()
      ..sort();

Map<String, dynamic> readArea(String area, String lang) {
  final file = File(p.join(parts.path, '${area}_$lang.json'));
  return jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
}

Set<String> keys(Map<String, dynamic> data) =>
    data.keys.where((key) => !key.startsWith('@')).toSet();

Map<String, dynamic> merge(String lang, {bool check = false}) {
  final result = <String, dynamic>{};
  final owners = <String, String>{};
  for (final area in areas) {
    final entries = readArea(area, lang);
    if (check) {
      final expected = keys(readArea(area, 'en'));
      final actual = keys(entries);
      final missing = expected.difference(actual);
      final extra = actual.difference(expected);
      if (missing.isNotEmpty || extra.isNotEmpty) {
        throw FormatException('$area missing $missing, extra $extra');
      }
    }
    for (final entry in entries.entries) {
      if (result.containsKey(entry.key)) {
        throw FormatException(
          'Duplicate ${entry.key} in $area and ${owners[entry.key]}',
        );
      }
      owners[entry.key] = area;
      final value = entry.value;
      // 韩文按空格分词。只在生成文件中给相邻音节插入 WORD JOINER。
      result[entry.key] = lang == 'ko' && value is String
          ? value.replaceAll(
              RegExp(r'(?<=[\uac00-\ud7a3])(?=[\uac00-\ud7a3])'),
              '\u2060',
            )
          : value;
    }
  }
  return result;
}

void writeArb(Directory dir, String lang, Map<String, dynamic> messages) {
  final path = p.join(dir.path, 'app_$lang.arb');
  final json = const JsonEncoder.withIndent('  ')
      .convert({'@@locale': lang, ...messages});
  final temp = File('$path.$pid.tmp');
  try {
    temp.writeAsStringSync('$json\n');
    temp.renameSync(path);
  } finally {
    if (temp.existsSync()) temp.deleteSync();
  }
}

void generate(Directory directory) {
  final result = Process.runSync(
    'flutter',
    ['gen-l10n'],
    workingDirectory: directory.path,
    runInShell: Platform.isWindows,
  );
  if (result.exitCode != 0) {
    throw ProcessException(
      'flutter',
      ['gen-l10n'],
      '${result.stdout}${result.stderr}',
      result.exitCode,
    );
  }
}

void main(List<String> args) {
  if (args case ['--check-lang', final lang] when languages.contains(lang)) {
    final messages = merge(lang, check: true);
    final work = Directory.systemTemp.createTempSync('l10n-$lang-');
    try {
      final dir = Directory(p.join(work.path, 'arb'))..createSync();
      writeArb(dir, 'zh', merge('zh'));
      if (lang != 'zh') writeArb(dir, lang, messages);
      File(p.join(work.path, 'pubspec.yaml'))
          .writeAsStringSync('''name: l10n_check
environment:
  sdk: ^3.0.0
dependencies:
  flutter:
    sdk: flutter
  flutter_localizations:
    sdk: flutter
  intl: any
flutter:
  generate: true
''');
      File(p.join(work.path, 'l10n.yaml')).writeAsStringSync(
        'arb-dir: arb\ntemplate-arb-file: app_zh.arb\noutput-dir: out\nnullable-getter: false\n',
      );
      generate(work);
      stdout.writeln('$lang: ${keys(messages).length} messages OK');
    } finally {
      work.deleteSync(recursive: true);
    }
    return;
  }
  if (args.isNotEmpty && (args.length != 1 || args.single != '--strict')) {
    throw ArgumentError(
      'Usage: merge.dart [--strict | --check-lang <language>]',
    );
  }
  final all = {'zh': merge('zh')};
  final template = keys(all['zh']!);
  for (final lang in languages.skip(1)) {
    final missing = areas
        .where(
          (area) =>
              !File(p.join(parts.path, '${area}_$lang.json')).existsSync(),
        )
        .toList();
    final messages = missing.isEmpty ? merge(lang) : <String, dynamic>{};
    final actual = keys(messages);
    if (missing.isNotEmpty ||
        actual.length != template.length ||
        !actual.containsAll(template)) {
      final reason = missing.isNotEmpty
          ? 'missing areas $missing'
          : 'missing ${template.difference(actual).take(20)}, extra ${actual.difference(template).take(20)}';
      if (lang == 'en' || args.contains('--strict')) {
        throw FormatException('$lang: $reason');
      }
      stderr.writeln('Skipping $lang: $reason');
      continue;
    }
    all[lang] = messages;
  }
  final dir = Directory(p.join(parts.parent.path, 'lib/l10n'));
  for (final lang in all.keys) {
    writeArb(dir, lang, all[lang]!);
  }
  generate(parts.parent);
  stdout.writeln('${template.length} keys merged for ${all.keys.join(", ")}');
}

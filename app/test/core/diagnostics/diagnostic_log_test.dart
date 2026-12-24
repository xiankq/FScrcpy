import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log.dart';

void main() {
  test('日志读取保留可用记录并标记不完整历史，读取时不删除超限文件', () async {
    final directory = await Directory.systemTemp.createTemp('diagnostics-');
    addTearDown(() => directory.delete(recursive: true));
    final oversized = File('${directory.path}/events.1.jsonl');
    await oversized.writeAsString('a' * 2049);
    final record = jsonEncode({
      'time': '2026-11-22T00:00:00Z',
      'level': 'info',
      'area': 'app',
      'event': 'app.started',
      'fields': <String, Object?>{},
    });
    await File('${directory.path}/events.0.jsonl')
        .writeAsString('$record\n{"unfinished":');
    final log = await DiagnosticLog.open(directory, maxFileBytes: 2048);
    addTearDown(log.close);

    expect(log.recent.single.event, 'app.started');
    expect(log.historyIncomplete, isTrue);
    expect(await oversized.length(), 2049);
    expect(utf8.decode(await log.export()), contains('app.started'));

    await log.clear();
    expect(log.historyIncomplete, isFalse);
  });

  test('轮转日志按时间顺序恢复最近记录，导出保留更早的历史', () async {
    final directory = await Directory.systemTemp.createTemp('diagnostics-');
    addTearDown(() => directory.delete(recursive: true));
    const count = DiagnosticLog.recentLimit + 2;
    for (var i = 0; i < 2; i++) {
      final lines = StringBuffer();
      for (var j = i * count ~/ 2; j < (i + 1) * count ~/ 2; j++) {
        lines.writeln(
          jsonEncode({
            'time': '2026-11-22T00:00:00Z',
            'level': 'info',
            'area': 'app',
            'event': 'app.started',
            'fields': {'count': j},
          }),
        );
      }
      await File('${directory.path}/events.${1 - i}.jsonl')
          .writeAsString(lines.toString());
    }
    final log = await DiagnosticLog.open(directory);
    addTearDown(log.close);
    final expected = List.generate(count, (i) => i);
    expect(log.recent.map((r) => r.fields['count']), expected.skip(2));
    final lines = const LineSplitter().convert(utf8.decode(await log.export()));
    expect(lines.map((line) => jsonDecode(line)['fields']['count']), expected);
  });
}

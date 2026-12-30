import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../scripts/src/repository_tooling.dart';

void check(bool valid, Object details) {
  if (!valid) throw StateError(details.toString());
}

String digest(String name) =>
    sha256.convert(File(name).readAsBytesSync()).toString();
const repo = 'test/fscrcpy';
final revision = 'a' * 40;

// 测试子进程仅在临时工作目录读写，模拟 GitHub CLI 的逐次响应。
void gh(List<String> args) {
  final results = File('results');
  final state = File('state.json');
  if (results.existsSync()) {
    check(
      args.toSet().containsAll({
        'repos/$repo/actions/workflows/ci.yml/runs',
        'branch=main',
        'event=push',
        'head_sha=$revision',
      }),
      args,
    );
    final lines = results.readAsLinesSync();
    stdout.writeln('${lines.removeAt(0)}\thttps://example.com/actions/runs/1');
    results.writeAsStringSync(lines.join('\n'));
  } else if (state.existsSync()) {
    const run = 'repos/$repo/actions/runs/7';
    final data = jsonDecode(state.readAsStringSync()) as Map;
    final attempt = data['attempt'] as int;
    final failed = data['attempts'][attempt - (data['first'] as int)] as List;
    if (args[1] == run) {
      stdout.writeln(
        data['poll'] as bool
            ? 'in_progress\t-\t$attempt'
            : 'completed\t${failed.isEmpty ? "success" : "cancelled"}\t$attempt',
      );
      data['poll'] = false;
    } else if (args[1] == '--method' &&
        args[2] == 'POST' &&
        args[3] == '$run/rerun-failed-jobs') {
      data['attempt'] = attempt + 1;
      data['poll'] = true;
    } else if (args[1] == '--paginate' &&
        args[2] == '$run/attempts/$attempt/jobs?per_page=100') {
      for (final i in failed.asMap().keys) {
        stdout.writeln('$i\tapple ($i)');
      }
    } else {
      stdout.writeln(
        failed[int.parse(args[1].split('/').reversed.elementAt(1))],
      );
    }
    state.writeAsStringSync(jsonEncode(data));
  } else {
    final store = File('assets.json');
    final assets = jsonDecode(store.readAsStringSync()) as List;
    switch (args.take(2).join(' ')) {
      case 'api --paginate':
        stdout.writeln(
          jsonEncode([
            {
              'tag_name': Platform.environment['GITHUB_REF_NAME'],
              'draft': true,
            },
          ]),
        );
      case 'release view':
        stdout.writeln(7);
      case 'release upload':
        final names = args.skip(args.indexOf('--clobber') + 1).toList();
        File('uploaded').writeAsStringSync(names.join('\n'));
        assets.removeWhere((a) => names.contains(a['name']));
        for (final name in names) {
          final bad =
              name == 'replace.apk' &&
              Platform.environment['CORRUPT_UPLOAD'] == 'true';
          assets.add({
            'name': name,
            'state': 'uploaded',
            'digest': 'sha256:${bad ? "wrong" : digest(name)}',
          });
        }
        store.writeAsStringSync(jsonEncode(assets));
      case 'release edit':
        if (args.contains('--draft=false')) File('published').createSync();
      default:
        check(args.first == 'api', args);
        stdout.writeln(jsonEncode(assets));
    }
  }
}

Future<void> scenario(Future<void> Function(Directory) test) async {
  final dir = Directory.systemTemp.createTempSync('publish-test-');
  try {
    final script = File.fromUri(Platform.script).absolute.path;
    final cli = File(p.join(dir.path, 'gh'))
      ..writeAsStringSync(
        '#!/bin/sh\nexec "${Platform.resolvedExecutable}" --disable-dart-dev "$script" gh "\$@"\n',
      );
    final sleep = File(p.join(dir.path, 'sleep'))
      ..writeAsStringSync('#!/bin/sh\nexit 0\n');
    await runTool(['chmod', '755', cli.path, sleep.path]);
    await test(dir);
  } finally {
    dir.deleteSync(recursive: true);
  }
}

Future<String> run(
  Directory dir,
  String script,
  List<String> args,
  int expected, {
  bool corrupt = false,
}) async {
  final result = await Process.run(
    'bash',
    [p.join(repositoryRoot().path, 'scripts', '$script.sh'), ...args],
    workingDirectory: dir.path,
    environment: {
      'PATH': '${dir.path}:${Platform.environment["PATH"]}',
      'GITHUB_REF_NAME': 'v0.1.0-preview.2',
      'GITHUB_REPOSITORY': repo,
      'PREVIEW': 'true',
      'CORRUPT_UPLOAD': '$corrupt',
    },
  ).timeout(const Duration(minutes: 1));
  final output = '${result.stdout}${result.stderr}';
  check(result.exitCode == expected, output);
  return output;
}

Future<void> main(List<String> args) async {
  if (args.isNotEmpty && args.first == 'gh') {
    gh(args.sublist(1));
    return;
  }
  for (final (lines, code) in [
    (['completed\tsuccess'], 0),
    (['queued\t-', 'in_progress\t-', 'completed\tsuccess'], 0),
    (['completed\tfailure'], 1),
    (['completed\tcancelled'], 1),
    (['missing\t-'], 1),
  ]) {
    await scenario((dir) async {
      final results = File(p.join(dir.path, 'results'))
        ..writeAsStringSync(lines.join('\n'));
      final output = await run(dir, 'wait_for_main_ci', [repo, revision], code);
      check(
        results.lengthSync() == 0 &&
            (code != 0 || output.contains('Verified main CI')),
        output,
      );
    });
  }
  for (final (first, attempts, reruns, code) in [
    (
      1,
      [
        [true],
        [true, true],
        <bool>[],
      ],
      2,
      0,
    ),
    (
      1,
      [
        [true, false],
      ],
      0,
      0,
    ),
    (
      1,
      [
        [false],
      ],
      0,
      0,
    ),
    (
      7,
      [
        [true],
        [true],
      ],
      1,
      1,
    ),
  ]) {
    await scenario((dir) async {
      final state = File(p.join(dir.path, 'state.json'))
        ..writeAsStringSync(
          jsonEncode({
            'attempts': attempts,
            'first': first,
            'attempt': first,
            'poll': true,
          }),
        );
      final output = await run(dir, 'rerun_unassigned_jobs', [repo, '7'], code);
      check(
        jsonDecode(state.readAsStringSync())['attempt'] == first + reruns,
        output,
      );
    });
  }
  for (final corrupt in [false, true]) {
    await scenario((dir) async {
      File file(String name) => File(p.join(dir.path, name));
      file('keep.apk').writeAsStringSync('existing APK');
      file('replace.apk').writeAsStringSync('fresh APK');
      file('SHA256SUMS').writeAsStringSync(
        [
          for (final name in ['keep.apk', 'replace.apk'])
            '${digest(file(name).path)}  $name\n',
        ].join(),
      );
      file('notes.md').writeAsStringSync('Preview notes.\n');
      file('assets.json').writeAsStringSync(
        jsonEncode([
          {
            'name': 'keep.apk',
            'state': 'uploaded',
            'digest': 'sha256:${digest(file("keep.apk").path)}',
          },
          {
            'name': 'replace.apk',
            'state': 'uploaded',
            'digest': 'sha256:outdated',
          },
        ]),
      );
      final output = await run(
        dir,
        'publish_release',
        [dir.path, file('notes.md').path],
        corrupt ? 1 : 0,
        corrupt: corrupt,
      );
      final names = file('uploaded').readAsLinesSync();
      check(
        file('published').existsSync() != corrupt &&
            names.length == 2 &&
            names.toSet().containsAll({'replace.apk', 'SHA256SUMS'}),
        output,
      );
      if (corrupt) {
        check(
          output.contains('ERROR [GitHub release/verify remote checksums]') &&
              output.contains('Missing or mismatched: replace.apk'),
          output,
        );
      }
    });
  }
  stdout.writeln('PASS: release gate, retries and asset verification');
}

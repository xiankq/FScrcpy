import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../tool/build_ffmpeg.dart';
import '../tool/sources.dart';
import '../../../scripts/src/repository_tooling.dart';

void check(bool ok, Object detail) {
  if (!ok) throw StateError(detail.toString());
}

Future<void> main(List<String> args) async {
  if (args.isNotEmpty) {
    await exercise(args.single);
    return;
  }
  await checkSourceCleanup();
  final work = Directory.systemTemp.createTempSync('media codec build ');
  final root = work.resolveSymbolicLinksSync();
  try {
    if (Platform.isMacOS) {
      await checkAppleAssembly(root);
    }
    final bin = Directory('$root/bin')..createSync();
    void stub(String name, String content) {
      final path = '${bin.path}/$name';
      File(path).writeAsStringSync(content);
      capture('chmod', ['755', path]);
    }

    stub('xcrun', '#!/bin/sh\necho /test-sdk\n');
    stub('cargo', r'''#!/bin/sh
set -eu
output="$(pwd -P)/target"
if [ "$1" = metadata ]; then
  printf '{"target_directory":"%s"}\n' "$output"
  exit 0
fi
while [ "$#" -gt 0 ]; do
  case "$1" in
    --target) target="$2"; shift ;;
  esac
  shift
done
mkdir -p "$output/$target/release"
printf '%s\n' "$(pwd -P)" "$MEDIA_CODEC_FFMPEG_ROOT" > "$output/$target/release/libmedia_codec_native.a"
''');
    Link('$root/scripts').createSync('${repositoryRoot().path}/scripts');
    final package = '$root/packages/media_codec';
    for (final name in ['third_party', 'tool', 'native']) {
      copyDirectory(Directory('$mediaRoot/$name'), Directory('$package/$name'));
    }
    Directory('$root/rust/media_codec').createSync(recursive: true);
    final config = File('$root/.dart_tool/package_config.json')
      ..parent.createSync();
    File(p.join(repositoryRoot().path, '.dart_tool/package_config.json'))
        .copySync(config.path);
    await runTool(
      [
        dartExecutable,
        '--disable-dart-dev',
        Platform.script.toFilePath(),
        root,
      ],
      environment: {
        'PATH': '${bin.path}:${Platform.environment["PATH"]}',
        'CARGO_HOME': root,
      },
    );
  } finally {
    work.deleteSync(recursive: true);
  }
}

Future<void> checkAppleAssembly(String root) async {
  final source = File('$root/probe.asm')
    ..writeAsStringSync('section .text\nret\n');
  for (final (platform, sdk, expected, minimum) in [
    ('macos', 'macosx', 'MACOS', '10.15'),
    ('ios', 'iphonesimulator', 'IOSSIMULATOR', '13.0'),
  ]) {
    final config = configuration(platform, 'x64', sdk);
    final object = '$root/$sdk.o';
    await runTool(
      ['nasm', '-f', 'macho64', source.path, '-o', object],
      environment: {'NASMENV': config['nasmEnv'] as String? ?? ''},
    );
    final commands = capture('vtool', ['-show-build', object]);
    check(
      commands.contains('platform $expected') &&
          commands.contains('minos $minimum'),
      commands,
    );
  }
}

Future<void> exercise(String root) async {
  final package = '$root/packages/media_codec';
  final cache = '$root/.dart_tool/media_codec';
  final builder = File('$package/tool/build_ffmpeg.dart');
  final apple = [
    dartExecutable,
    '--disable-dart-dev',
    '$package/tool/build_apple.dart',
  ];
  final cleanOutput = '$root/clean';
  await runTool(
    apple,
    environment: {'ACTION': 'clean', 'BUILT_PRODUCTS_DIR': cleanOutput},
  );
  check(!Directory(cleanOutput).existsSync(), 'Clean must not create products');
  final prefixes = <String, String>{};
  for (final (platform, sdk, triple) in [
    ('macos', 'macosx', 'aarch64-apple-darwin'),
    ('ios', 'iphoneos', 'aarch64-apple-ios'),
    ('ios', 'iphonesimulator', 'aarch64-apple-ios-sim'),
  ]) {
    final prefix = p.join(
      cache,
      'ffmpeg',
      p.basename(defaultPrefix(platform, 'arm64', sdk)),
    );
    check(!prefixes.containsValue(prefix), prefix);
    prefixes[sdk] = prefix;
    final valid = configuration(platform, 'arm64', sdk);
    for (final name in [
      'lib/libavcodec.a',
      'lib/libavutil.a',
      'lib/libswscale.a',
      'lib/libdav1d.a',
      'include/libavcodec/avcodec.h',
      'include/libavutil/avutil.h',
      'include/libswscale/swscale.h',
      for (final name in mediaNotices(valid)) 'share/media_codec/$name',
    ]) {
      final file = File('$prefix/$name');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync('fixture');
    }
    final receipt = File('$prefix/media-codec-build.json');
    receipt.writeAsStringSync(jsonEncode(valid));
    const stage = 'media_codec_native/arm64';
    const name = 'libmedia_codec_native.a';
    final library = File('$root/rust/media_codec/target/$triple/release/$name');
    for (final mode in ['Debug', 'Release']) {
      final products = '$root/$mode-$sdk';
      Future<void> buildApple() async {
        await runTool(
          apple,
          environment: {
            'ACTION': 'build',
            'BUILT_PRODUCTS_DIR': products,
            'PLATFORM_NAME': sdk,
            'ARCHS': 'arm64',
            'MEDIA_CODEC_FFMPEG_ROOT': prefix,
          },
        );
      }

      await buildApple();
      if (mode == 'Release' && sdk == 'macosx') {
        final staged = File('$products/$name');
        final original = DateTime.utc(2020);
        staged.setLastModifiedSync(original);
        await buildApple();
        check(
          staged.lastModifiedSync().isAtSameMomentAs(original),
          'Unchanged archive was rewritten',
        );
      }
      check(
        library.readAsStringSync() == '$root/rust/media_codec\n$prefix\n',
        library,
      );
      check(
        Link('$products/$stage').resolveSymbolicLinksSync() == prefix,
        prefix,
      );
      check(
        File('$products/$name').readAsStringSync() ==
            library.readAsStringSync(),
        products,
      );
      for (final header in [
        'libavutil/avutil.h',
        'libswscale/swscale.h',
        'media_codec_native/media_codec.h',
      ]) {
        check(File('$products/include/$header').existsSync(), header);
      }
      check(!File('$prefix/lib/$name').existsSync(), prefix);
    }
    library.writeAsStringSync('next build');
    check(
      File('$root/Debug-$sdk/$name').readAsStringSync() != 'next build',
      stage,
    );
    if (sdk == 'iphoneos') {
      final command = [
        dartExecutable,
        '--disable-dart-dev',
        builder.path,
        '--platform',
        'ios',
        '--arch',
        'arm64',
        '--verify-prefix',
        prefix,
      ];
      final before = receipt.readAsStringSync();
      final out = await runTool(command, quiet: true);
      check(out.stdout.toString().trim() == prefix, out.stdout.toString());
      final bad = await Process.run(command.first, [
        ...command.skip(1),
        '--sdk',
        'iphonesimulator',
      ]);
      check(
        bad.exitCode != 0 &&
            bad.stderr.toString().contains('Incompatible') &&
            receipt.readAsStringSync() == before,
        bad.stderr.toString(),
      );
      final license = File('$prefix/share/media_codec/dav1d-COPYING')
        ..deleteSync();
      final incomplete = await Process.run(
        command.first,
        command.skip(1).toList(),
      );
      check(
        incomplete.exitCode != 0 &&
            incomplete.stderr.toString().contains('incomplete') &&
            !license.existsSync() &&
            receipt.readAsStringSync() == before,
        'Missing license must invalidate an external prefix without changing it',
      );
      license.writeAsStringSync('fixture');
    }
    if (platform == 'macos') {
      for (final key in ['options', 'dav1dOptions', 'dav1dCrossFile']) {
        receipt.writeAsStringSync(jsonEncode(Map.of(valid)..remove(key)));
        check(!installed(prefix, valid), key);
      }
      receipt.writeAsStringSync(
        jsonEncode({
          ...valid,
          'options': ['--enable-everything'],
        }),
      );
      check(!installed(prefix, valid), 'unexpected options');
      receipt.writeAsStringSync(jsonEncode(valid));
      final lib = File('$prefix/lib/libavcodec.a')..writeAsStringSync('');
      check(!installed(prefix, valid), 'empty library');
      lib.writeAsStringSync('fixture');
    }
  }
  if (executable('cmake') != null && executable('ninja') != null) {
    File('$root/CMakeLists.txt')
        .writeAsStringSync('''cmake_minimum_required(VERSION 3.19)
project(CheckMedia NONE)
set(APPLE TRUE)
set(CMAKE_OSX_ARCHITECTURES arm64)
include(packages/media_codec/tool/cmake/ffmpeg.cmake)
''');
    final dir = Directory(root);
    await runTool([
      'cmake',
      '-S',
      '.',
      '-B',
      'build',
      '-G',
      'Ninja',
      '-DMEDIA_CODEC_FFMPEG_ROOT=${prefixes["macosx"]}',
    ], cwd: dir);
    final patch = Directory('$package/third_party/patches')
        .listSync()
        .whereType<File>()
        .firstWhere((f) => f.path.endsWith('.patch'));
    final lock = File('$package/third_party/dav1d.lock.json');
    builder.writeAsStringSync('\n// comment only\n', mode: FileMode.append);
    await runTool(['ninja', '-C', 'build'], cwd: dir, quiet: true);
    for (final (file, change, message) in [
      (patch, '${patch.readAsStringSync()}\n', 'patch SHA-256 mismatch'),
      (
        lock,
        jsonEncode({...readJson(lock.path), 'revision': 'changed'}),
        'Incompatible',
      ),
      (
        builder,
        builder.readAsStringSync().replaceAll(
          '--disable-network',
          '--enable-network',
        ),
        'Incompatible',
      ),
    ]) {
      final before = file.readAsStringSync();
      try {
        file.writeAsStringSync(change);
        final bad = await Process.run('ninja', [
          '-C',
          'build',
        ], workingDirectory: root);
        final out = '${bad.stdout}${bad.stderr}';
        check(bad.exitCode != 0 && out.contains(message), out);
      } finally {
        file.writeAsStringSync(before);
      }
      await runTool(['ninja', '-C', 'build'], cwd: dir, quiet: true);
    }
  }
  stdout.writeln(
    'PASS: Xcode link inputs, SDK isolation and pinned FFmpeg inputs',
  );
}

Future<void> checkSourceCleanup() async {
  final primary = StateError('archive failed');
  final secondary = FileSystemException('close failed');
  final trace = StackTrace.current;
  try {
    await withSourceCleanup<void>(
      () async => Error.throwWithStackTrace(primary, trace),
      () async => throw secondary,
    );
    throw StateError('Missing source failure');
  } on SourceCleanupFailure catch (failure, stack) {
    check(identical(failure.operation, primary), failure);
    check(identical(failure.cleanup, secondary), failure);
    check(stack.toString() == trace.toString(), stack);
  }
  try {
    await withSourceCleanup(() async => 1, () async => throw secondary);
    throw StateError('Missing cleanup failure');
  } on FileSystemException catch (error) {
    check(identical(error, secondary), error);
  }
}

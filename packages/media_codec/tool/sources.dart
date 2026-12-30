import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

typedef Json = Map<String, dynamic>;
final packageRoot = File(Platform.script.toFilePath())
    .resolveSymbolicLinksSync();
final mediaRoot = p.dirname(p.dirname(packageRoot));
final cacheRoot = p.normalize(
  p.join(mediaRoot, '../../.dart_tool/media_codec'),
);
final thirdParty = p.join(mediaRoot, 'third_party');

Json readJson(String path) => jsonDecode(File(path).readAsStringSync()) as Json;
Json sourceLock(String name) => readJson(p.join(thirdParty, '$name.lock.json'));

/// 本地安装与最终应用包必须携带同一套源码、授权和编译配置说明。
List<String> mediaNotices(Json config) => [
  'COPYING.LGPLv2.1',
  'LICENSE.md',
  'ffmpeg-config.h',
  'ffmpeg-components.h',
  'ffmpeg-source.json',
  for (final name in (config['dependencies'] as Json).keys) ...[
    '$name-COPYING',
    '$name-source.json',
  ],
  for (final patch in (config['patches'] as List).cast<Json>())
    patch['file'] as String,
];

List<Json> verifiedPatches(Json lock) {
  final patches = (lock['patches'] as List? ?? []).cast<Json>();
  for (final patch in patches) {
    final file = File(p.join(thirdParty, patch['file'] as String));
    if (sha256.convert(file.readAsBytesSync()).toString() != patch['sha256']) {
      throw StateError('FFmpeg patch SHA-256 mismatch: ${file.path}');
    }
  }
  return patches;
}

/// 同时保留构建失败和清理失败，命令行仍显示最先失败的位置。
final class SourceCleanupFailure implements Exception {
  SourceCleanupFailure(this.operation, this.cleanup, this.cleanupStack);
  final Object operation, cleanup;
  final StackTrace cleanupStack;

  @override
  String toString() => '$operation\nCleanup failed: $cleanup\n$cleanupStack';
}

Future<T> withSourceCleanup<T>(
  Future<T> Function() operation,
  Future<void> Function() cleanup,
) async {
  (Object, StackTrace)? failed;
  try {
    return await operation();
  } catch (error, stack) {
    failed = (error, stack);
    rethrow;
  } finally {
    try {
      await cleanup();
    } catch (error, stack) {
      if (failed == null) rethrow;
      Error.throwWithStackTrace(
        SourceCleanupFailure(failed.$1, error, stack),
        failed.$2,
      );
    }
  }
}

Future<T> withLock<T>(String path, Future<T> Function() body) async {
  final file = File('$path.lock');
  file.parent.createSync(recursive: true);
  final handle = await file.open(mode: FileMode.append);
  return withSourceCleanup(() async {
    await handle.lock(FileLock.blockingExclusive);
    return body();
  }, handle.close);
}

Future<File> verifiedArchive(String name, Json lock) {
  final file = File(
    p.join(cacheRoot, 'source', '$name-${lock["revision"]}.tar.gz'),
  );
  return withLock(file.path, () async {
    Future<void> verify(File archive) async {
      final hash = await sha256.bind(archive.openRead()).first;
      if (hash.toString() != lock['sha256']) {
        throw StateError(
          'Pinned $name source SHA-256 mismatch: ${archive.path}',
        );
      }
    }

    if (file.existsSync()) {
      await verify(file);
      return file;
    }
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 60);
    final temp = File('${file.path}.$pid.download');
    return withSourceCleanup(
      () async {
        final uri = Uri.parse(lock['url'] as String);
        final response = await (await client.getUrl(uri)).close();
        if (response.statusCode != 200) {
          throw HttpException('HTTP ${response.statusCode}', uri: uri);
        }
        await response
            .timeout(const Duration(seconds: 60))
            .pipe(temp.openWrite());
        await verify(temp);
        return temp.renameSync(file.path);
      },
      () async {
        client.close(force: true);
        if (temp.existsSync()) temp.deleteSync();
      },
    );
  });
}

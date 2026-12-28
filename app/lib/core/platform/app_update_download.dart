import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app_release.dart';
import 'models/app_update_package.dart';

/// 同一次下载的所有来源共用来自发布清单的大小和摘要。
final class AppUpdateDownload {
  AppUpdateDownload(this.package);

  final AppUpdatePackage package;
  HttpClient? _client;
  bool _cancelled = false;

  void cancel() {
    _cancelled = true;
    _client?.close(force: true);
  }

  Future<File?> run({
    String? source,
    required void Function(String source, int received) progress,
    required void Function() verifying,
  }) async {
    final directory = Directory(
      p.join((await getApplicationCacheDirectory()).path, 'updates'),
    );
    await directory.create(recursive: true);
    // 只留最近一次通过校验的包，避免每发布一版就永久多占一份空间。
    final destination = File(
      p.join(
        directory.path,
        'FScrcpy-update.${package.target.format.extension}',
      ),
    );
    final sources = source == null
        ? package.sources
        : {source: package.sources[source]!};
    for (final entry in sources.entries) {
      if (_cancelled) return null;
      final client = _client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 8);
      final part = File('${destination.path}.part');
      try {
        progress(entry.key, 0);
        if (_cancelled) return null;
        final response = await getUpdateResponse(client, entry.value);
        if (_cancelled) return null;
        final output = await part.open(mode: FileMode.write);
        var completed = false;
        var received = 0;
        final timer = Stopwatch()..start();
        try {
          await for (final chunk in response.timeout(
            const Duration(seconds: 15),
          )) {
            if (_cancelled) return null;
            received += chunk.length;
            if (received > package.bytes) throw const UpdateMismatch();
            await output.writeFrom(chunk);
            if (timer.elapsedMilliseconds >= 100) {
              progress(entry.key, received);
              timer.reset();
            }
          }
          completed = true;
        } finally {
          try {
            await output.close();
          } on FileSystemException catch (error, stack) {
            if (completed) rethrow;
            _reportCleanup(error, stack);
          }
        }
        if (_cancelled) return null;
        if (received != package.bytes) throw const UpdateMismatch();
        verifying();
        await verifyUpdate(part, package);
        if (_cancelled) return null;
        return await part.rename(destination.path);
      } on Object catch (error) {
        if (!isUpdateSourceError(error)) rethrow;
        if (_cancelled) return null;
        if (entry.key == sources.keys.last) rethrow;
      } finally {
        client.close(force: true);
        _client = null;
        try {
          if (await part.exists()) await part.delete();
        } on FileSystemException catch (error, stack) {
          _reportCleanup(error, stack);
        }
      }
    }
    return null;
  }
}

void _reportCleanup(FileSystemException error, StackTrace stack) {
  FlutterError.reportError(
    FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'update cleanup',
    ),
  );
}

bool isUpdateSourceError(Object error) =>
    error is SocketException ||
    error is HttpException ||
    error is TlsException ||
    error is TimeoutException ||
    error is FormatException ||
    error is UpdateMismatch;

final class UpdateMismatch implements Exception {
  const UpdateMismatch();
}

/// 在下载完成和实际打开前分别核对磁盘内容，缓存可能已被清理或替换。
Future<void> verifyUpdate(File file, AppUpdatePackage package) async {
  if (await file.length() != package.bytes) throw const UpdateMismatch();
  final digest = await Isolate.run(() => sha256.bind(file.openRead()).first);
  if (digest.toString() != package.sha256) throw const UpdateMismatch();
}

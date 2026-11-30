import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/content/content_cache.dart';
import 'package:fscrcpy/core/content/content_preview.dart';
import 'package:fscrcpy/core/content/thumbnail_jobs.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/files/file_cancellation.dart';
import 'package:fscrcpy/core/files/file_executor.dart';
import 'package:fscrcpy/core/files/file_failure.dart';
import 'package:fscrcpy/core/files/models/file_stamp.dart';

void main() {
  test('断线时预览收尾失败，重连后这台设备的预览仍能打开', () async {
    final temporary = await Directory.systemTemp.createTemp('content-preview-');
    final root = Directory(await temporary.resolveSymbolicLinks());
    addTearDown(() => root.delete(recursive: true));
    final cache = await ContentCache.open(
      root: root,
      freeBytes: (_) async => 8 * 1024 * 1024 * 1024,
    );
    final executor = _Executor();
    final content = ContentPreview(
      cache: cache,
      executor: executor,
      jobs: _UnusedJobs(),
    );
    addTearDown(() async {
      for (final batch in executor.batches) {
        batch.failClose = false;
        if (!batch.pending.isCompleted) {
          batch.pending.completeError(FileFailure('cancelled', 'closed'));
        }
      }
      await content.close().catchError((Object _) {});
    });

    // 断线：在途预览的读取句柄这一次没能确认关闭。
    final first = content.preview(deviceId: 'phone', path: '/sdcard/a.jpg');
    unawaited(first.then<void>((_) {}, onError: (Object _) {}));
    await executor.started.future;
    executor.batches.single.failClose = true;
    await expectLater(content.cancelDevice('phone'), throwsA(anything));

    // 重连后：新预览照常发起读取，不被当作「内容所有者已关闭」拒绝。
    executor.started = Completer<void>();
    final second = content.preview(deviceId: 'phone', path: '/sdcard/b.jpg');
    unawaited(second.then<void>((_) {}, onError: (Object _) {}));
    await executor.started.future.timeout(const Duration(seconds: 2));
    expect(executor.batches, hasLength(2));
  });
}

final class _Executor implements FileExecutor, FileReadExecutor {
  final batches = <_Batch>[];
  var started = Completer<void>();

  @override
  Future<FileReadBatch> beginRead(
    String device, {
    required FileCancellation cancellation,
  }) async {
    final batch = _Batch(this);
    batches.add(batch);
    return batch;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Batch implements FileReadBatch {
  _Batch(this.owner);
  final _Executor owner;
  final pending = Completer<FileStamp>();
  bool failClose = false;

  @override
  Future<FileStamp> stat(String path) {
    if (!owner.started.isCompleted) owner.started.complete();
    return pending.future;
  }

  @override
  Future<void> close() async {
    if (failClose) {
      throw const RequestFailure('io_error', 'close receipt lost');
    }
    if (!pending.isCompleted) {
      pending.completeError(FileFailure('cancelled', 'closed'));
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _UnusedJobs implements ThumbnailJobs {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

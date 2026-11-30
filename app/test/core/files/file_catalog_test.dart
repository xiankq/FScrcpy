import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/files/file_cancellation.dart';
import 'package:fscrcpy/core/files/file_catalog.dart';
import 'package:fscrcpy/core/files/file_executor.dart';
import 'package:fscrcpy/core/files/file_failure.dart';
import 'package:fscrcpy/core/files/file_search.dart';
import 'package:fscrcpy/core/files/models/file_directory_facts.dart';
import 'package:fscrcpy/core/files/models/file_stamp.dart';

void main() {
  for (final (label, drop) in [
    (
      '设备停止',
      (FileCatalog catalog, _Executor _) => catalog.cancelDevice('phone'),
    ),
    (
      '列目录时报连接断开',
      (FileCatalog _, _Executor executor) async => executor.listing
          .completeError(const FileFailure('disconnected', 'transport closed')),
    ),
  ]) {
    test('搜索途中断线（$label）记为「已中断」，不是用户停止', () async {
      final executor = _Executor();
      final catalog = FileCatalog(executor);
      addTearDown(catalog.close);
      final started = await catalog.startSearch(
        'phone',
        path: '/sdcard',
        query: 'a',
      );
      await executor.listed.future;

      await drop(catalog, executor);
      await catalog.cancelSearch(started.target);

      final result = await catalog.readSearch(started.target);
      expect(result.status, FileSearchStatus.interrupted);
    });
  }
}

final class _Executor implements FileExecutor {
  final listed = Completer<void>();
  final listing = Completer<FileDirectoryFacts>();

  @override
  Future<FileStamp> stat(
    String device,
    String path, {
    required bool local,
    bool followStorageAlias = false,
    required FileCancellation cancellation,
  }) async => const FileStamp(mode: 0x41ed, size: 0, modifiedSeconds: 1);

  @override
  Future<FileDirectoryFacts> list(
    String device,
    String path, {
    required bool local,
    required int limit,
    required FileCancellation cancellation,
  }) {
    if (!listed.isCompleted) listed.complete();
    final remove = cancellation.onCancel(() {
      if (!listing.isCompleted) {
        listing.completeError(const FileFailure('cancelled', '已取消'));
      }
    });
    return listing.future.whenComplete(remove);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

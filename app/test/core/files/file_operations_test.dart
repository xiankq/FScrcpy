import 'package:adb/adb.dart' show AdbException;
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';
import 'package:scrcpy_connect/core/gallery/gallery_library.dart';
import 'package:scrcpy_connect/core/diagnostics/diagnostic_reporter.dart';
import 'package:scrcpy_connect/core/files/file_operations.dart';
import 'package:scrcpy_connect/core/files/file_transfers.dart';

void main() {
  test('只读传输和分享时不创建目录、搜索、相册或变更执行器', () async {
    final operations = FileOperations(
      search: () => throw StateError('不应创建搜索'),
      gallery: () => throw StateError('不应创建相册扫描'),
      directories: () => throw StateError('不应创建目录查询'),
      mutations: () => throw StateError('不应创建文件变更'),
      transfers: _Transfers(),
      isDisposed: () => false,
      isStateUnverified: () => false,
      diagnostics: DiagnosticReporter(null),
    );
    expect((await operations.readTransfers()).transfers, isEmpty);
    expect(await operations.readIncomingShares(), isEmpty);
  });

  test('相册读到一半断开时，已读批次保留，失败带上 ADB 的错误代码', () async {
    final operations = FileOperations(
      search: () => throw StateError('不应创建搜索'),
      gallery: _BrokenGallery.new,
      directories: () => throw StateError('不应创建目录查询'),
      mutations: () => throw StateError('不应创建文件变更'),
      transfers: _Transfers(),
      isDisposed: () => false,
      isStateUnverified: () => false,
      diagnostics: DiagnosticReporter(null),
    );
    final batches = <List<FileCatalogEntry>>[];
    Object? failure;
    try {
      await for (final batch in operations.readMedia('phone')) {
        batches.add(batch);
      }
    } catch (error) {
      failure = error;
    }
    expect(batches.single.single.path, '/sdcard/a.jpg');
    expect(failure, isA<RequestFailure>());
    expect((failure! as RequestFailure).code, 'disconnected');
  });
}

class _BrokenGallery implements GalleryLibrary {
  @override
  Stream<List<FileCatalogEntry>> readMedia(String deviceId) async* {
    yield const [FileCatalogEntry(path: '/sdcard/a.jpg')];
    throw const AdbException('disconnected');
  }
}

class _Transfers implements FileTransfers {
  @override
  Future<FileTransferCollection> readTransfers() async =>
      const FileTransferCollection();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

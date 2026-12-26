import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/content/content_cache.dart';
import 'package:fscrcpy/core/files/models/file_cache_reservation.dart';
import 'package:fscrcpy/core/files/models/file_transfer_snapshot.dart';
import 'package:fscrcpy/core/files/saved_copies.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory root;
  setUp(() => root = Directory.systemTemp.createTempSync('fscrcpy-saved'));
  tearDown(() => root.deleteSync(recursive: true));

  test('同名时另取新名字，不覆盖已有文件', () async {
    final source = File(p.join(root.path, 'source'))..writeAsStringSync('new');
    final target = p.join(root.path, 'downloads');
    final names = [
      for (var index = 0; index < 3; index++)
        p.basename(
          await SavedCopies.copyInto(source.path, target, 'photo.jpg'),
        ),
    ];
    expect(names, ['photo.jpg', 'photo (1).jpg', 'photo (2).jpg']);

    File(p.join(target, 'note.txt')).writeAsStringSync('old');
    await SavedCopies.copyInto(source.path, target, 'note.txt');
    expect(File(p.join(target, 'note.txt')).readAsStringSync(), 'old');
  });

  test('来源读不到时报错，不在目标目录留下空文件', () async {
    final target = p.join(root.path, 'downloads');
    await expectLater(
      SavedCopies.copyInto(p.join(root.path, 'missing'), target, 'a.txt'),
      throwsA(isA<FileSystemException>()),
    );
    expect(Directory(target).listSync(), isEmpty);
  });

  test('另存目录保留空目录、空子目录和零字节文件', () async {
    final source = Directory(p.join(root.path, 'source'))..createSync();
    final target = p.join(root.path, 'downloads');
    await SavedCopies.copyInto(source.path, target, 'empty');
    expect(Directory(p.join(target, 'empty')).existsSync(), isTrue);
    Directory(p.join(source.path, 'inside', 'empty'))
        .createSync(recursive: true);
    File(p.join(source.path, 'zero')).createSync();
    await SavedCopies.copyInto(source.path, target, 'mixed');
    expect(
      Directory(p.join(target, 'mixed', 'inside', 'empty')).existsSync(),
      isTrue,
    );
    expect(File(p.join(target, 'mixed', 'zero')).lengthSync(), 0);
    File(p.join(source.path, 'zero')).writeAsStringSync('new');
    final next = await SavedCopies.copyInto(source.path, target, 'mixed');
    expect(p.basename(next), 'mixed (1)');
    expect(File(p.join(next, 'zero')).readAsStringSync(), 'new');
    expect(File(p.join(target, 'mixed', 'zero')).lengthSync(), 0);
  });

  test('系统另存完成或失败后，暂存都可清理，已交付副本仍在', () async {
    final previous = PathProviderPlatform.instance;
    addTearDown(() => PathProviderPlatform.instance = previous);
    final downloads = Directory(p.join(root.path, 'downloads'))..createSync();
    PathProviderPlatform.instance = _Paths(downloads.path);
    final cache = await ContentCache.open(
      root: Directory(p.join(root.path, 'cache')),
    );
    final outgoing = p.join(root.path, 'outgoing');
    await cache.configure(outgoingDirectory: outgoing);
    for (final fail in [false, true]) {
      final name = fail ? 'missing' : 'ok';
      final file = File(p.join(outgoing, name))..writeAsStringSync('example');
      final saved = await SavedCopies.publishTransfers(
        [
          FileTransferSnapshot(
            id: name,
            name: name,
            localPath: fail ? p.join(outgoing, 'missing-source') : file.path,
          ),
        ],
        acquire: (id) => cache.reserve([FileCacheReservation(file.path, 0)]),
        release: cache.release,
      );
      expect(saved, !fail);
      expect((await cache.status()).protectedBytes, 0);
      await cache.clear();
      expect(file.existsSync(), isFalse);
    }
    expect(File(p.join(downloads.path, 'ok')).readAsStringSync(), 'example');
  });

  test('设置里的保存位置还在就用它', () async {
    expect(await SavedCopies.directory(root.path), root.path);
  });
}

class _Paths extends PathProviderPlatform {
  _Paths(this.path);
  final String path;
  @override
  Future<String?> getDownloadsPath() async => path;
}

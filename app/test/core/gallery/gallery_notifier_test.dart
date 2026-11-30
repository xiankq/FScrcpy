import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';
import 'package:scrcpy_connect/core/gallery/gallery_history_notifier.dart';
import 'package:scrcpy_connect/core/gallery/gallery_library.dart';
import 'package:scrcpy_connect/core/gallery/gallery_library_provider.dart';
import 'package:scrcpy_connect/core/gallery/gallery_notifier.dart';

import '../../support/fixed_state.dart';

const _device = DeviceSnapshot(id: 'device', guid: 'guid');

void main() {
  late _Library library;
  late ProviderContainer container;
  final scope = Object();
  final provider = galleryProvider(_device, scope: scope);
  setUp(() {
    library = _Library();
    container = ProviderContainer(
      overrides: [galleryLibraryProvider.overrideWithValue(library)],
    );
    container.listen(provider, (_, _) {});
  });
  tearDown(() => container.dispose());

  List<String?> paths() =>
      container.read(provider).items.map((file) => file.path).toList();

  test('首次读取每到一批就显示，读完标记为完整结果', () async {
    final done = container.read(provider.notifier).load();
    library.reads.single.add([_file('/a.jpg')]);
    await flushProviders(container);
    expect(paths(), ['/a.jpg']);
    expect(container.read(provider).loading, isTrue);

    library.reads.single.add([_file('/b.jpg')]);
    await library.reads.single.close();
    await done;
    expect(paths(), ['/a.jpg', '/b.jpg']);
    expect(container.read(provider).loaded, isTrue);
  });

  test('已有照片时重新读取读完才整批替换', () async {
    final notifier = container.read(provider.notifier);
    final first = notifier.load();
    library.reads.single.add([_file('/old.jpg')]);
    await library.reads.single.close();
    await first;

    final second = notifier.load();
    library.reads.last.add([_file('/new.jpg')]);
    await flushProviders(container);
    expect(paths(), ['/old.jpg']);

    library.reads.last.add([_file('/old.jpg')]);
    await library.reads.last.close();
    await second;
    expect(paths(), ['/new.jpg', '/old.jpg']);
  });

  test('读取失败保留已显示的照片并给出原因，与空相册区分', () async {
    final notifier = container.read(provider.notifier);
    final done = notifier.load();
    library.reads.single
      ..add([_file('/a.jpg')])
      ..addError(const RequestFailure('disconnected', 'gone'));
    await done;
    final failed = container.read(provider);
    expect(paths(), ['/a.jpg']);
    expect(failed.error, '手机连接已断开。重新连接后再试。');
    expect(failed.loaded, isFalse);

    final empty = notifier.load();
    await library.reads.last.close();
    await empty;
    final state = container.read(provider);
    expect(state.items, isEmpty);
    expect(state.error, isNull);
    expect(state.loaded, isTrue);
  });

  test('离开相册时停止读取手机媒体库', () async {
    unawaited(container.read(provider.notifier).load());
    await flushProviders(container);
    expect(library.reads.single.hasListener, isTrue);

    container.dispose();

    expect(library.reads.single.hasListener, isFalse);
  });

  test('重进时先显示上次的照片', () async {
    container
        .read(galleryHistoryProvider.notifier)
        .save(
          _device,
          [_file('/saved.jpg')],
          40,
          loaded: true,
          source: library,
        );

    final reentry = Object();
    final state = container.read(galleryProvider(_device, scope: reentry));

    expect(state.items.single.path, '/saved.jpg');
    expect(state.loaded, isTrue);
  });
}

FileCatalogEntry _file(String path) =>
    FileCatalogEntry(name: path.substring(1), path: path, mime: 'image/jpeg');

class _Library implements GalleryLibrary {
  final reads = <StreamController<List<FileCatalogEntry>>>[];

  @override
  Stream<List<FileCatalogEntry>> readMedia(String deviceId) {
    final read = StreamController<List<FileCatalogEntry>>();
    reads.add(read);
    return read.stream;
  }
}

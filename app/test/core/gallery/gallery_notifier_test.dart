import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_list_state.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/gallery/gallery_history_notifier.dart';
import 'package:fscrcpy/core/gallery/gallery_library.dart';
import 'package:fscrcpy/core/gallery/gallery_library_provider.dart';
import 'package:fscrcpy/core/gallery/gallery_notifier.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';

import '../../support/fixed_state.dart';

const _device = DeviceSnapshot(
  id: 'device',
  guid: 'guid',
  status: DeviceConnectionStatus.connected,
  connectionId: 'first',
);

void main() {
  late _Library library;
  late ProviderContainer container;
  final scope = Object();
  final provider = galleryProvider(_device, scope: scope);
  setUp(() {
    library = _Library();
    container = ProviderContainer(
      overrides: [
        galleryLibraryProvider.overrideWithValue(library),
        deviceListProvider.overrideWith(_Devices.new),
        recoveryStateProvider.overrideWith(FixedRecovery.new),
      ],
    );
    container.listen(provider, (_, _) {});
  });
  tearDown(() => container.dispose());

  List<String?> paths() =>
      container.read(provider).items.map((file) => file.path).toList();

  test('首次读取立即显示首批，读完立即交付后续内容并标记为完整结果', () async {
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
    expect(failed.error.toString(), '手机连接已断开。重新连接后再试。');
    expect(failed.loaded, isFalse);

    final empty = notifier.load();
    await library.reads.last.close();
    await empty;
    final state = container.read(provider);
    expect(state.items, isEmpty);
    expect(state.error, isNull);
    expect(state.loaded, isTrue);
  });

  test('读取中断线时停止旧读取、刷新可用，重连后自动重新读取', () async {
    final notifier = container.read(provider.notifier);
    final done = notifier.load();
    library.reads.single.add([_file('/a.jpg')]);
    await flushProviders(container);
    final devices = container.read(deviceListProvider.notifier) as _Devices;

    devices.replace(
      _device.copyWith(
        status: DeviceConnectionStatus.offline,
        connectionId: null,
      ),
    );
    await flushProviders(container);
    await done;
    expect(library.reads.single.hasListener, isFalse);
    expect(container.read(provider).loading, isFalse);
    expect(container.read(provider).error.toString(), '手机连接已断开。重新连接后再试。');
    expect(paths(), ['/a.jpg']);

    devices.replace(_device.copyWith(connectionId: 'second'));
    await flushProviders(container);
    expect(library.reads, hasLength(2));
    expect(container.read(provider).loading, isTrue);
    library.reads.last.add([_file('/b.jpg')]);
    await library.reads.last.close();
    await flushProviders(container);
    expect(paths(), ['/b.jpg']);
    expect(container.read(provider).loaded, isTrue);
    expect(container.read(provider).error, isNull);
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

class _Devices extends DeviceListNotifier {
  @override
  DeviceListState build() => DeviceListState(devices: const [_device]);

  void replace(DeviceSnapshot device) =>
      state = DeviceListState(devices: [device]);
}

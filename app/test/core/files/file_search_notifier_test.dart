import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_search.dart';
import 'package:fscrcpy/core/files/file_search_notifier.dart';

import '../../support/fixed_state.dart';

void main() {
  test('断线中断的搜索在设备重新连上后自动按原条件重新搜索', () async {
    final search = _Search();
    var readiness = const DeviceReadiness(
      connectionId: 'one',
      status: .connected,
    );
    final readinessSource = Provider((ref) => readiness);
    final container = ProviderContainer(
      overrides: [
        fileSearchSourceProvider.overrideWithValue(search),
        deviceReadinessProvider('phone')
            .overrideWith((ref) => ref.watch(readinessSource)),
      ],
    );
    addTearDown(container.dispose);
    final scope = Object();
    final provider = fileSearchProvider('phone', scope: scope);
    container.listen(provider, (_, _) {});

    await container
        .read(provider.notifier)
        .start('cat', .images, path: '/sdcard/DCIM');
    expect(
      container.read(provider).result?.status,
      FileSearchStatus.interrupted,
    );

    readiness = const DeviceReadiness(status: .offline);
    container.invalidate(readinessSource);
    await flushProviders(container);
    expect(search.starts, hasLength(1));

    search.next = FileSearchStatus.completed;
    readiness = const DeviceReadiness(connectionId: 'two', status: .connected);
    container.invalidate(readinessSource);
    await flushProviders(container);
    await flushProviders(container);

    expect(search.starts, hasLength(2));
    expect(search.starts.last, (
      query: 'cat',
      filter: FileCatalogFilter.images,
      path: '/sdcard/DCIM',
    ));
    expect(container.read(provider).result?.status, FileSearchStatus.completed);
  });
}

final class _Search implements FileSearch {
  final starts = <({String query, FileCatalogFilter filter, String path})>[];
  var next = FileSearchStatus.interrupted;

  FileSearchSnapshot _snapshot(
    String path,
    String query,
    FileCatalogFilter filter,
  ) => FileSearchSnapshot(
    deviceId: 'phone',
    searchId: 'search-${starts.length}',
    path: path,
    query: query,
    filter: filter,
    status: next,
  );

  @override
  Future<FileSearchSnapshot> startSearch(
    String deviceId, {
    required String path,
    required String query,
    FileCatalogFilter filter = .all,
  }) async {
    starts.add((query: query, filter: filter, path: path));
    return _snapshot(path, query, filter);
  }

  @override
  Future<FileSearchSnapshot> readSearch(
    FileSearchTarget target, {
    int offset = 0,
    int limit = 500,
  }) async {
    final last = starts.last;
    return _snapshot(last.path, last.query, last.filter);
  }

  @override
  Future<void> cancelSearch(FileSearchTarget target) async {}
}

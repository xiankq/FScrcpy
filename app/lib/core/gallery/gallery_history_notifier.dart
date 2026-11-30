import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';
import 'package:scrcpy_connect/core/gallery/gallery_library.dart';
import 'package:scrcpy_connect/core/gallery/models/gallery_history_entry.dart';

import 'gallery_library_provider.dart';

part 'gallery_history_notifier.g.dart';

/// 同一应用 scope 里各设备上次看到的相册，最多保留八台设备。
@Riverpod(keepAlive: true)
class GalleryHistoryNotifier extends _$GalleryHistoryNotifier {
  @override
  Map<String, GalleryHistoryEntry> build() {
    ref.watch(galleryLibraryProvider);
    return const {};
  }

  GalleryHistoryEntry? read(DeviceSnapshot device) {
    if (!ref.mounted) return null;
    final entry = state[device.id];
    return entry != null && entry.matches(device) ? entry : null;
  }

  void save(
    DeviceSnapshot device,
    List<FileCatalogEntry> items,
    double offset, {
    required bool loaded,
    required GalleryLibrary source,
  }) {
    if (!ref.mounted || !identical(ref.read(galleryLibraryProvider), source)) {
      return;
    }
    final id = device.id;
    if (id.isEmpty) return;
    final next = {...state}..remove(id);
    while (next.length >= 8) {
      next.remove(next.keys.first);
    }
    next[id] = GalleryHistoryEntry(
      device: device,
      items: List.unmodifiable(items),
      loaded: loaded,
      scrollOffset: offset,
    );
    state = Map.unmodifiable(next);
  }
}

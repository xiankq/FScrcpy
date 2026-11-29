import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';
import 'package:scrcpy_connect/core/gallery/gallery_history_notifier.dart';
import 'package:scrcpy_connect/core/gallery/models/gallery_state.dart';

import 'gallery_library_provider.dart';

import 'package:scrcpy_connect/core/settings/app_locale.dart';

export 'package:scrcpy_connect/core/gallery/models/gallery_state.dart';

part 'gallery_notifier.g.dart';

/// 一个相册页的照片和视频。首次读取边到边显示；已有内容时读完再整批替换，
/// 浏览中不会被半份结果打乱。读取失败保留已显示的内容。
@riverpod
class GalleryNotifier extends _$GalleryNotifier {
  StreamSubscription<List<FileCatalogEntry>>? _read;
  Completer<void>? _done;

  @override
  GalleryState build(DeviceSnapshot device, {required Object scope}) {
    ref.watch(galleryLibraryProvider);
    ref.onDispose(() {
      unawaited(_read?.cancel());
      _read = null;
      _done?.complete();
      _done = null;
    });
    final previous = ref.read(galleryHistoryProvider.notifier).read(device);
    return GalleryState(
      items: previous?.items ?? const [],
      loaded: previous?.loaded ?? false,
    );
  }

  /// 读完、失败或页面离开时完成；读取进行中再次调用只等待同一次读取。
  Future<void> load() {
    if (!ref.mounted) return Future.value();
    if (_done case final done? when state.loading) return done.future;
    final done = _done = Completer<void>();
    final library = ref.read(galleryLibraryProvider);
    final replacing = state.items.isNotEmpty;
    final fresh = <FileCatalogEntry>[];
    state = state.copyWith(loading: true, error: null);
    late final StreamSubscription<List<FileCatalogEntry>> read;
    bool current() => ref.mounted && identical(_read, read);
    void finish(GalleryState next) {
      _read = null;
      _done = null;
      state = next;
      done.complete();
    }

    read = library
        .readMedia(device.id)
        .listen(
          (batch) {
            if (!current()) return;
            fresh.addAll(batch);
            if (!replacing) {
              state = state.copyWith(items: List.unmodifiable(fresh));
            }
          },
          onError: (Object failure, StackTrace _) {
            if (!current()) return;
            finish(
              state.copyWith(
                loading: false,
                error: failureMessage(
                  failure,
                  fallback: l10n.coreGalleryReadFailed,
                ),
              ),
            );
          },
          onDone: () {
            if (!current()) return;
            finish(GalleryState(items: List.unmodifiable(fresh), loaded: true));
          },
          cancelOnError: true,
        );
    _read = read;
    return done.future;
  }
}

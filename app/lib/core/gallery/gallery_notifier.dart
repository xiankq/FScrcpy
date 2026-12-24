import 'dart:async';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/settings/app_text.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/gallery/gallery_history_notifier.dart';
import 'package:fscrcpy/core/gallery/models/gallery_state.dart';

import 'gallery_library_provider.dart';

export 'package:fscrcpy/core/gallery/models/gallery_state.dart';

part 'gallery_notifier.g.dart';

/// 一个相册页的照片和视频。首次读取边到边显示；已有内容时读完再整批替换，
/// 浏览中不会被半份结果打乱。读取失败保留已显示的内容。
/// 读取跟随设备连接：连接变化时停止旧连接上的读取，重新连上后自动再读一次。
@riverpod
class GalleryNotifier extends _$GalleryNotifier {
  StreamSubscription<List<FileCatalogEntry>>? _read;
  Completer<void>? _done;
  Timer? _publish;

  @override
  GalleryState build(DeviceSnapshot device, {required Object scope}) {
    ref.watch(galleryLibraryProvider);
    ref.listen(deviceReadinessProvider(device.id), (previous, next) {
      if (previous == next) return;
      final reading = _read != null;
      _stopRead();
      if (next.ready) {
        unawaited(load());
      } else if (reading) {
        state = state.copyWith(
          loading: false,
          error: AppText(
            'sysErrorPhoneDisconnected',
            (l10n) => l10n.sysErrorPhoneDisconnected,
          ),
        );
      }
    });
    ref.onDispose(_stopRead);
    final previous = ref.read(galleryHistoryProvider.notifier).read(device);
    return GalleryState(
      items: previous?.items ?? const [],
      loaded: previous?.loaded ?? false,
    );
  }

  /// 旧连接上的读取不再交付结果；等待它的调用随之结束。
  void _stopRead() {
    _publish?.cancel();
    _publish = null;
    unawaited(_read?.cancel());
    _read = null;
    final done = _done;
    _done = null;
    done?.complete();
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
      _publish?.cancel();
      _publish = null;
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
            if (replacing) return;
            // 首批直接显示，后续分片合并发布。完成和失败时立即交付余下内容。
            if (state.items.isEmpty) {
              state = state.copyWith(items: List.unmodifiable(fresh));
            } else {
              _publish ??= Timer(const Duration(milliseconds: 100), () {
                _publish = null;
                state = state.copyWith(items: List.unmodifiable(fresh));
              });
            }
          },
          onError: (Object failure, StackTrace _) {
            if (!current()) return;
            finish(
              state.copyWith(
                loading: false,
                items: replacing ? state.items : List.unmodifiable(fresh),
                error: failureText(
                  failure,
                  fallback: AppText(
                    'coreGalleryReadFailed',
                    (l10n) => l10n.coreGalleryReadFailed,
                  ),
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

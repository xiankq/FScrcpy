import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/settings/app_text.dart';

part 'gallery_state.freezed.dart';

/// 相册页看到的照片和视频；[loaded] 为真时 [items] 是一次完整读取的结果。
@freezed
abstract class GalleryState with _$GalleryState {
  const factory GalleryState({
    @Default([]) List<FileCatalogEntry> items,
    @Default(false) bool loading,
    @Default(false) bool loaded,
    AppText? error,
  }) = _GalleryState;
}

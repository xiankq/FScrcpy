import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';

part 'gallery_state.freezed.dart';

/// 相册页看到的照片和视频；[loaded] 为真时 [items] 是一次完整读取的结果。
@freezed
abstract class GalleryState with _$GalleryState {
  const factory GalleryState({
    @Default([]) List<FileCatalogEntry> items,
    @Default(false) bool loading,
    @Default(false) bool loaded,
    String? error,
  }) = _GalleryState;
}

import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';

/// 手机系统媒体库里的照片和视频。
abstract interface class GalleryLibrary {
  /// 按修改时间从新到旧分批返回；流正常结束表示已全部读完，没有批次即手机相册为空。
  /// 读取失败以错误结束，已发出的批次仍有效。取消订阅即停止读取。
  Stream<List<FileCatalogEntry>> readMedia(String deviceId);
}

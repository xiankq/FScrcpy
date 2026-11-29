import 'package:scrcpy_connect/core/control/models/video_session.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/files/file_paths.dart';
import 'package:scrcpy_connect/core/files/file_directories.dart';
import 'package:scrcpy_connect/core/files/incoming_shares.dart';
import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';
import 'package:scrcpy_connect/core/files/models/file_transfer_snapshot.dart';
import 'package:scrcpy_connect/core/media/video_sessions.dart';
import 'package:scrcpy_connect/styles/locale.dart';

/// 按路由参数解析并核验当前资源；标识只用于定位，不代表授权或信任。
class RouteResourceResolver {
  RouteResourceResolver({
    required this._readDevice,
    required this._readTransfer,
    required this._readSessions,
    required this._readDirectory,
    required this._readShare,
  });
  final Future<DeviceSnapshot> Function(String) _readDevice;
  final Future<FileTransferSnapshot> Function(String) _readTransfer;
  final Future<List<VideoSessionView>> Function(String) _readSessions;
  final Future<FileDirectorySnapshot> Function(FileDirectoryTarget)
  _readDirectory;
  final Future<IncomingShare?> Function(String) _readShare;
  Future<DeviceSnapshot> device(String id) async {
    if (id.isEmpty) {
      throw RequestFailure('missing_device', l10n.routerMissingDevice);
    }
    final device = await _readDevice(id);
    if (device.id != id) {
      throw RequestFailure('missing_device', l10n.routerDeviceRemoved);
    }
    return device;
  }

  Future<FileTransferSnapshot> transfer(String id) async {
    final task = await _readTransfer(id);
    if (task.id != id) {
      throw RequestFailure('missing_transfer', l10n.routerTransferMissing);
    }
    return task;
  }

  Future<VideoSessionView> session(String deviceId, String id) async {
    final matches = (await _readSessions(deviceId)).where(
      (view) =>
          view.sessionId == id &&
          view.deviceId == deviceId &&
          view.session.status != VideoSessionStatus.stopped,
    );
    if (matches.isEmpty) {
      throw RequestFailure('missing_session', l10n.routerSessionEnded);
    }
    return matches.first;
  }

  Future<FileCatalogEntry> file(String deviceId, String path) async {
    if (!path.startsWith('/') || path.contains('\u0000')) {
      throw RequestFailure('invalid_path', l10n.routerInvalidPath);
    }
    final separator = path.lastIndexOf('/');
    final parent = separator <= 0 ? '/' : path.substring(0, separator);
    final directory = await _readDirectory((deviceId: deviceId, path: parent));
    if (directory.deviceId != deviceId ||
        directory.path != FilePaths.remote(parent)) {
      throw RequestFailure('missing_file', l10n.routerFileUnverifiable);
    }
    final matches = directory.entries.where((file) => file.path == path);
    if (matches.isEmpty) {
      throw RequestFailure('missing_file', l10n.routerFileMissing);
    }
    return matches.first;
  }

  Future<IncomingShare> share(String id) async {
    final share = await _readShare(id);
    if (share == null || share.shareId != id) {
      throw RequestFailure('missing_share', l10n.routerShareMissing);
    }
    return share;
  }
}

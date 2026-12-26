import 'dart:convert';
import 'dart:typed_data';

import 'package:adb/adb.dart';
import 'package:path/path.dart' as p;
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/files/file_failure.dart';
import 'package:fscrcpy/core/files/file_paths.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/files/models/file_kind.dart';
import 'package:fscrcpy/core/gallery/gallery_library.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

/// 通过 `content query` 读取手机 MediaStore 的照片和视频，一次查询按输出分批返回。
///
/// MediaStore 已按修改时间排好序，所以不遍历目录。`content` 在 Android 11 起拒绝
/// `--sort` 里的 LIMIT，`--extra` 也写不出带冒号的 query-arg 键，因此不分页查询，
/// 而是边收输出边发批次。
final class MediaStoreGallery implements GalleryLibrary {
  MediaStoreGallery(this.requireConnection);
  final DeviceConnection Function(String) requireConnection;

  /// `_data` 放最后：路径里可能有逗号、空格甚至换行，前面的列都是固定格式。
  static const command =
      'content query --uri content://media/external/file'
      ' --projection _id:date_modified:mime_type:media_type:_size:duration:_data'
      " --where 'media_type IN (1,3)'"
      " --sort 'date_modified DESC, _id DESC'";

  @override
  Stream<List<FileCatalogEntry>> readMedia(String deviceId) async* {
    final connection = requireConnection(deviceId);
    final cancellation = AdbCancellation();
    final rows = _MediaStoreRows();
    var finished = false;
    try {
      await for (final event in connection.client.shell(
        connection.device,
        command,
        timeout: const Duration(minutes: 2),
        cancellation: cancellation,
      )) {
        if (finished) {
          throw RequestFailure('invalid_data', l10n.coreGalleryDataAfterEnd);
        }
        switch (event.channel) {
          case AdbShellChannel.stdout:
            final batch = rows.add(event.bytes);
            if (batch.isNotEmpty) yield batch;
          case AdbShellChannel.stderr:
            rows.addError(event.bytes);
          case AdbShellChannel.exit:
            if (event.exitCode case final code? when code != 0) {
              throw _MediaStoreRows.unavailable;
            }
            finished = true;
        }
      }
      if (!finished) {
        throw RequestFailure('result_unknown', l10n.coreGalleryReadInterrupted);
      }
      final last = rows.close();
      if (last.isNotEmpty) yield last;
    } finally {
      if (!finished) cancellation.cancel();
    }
  }
}

/// 解析 `content query` 的 `Row: N key=value, ...` 输出。
///
/// 旧版 shell 把错误输出混进 stdout，所以 stdout 里也识别 provider 的错误行。
final class _MediaStoreRows {
  static final unavailable = RequestFailure(
    'media_store_unavailable',
    l10n.coreGalleryNoMedia,
  );
  static final _row = RegExp(
    r'^Row: \d+ _id=\d+, date_modified=(-?\d+|NULL), mime_type=(.*?), '
    r'media_type=(\d+), _size=(\d+|NULL), duration=(\d+|NULL), _data=(.*)$',
  );
  static final _exception = RegExp(r'^[\w.$]+(Exception|Error)(:|$)');

  final _line = BytesBuilder(copy: false);
  final _paths = <String>{};
  RegExpMatch? _pending;
  String? _pendingPath;

  List<FileCatalogEntry> add(Uint8List bytes) {
    final out = <FileCatalogEntry>[];
    var start = 0;
    for (var i = 0; i < bytes.length; i++) {
      if (bytes[i] != 0x0a) continue;
      _line.add(Uint8List.sublistView(bytes, start, i));
      start = i + 1;
      _readLine(utf8.decode(_line.takeBytes(), allowMalformed: true), out);
    }
    if (start < bytes.length) _line.add(Uint8List.sublistView(bytes, start));
    return out;
  }

  void addError(Uint8List bytes) {
    final text = utf8.decode(bytes, allowMalformed: true);
    if (text.split('\n').any(_isError)) throw unavailable;
  }

  List<FileCatalogEntry> close() {
    final out = <FileCatalogEntry>[];
    if (_line.isNotEmpty) {
      _readLine(utf8.decode(_line.takeBytes(), allowMalformed: true), out);
    }
    _finish(out);
    return out;
  }

  static bool _isError(String line) =>
      line.startsWith('Error while accessing provider') ||
      line.startsWith('[ERROR]') ||
      _exception.hasMatch(line);

  void _readLine(String line, List<FileCatalogEntry> out) {
    if (line.endsWith('\r')) line = line.substring(0, line.length - 1);
    if (line.startsWith('Row: ')) {
      _finish(out);
      _pending = _row.firstMatch(line);
      _pendingPath = _pending?.group(6);
    } else if (_isError(line)) {
      throw unavailable;
    } else if (_pendingPath case final path?) {
      // 文件名里的换行会把一行拆开；后续不是新行的内容都属于上一行的路径。
      _pendingPath = '$path\n$line';
    }
  }

  void _finish(List<FileCatalogEntry> out) {
    final match = _pending, raw = _pendingPath;
    _pending = _pendingPath = null;
    if (match == null || raw == null) return;
    final String path;
    try {
      path = FilePaths.remote(
        raw.startsWith('/storage/emulated/0/')
            ? '/sdcard/${raw.substring('/storage/emulated/0/'.length)}'
            : raw,
      );
    } on FileFailure {
      return;
    }
    if (!_paths.add(path)) return;
    final modified = int.tryParse(match.group(1)!);
    final video = match.group(3) == '3';
    final reported = match.group(2)!;
    final mime = reported.startsWith(video ? 'video/' : 'image/')
        ? reported
        : switch (FileKind.mimeForPath(path)) {
            final guessed
                when guessed.startsWith(video ? 'video/' : 'image/') =>
              guessed,
            _ => video ? 'video/*' : 'image/*',
          };
    out.add(
      FileCatalogEntry(
        name: p.posix.basename(path),
        path: path,
        size: int.tryParse(match.group(4)!),
        modified: modified != null && modified > 0 ? modified : null,
        modifiedSeconds: modified != null && modified > 0 ? modified : 0,
        mime: mime,
        durationMs: video ? int.tryParse(match.group(5)!) : null,
        selectable: true,
      ),
    );
  }
}

import 'dart:convert';
import 'dart:typed_data';

import 'package:adb/adb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/gallery/media_store_gallery.dart';

void main() {
  test('一条 content query 读出 MediaStore 的照片和视频，不遍历目录', () async {
    final adb = _Shell([
      _out(
        'Row: 0 _id=12, date_modified=1794639570, mime_type=image/jpeg, '
        'media_type=1, _size=1329834, duration=NULL, '
        '_data=/storage/emulated/0/DCIM/Camera/IMG_1.jpg\n'
        'Row: 1 _id=9, date_modified=1794600000, mime_type=video/mp4, '
        'media_type=3, _size=NULL, duration=12500, '
        '_data=/storage/1234-ABCD/Movies/clip.mp4\n',
      ),
      _exit(0),
    ]);

    final items = await _read(adb);

    expect(adb.commands, [MediaStoreGallery.command]);
    expect(adb.commands.single, contains('content://media/external/file'));
    expect(items.map((item) => (item.path, item.mime, item.size)), [
      ('/sdcard/DCIM/Camera/IMG_1.jpg', 'image/jpeg', 1329834),
      ('/storage/1234-ABCD/Movies/clip.mp4', 'video/mp4', null),
    ]);
    expect(items.first.name, 'IMG_1.jpg');
    expect(items.first.modified, 1794639570);
    expect(items.first.durationMs, isNull);
    expect(items.last.durationMs, 12500);
  });

  test('路径里的逗号、等号、换行和跨数据块的中文都按原样保留', () async {
    const text =
        'Row: 0 _id=1, date_modified=1, mime_type=image/png, media_type=1, '
        '_size=8, duration=NULL, _data=/storage/emulated/0/Pictures/a, _size=2 b=c\n'
        'line two 照片.png\n'
        'Row: 1 _id=2, date_modified=NULL, mime_type=NULL, media_type=3, '
        '_size=4, duration=NULL, _data=/storage/emulated/0/DCIM/old.3gp\n';
    final row = utf8.encode(text);
    // 在「照」字的 UTF-8 字节中间切开。
    final split = utf8.encode(text.substring(0, text.indexOf('照'))).length + 1;
    final adb = _Shell([
      _bytes(row.sublist(0, split)),
      _bytes(row.sublist(split)),
      _exit(0),
    ]);

    final items = await _read(adb);

    expect(items.map((item) => item.path), [
      '/sdcard/Pictures/a, _size=2 b=c\nline two 照片.png',
      '/sdcard/DCIM/old.3gp',
    ]);
    expect(items.last.modified, isNull, reason: '没有修改时间时归入「日期未知」');
    expect(items.last.mime, startsWith('video/'), reason: '缺少 MIME 时按媒体类型判断');
  });

  test('媒体库为空时正常结束且没有批次', () async {
    final adb = _Shell([_out('No result found.\n'), _exit(0)]);

    expect(await _read(adb), isEmpty);
  });

  test('provider 报错时以失败结束，不当作空相册', () async {
    for (final events in [
      [
        _err(
          'Error while accessing provider:media\n'
          'java.lang.SecurityException: Permission Denial\n',
        ),
        _exit(0),
      ],
      // 旧版 shell 把 stderr 混进 stdout。
      [
        _out(
          'Error while accessing provider:media\n'
          'java.lang.IllegalArgumentException: Invalid column\n',
        ),
        _exit(0),
      ],
      [_exit(255)],
      [_out('Row: 0 _id=1, date_modified=1, mime_type=image/png, ')],
    ]) {
      await expectLater(_read(_Shell(events)), throwsA(isA<RequestFailure>()));
    }
  });

  test('取消订阅时撤销设备上的查询', () async {
    final adb = _Shell([
      _out(
        'Row: 0 _id=1, date_modified=1, mime_type=image/png, media_type=1, '
        '_size=8, duration=NULL, _data=/sdcard/a.png\n'
        'Row: 1 _id=2, date_modified=1, mime_type=image/png, media_type=1, '
        '_size=8, duration=NULL, _data=/sdcard/b.png\n',
      ),
      _out('Row: 2 _id=3'),
    ]);
    final gallery = MediaStoreGallery((_) => _connection(adb));

    final first = await gallery.readMedia('phone').first;

    expect(first.single.path, '/sdcard/a.png');
    expect(adb.cancellation!.isCancelled, isTrue);
  });
}

Future<List<FileCatalogEntry>> _read(_Shell adb) async => [
  for (final batch in await MediaStoreGallery(
    (_) => _connection(adb),
  ).readMedia('phone').toList())
    ...batch,
];

DeviceConnection _connection(AdbClient client) => DeviceConnection(
  client: client,
  device: const AdbDevice(id: 'connection', serial: 'phone', state: 'device'),
);

AdbShellEvent _bytes(List<int> bytes) =>
    AdbShellEvent(.stdout, Uint8List.fromList(bytes));
AdbShellEvent _out(String text) => _bytes(utf8.encode(text));
AdbShellEvent _err(String text) =>
    AdbShellEvent(.stderr, Uint8List.fromList(utf8.encode(text)));
AdbShellEvent _exit(int code) =>
    AdbShellEvent(.exit, Uint8List(0), exitCode: code);

class _Shell implements AdbClient {
  _Shell(this.events);
  final List<AdbShellEvent> events;
  final commands = <String>[];
  AdbCancellation? cancellation;

  @override
  Stream<AdbShellEvent> shell(
    AdbDevice device,
    String command, {
    Duration timeout = const Duration(minutes: 5),
    AdbCancellation? cancellation,
  }) async* {
    commands.add(command);
    this.cancellation = cancellation;
    for (final event in events) {
      yield event;
    }
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

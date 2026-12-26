import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/platform/desktop_drag_out.dart';

import 'desktop_channel_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.fscrcpy.app/desktop_drag_out');
  final skip = DesktopDragOut.supported ? false : '仅 macOS 支持拖出';

  Future<List<String>> start(String id, {bool? started, Object? error}) async {
    final written = <String>[];
    messenger.setMockMethodCallHandler(
      channel,
      started == null ? null : (_) async => started,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await DesktopDragOut.start(
      window: 0,
      id: id,
      name: 'a.txt',
      directory: false,
      write: (path) async {
        written.add(path);
        if (error != null) throw error;
      },
    );
    return written;
  }

  test('目标应用在拖放结束后才来取文件时仍能写入', () async {
    final written = await start('a', started: true);

    await callFromRunner(channel, 'end', {'id': 'a', 'accepted': true});
    await callFromRunner(channel, 'write', {'id': 'a', 'path': '/out/a.txt'});

    expect(written, ['/out/a.txt']);
  }, skip: skip);

  test('写入失败时运行器收到错误', () async {
    await start('a', started: true, error: StateError('手机已断开'));

    await expectLater(
      callFromRunner(channel, 'write', {'id': 'a', 'path': '/out/a.txt'}),
      throwsA(
        isA<PlatformException>().having(
          (error) => error.message,
          'message',
          contains('手机已断开'),
        ),
      ),
    );
  }, skip: skip);

  test('没有开始或没有被接收的拖放不会再写文件', () async {
    final missing = await start('missing');
    final late = await start('late', started: false);
    final refused = await start('refused', started: true);
    await callFromRunner(channel, 'end', {'id': 'refused', 'accepted': false});

    for (final id in ['missing', 'late', 'refused']) {
      await expectLater(
        callFromRunner(channel, 'write', {'id': id, 'path': '/out/$id'}),
        throwsA(isA<PlatformException>()),
      );
    }
    expect([...missing, ...late, ...refused], isEmpty);
  }, skip: skip);
}

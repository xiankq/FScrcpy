import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/platform/desktop_drop.dart';

import 'desktop_channel_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.fscrcpy.app/desktop_drop');

  test('运行器没有拖放通道时登记窗口不报错，其他错误照常抛出', () async {
    await DesktopDrop.register(42);

    messenger.setMockMethodCallHandler(
      channel,
      (_) async => throw PlatformException(code: 'register_failed'),
    );
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    await expectLater(
      DesktopDrop.register(42),
      throwsA(isA<PlatformException>()),
    );
  });

  test('拖放事件按窗口转交，悬停的答复回到系统', () async {
    final events = <Object>[];
    DesktopDrop.listen(
      over: (window, position) {
        events.add(('over', window, position));
        return window == 7;
      },
      leave: (window) => events.add(('leave', window)),
      drop: (window, position, paths) =>
          events.add(('drop', window, position, paths.join('|'))),
    );
    addTearDown(() => channel.setMethodCallHandler(null));

    final refused = await callFromRunner(channel, 'over', {
      'window': 0,
      'x': 12.5,
      'y': 30.0,
    });
    final accepted = await callFromRunner(channel, 'over', {
      'window': 7,
      'x': 1.0,
      'y': 2.0,
    });
    await callFromRunner(channel, 'leave', {'window': 0});
    await callFromRunner(channel, 'drop', {
      'window': 7,
      'x': 3.0,
      'y': 4.0,
      'paths': ['/a b.txt', '/相册'],
    });

    expect(refused, isFalse);
    expect(accepted, isTrue);
    expect(events, [
      ('over', 0, const Offset(12.5, 30)),
      ('over', 7, const Offset(1, 2)),
      ('leave', 0),
      ('drop', 7, const Offset(3, 4), '/a b.txt|/相册'),
    ]);
  });
}

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/platform/desktop_tray.dart';

import 'desktop_channel_harness.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('com.fscrcpy.app/desktop_tray');

  test('没有托盘的桌面上更新菜单不报错', () async {
    await DesktopTray.update([(title: 'Pixel', items: const [])]);
  });

  test('更新时把设备分组交给运行器，选中的条目按标识回到应用', () async {
    final calls = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return null;
    });
    final selected = <String>[];
    DesktopTray.listen(selected.add);
    addTearDown(() {
      messenger.setMockMethodCallHandler(channel, null);
      channel.setMethodCallHandler(null);
    });

    await DesktopTray.update([
      (
        title: 'Pixel',
        items: [(id: 'pixel/open', title: '打开'), (id: '', title: '-')],
      ),
    ]);
    await callFromRunner(channel, 'select', {'id': 'pixel/open'});

    expect(calls.first.method, 'update');
    expect(calls.first.arguments, {
      'groups': [
        {
          'title': 'Pixel',
          'items': [
            {'id': 'pixel/open', 'title': '打开'},
            {'id': '', 'title': '-'},
          ],
        },
      ],
    });
    expect(selected, ['pixel/open']);
  });
}

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/control/remote_display_settings.dart';
import 'package:fscrcpy/core/control/session_shell.dart';
import 'package:fscrcpy/core/control/virtual_display_policy.dart';
import 'package:fscrcpy/core/devices/models/remote_display.dart';
import 'package:fscrcpy/core/devices/remote_display_parser.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preference_codec.dart';

void main() {
  test('按编号区分同名屏幕，内置屏、其他虚拟屏和未知屏幕均不能预览', () {
    final items = parseRemoteDisplays('''
[server] List of displays:
    --display-id=0    (1080x2400 420dpi, internal, "Built-in Screen")
    --display-id=1    (1920x1080, external, "Room, "A"")
    --display-id=10    (1280x720 240dpi, wifi, "Room, "A"")
    --display-id=12    (1024x768, virtual, "FS-test")
    --display-id=13    (display info unavailable)
    --display-id=14    (800x600, "Panel")
''');
    expect(items.where((item) => item.canPreview).map((item) => item.id), [
      1,
      10,
    ]);
    expect(items[1].name, 'Room, "A"');
    expect(items[1].density, isNull);
    expect(items[2].density, 240);
    expect(items[4].width, isNull);
    expect(
      DisplayDestination.preview(items[1], 'a'),
      isNot(DisplayDestination.preview(items[2], 'a')),
    );
    expect(
      DisplayDestination.preview(items[1], 'a'),
      isNot(DisplayDestination.preview(items[1], 'b')),
    );
    expect(
      SessionShell.hasDisplay('  Display 0:\n  Display 10:\n', 1),
      isFalse,
    );
    expect(SessionShell.hasDisplay('  Display 10:\n', 10), isTrue);
  });
  test('空清单和损坏或重复的清单有不同结果', () {
    expect(parseRemoteDisplays('List of displays:\n  (none)'), isEmpty);
    for (final data in [
      '',
      '--display-id=1 (0x30)',
      '--display-id=1 (10x10)\n--display-id=1 (20x20)',
    ]) {
      expect(
        () => parseRemoteDisplays('List of displays:\n$data'),
        throwsFormatException,
      );
    }
  });
  test('只接受当前显示器上可见、唯一且顶部包名相符的任务', () {
    const root = 'RootTask id=41 bounds=[0,0][600,1200] displayId=1 userId=0';
    const child =
        '  taskId=41: com.android.settings/.Settings userId=0 visible=true topActivity=ComponentInfo{com.android.settings/.Settings}';
    int? observed(String value) => SessionShell.uniqueTask(
      value,
      'com.android.settings',
      1,
      visible: true,
    );
    const output = '$root\n$child';
    expect(observed(output), 41);
    expect(
      observed(output.replaceFirst('displayId=1', 'displayId=10')),
      isNull,
    );
    expect(
      observed(output.replaceFirst('visible=true', 'visible=false')),
      isNull,
    );
    expect(
      observed(
        output.replaceFirst(
          '{com.android.settings/',
          '{com.android.settings2/',
        ),
      ),
      isNull,
    );
    expect(observed('$output\n$child'), isNull);
    expect(
      observed('$output\n${output.replaceFirst('id=41', 'id=42')}'),
      isNull,
    );
    expect(
      SessionShell.uniqueTask(
        output.replaceFirst('visible=true', 'visible=false'),
        'com.android.settings',
        1,
      ),
      41,
    );
  });
  test('视口按实际像素取偶数，同一画质上限去重，整机原始模式不写分辨率', () {
    final pixels = RemoteDisplaySettings.windowPixels(
      const Size(405, 720) * 2,
    )!;
    expect(pixels, (width: 810, height: 1440));
    expect(
      VirtualDisplayPolicy.fit(pixels, 1280),
      VirtualDisplayPolicy.fit((width: 1080, height: 1920), 1280),
    );
    expect(RemoteDisplaySettings.windowPixels(const Size(90, 160)), (
      width: 320,
      height: 568,
    ));
    expect(RemoteDisplaySettings.windowPixels(const Size(10000, 5000)), (
      width: 4096,
      height: 2048,
    ));
    expect(RemoteDisplaySettings.windowPixels(Size.zero), isNull);
    expect(
      const RemoteDisplaySettings(DevicePreferences())
          .dimensions(const Size(400, 800)),
      isNull,
    );
  });
  test('已保存的固定和自定义比例优先于旧窗口像素开关', () {
    for (final ratio in ScreenAspectRatio.values) {
      final settings = RemoteDisplaySettings(
        DevicePreferences(remoteAspectRatio: ratio, fitWindowPixels: true),
      );
      expect(
        settings.usesWindowPixels,
        ratio == ScreenAspectRatio.automatic ||
            ratio == ScreenAspectRatio.original,
      );
    }
  });
  test('窗口偏好按设备保存，旧配置沿用默认值', () {
    const original = DevicePreferences(fitWindowPixels: true, windowIme: true);
    final patch = PreferenceCodec.decodeChanges({
      'deviceSettings': {
        '0123456789abcdef0123456789abcdef': PreferenceCodec.encodeDevice(
          original,
        ),
      },
    });
    expect(patch.deviceSettings!['0123456789abcdef0123456789abcdef'], original);
    expect(
      original.merge(const DevicePreferences(windowIme: false)).fitWindowPixels,
      isTrue,
    );
    expect(PreferenceCodec.decodeDevice({}).fitWindowPixels, isNull);
  });
}

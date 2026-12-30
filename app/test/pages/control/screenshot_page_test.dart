import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/media/video_screenshots.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/pages/control/remote_presentation.dart';
import 'package:fscrcpy/pages/control/widgets/remote_notices.dart';
import 'package:fscrcpy/pages/control/screenshot/save_screenshot.dart';
import 'package:fscrcpy/pages/control/screenshot/screenshot_page.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/fixed_state.dart';

void main() {
  testWidgets('桌面截图直接保存，只有点复制才读取已保存的文件写入剪贴板', (tester) async {
    final notices = RemoteNotices(
      presentation: RemotePresentation(),
      isVisible: () => true,
    );
    addTearDown(notices.dispose);
    final directory = Directory.systemTemp.createTempSync(
      'fscrcpy-screenshot-',
    );
    addTearDown(() => directory.deleteSync(recursive: true));
    final image = File('../designs/assets/android-settings-api36.png').absolute;
    await tester.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: notices.messengerKey,
        theme: ConnectTokens.theme(Brightness.light),
        home: const Scaffold(),
      ),
    );
    final copied = <String>[];
    final page = tester.element(find.byType(Scaffold));
    final copyLabel = MaterialLocalizations.of(page).copyButtonLabel;
    await tester.runAsync(
      () => saveScreenshot(
        page,
        VideoScreenshot(
          deviceId: 'phone',
          sessionId: 'screen',
          generation: 1,
          localPath: image.path,
          width: 96,
          height: 96,
          scaled: false,
          paused: false,
        ),
        deviceId: 'phone',
        notices: notices,
        directory: directory.path,
        copyImage: (path) async {
          copied.add(path);
          return true;
        },
      ),
    );
    await tester.pumpAndSettle();
    final saved = directory.listSync().single as File;
    expect(saved.readAsBytesSync(), image.readAsBytesSync());
    expect(copied, isEmpty);
    expect(find.text('查看').hitTestable(), findsOneWidget);
    await tester.tap(find.text(copyLabel));
    await tester.pumpAndSettle();
    expect(copied, [saved.path]);
  }, skip: Platform.isAndroid || Platform.isIOS);

  testWidgets('矮窗口内截图预览按视口限制高度，底部操作仍可滚到', (tester) async {
    tester.view
      ..devicePixelRatio = 1
      ..physicalSize = const Size(360, 320);
    addTearDown(tester.view.reset);
    final image = File('../designs/assets/sample-lake.jpg').absolute;
    await tester.runAsync(() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [recoveryStateProvider.overrideWith(FixedRecovery.new)],
          child: MaterialApp(
            theme: ConnectTokens.theme(Brightness.light),
            home: ScreenshotPage(
              device: const DeviceSnapshot(id: 'phone', name: '测试手机'),
              capture: VideoScreenshot(
                sessionId: 'screen',
                deviceId: 'phone',
                generation: 1,
                localPath: image.path,
                width: 640,
                height: 4096,
                scaled: false,
                paused: false,
              ),
            ),
          ),
        ),
      );
      final clock = Stopwatch()..start();
      while (find.byType(Image).evaluate().isEmpty &&
          clock.elapsed < const Duration(seconds: 3)) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await tester.pump();
      }
    });
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(Image)).height, lessThan(160));
    final scrollable = find.byType(Scrollable);
    expect(
      tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
      lessThan(320),
    );
    await tester.scrollUntilVisible(find.text('保存到系统位置'), 120);
    expect(find.text('保存到系统位置').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

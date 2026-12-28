import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/models/device_app.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/pages/devices/workspace/widgets/running_apps.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';

void main() {
  // 防回归：定时刷新捕获了首次构建时「读取中」的结果，之后每 10 秒都被当作仍在读取而跳过，
  // 工作台的「正在运行」从此不再更新，断线重连后重新挂载也一样。
  testWidgets('工作台按行列出正在运行的应用，在线时每 10 秒刷新', (tester) async {
    var reads = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          for (final package in ['one', 'two'])
            deviceAppIconProvider((
              deviceId: 'pixel',
              packageName: package,
              userId: null,
            )).overrideWith((_) async => throw StateError('missing icon')),
          runningDeviceAppsProvider('pixel').overrideWith((_) async {
            reads++;
            return const RunningDeviceApps(
              deviceId: 'pixel',
              apps: [
                DeviceApp(packageName: 'one', name: 'Photos'),
                DeviceApp(packageName: 'two', name: 'Calendar'),
              ],
              userId: 0,
            );
          }),
        ],
        child: MaterialApp(
          supportedLocales: appSupportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          theme: ConnectTokens.theme(Brightness.light),
          home: const Scaffold(
            body: Column(
              children: [
                RunningApps(
                  device: DeviceSnapshot(
                    id: 'pixel',
                    name: 'Pixel 8',
                    status: .connected,
                    transport: .tls,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(reads, 1);
    await tester.pumpAndSettle();
    final first = tester.getRect(find.text('Photos'));
    final second = tester.getRect(find.text('Calendar'));
    expect(second.left, first.left);
    expect(second.top, greaterThan(first.bottom));
    expect(find.text('全部应用'), findsOneWidget);

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(reads, 2);

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(reads, 3);
  });
}

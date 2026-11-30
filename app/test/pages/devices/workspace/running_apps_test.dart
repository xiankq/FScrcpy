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
  testWidgets('工作台在线时每 10 秒重新读取正在运行的应用', (tester) async {
    var reads = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          runningDeviceAppsProvider('pixel').overrideWith((_) async {
            reads++;
            return const RunningDeviceApps(
              deviceId: 'pixel',
              apps: [],
              userId: 0,
            );
          }),
        ],
        child: MaterialApp(
          supportedLocales: appSupportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          theme: ConnectTokens.theme(Brightness.light),
          home: const Scaffold(
            body: CustomScrollView(
              slivers: [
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

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(reads, 2);

    await tester.pump(const Duration(seconds: 10));
    await tester.pump();
    expect(reads, 3);
  });
}

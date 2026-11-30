import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_list_state.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/pages/route_error/removed_device_page.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';

import '../../support/fixed_state.dart';

const _phone = DeviceSnapshot(id: 'pixel', name: 'Pixel 8', status: .connected);

void main() {
  // 防回归：设备在另一个页面或窗口被移除后，工作台、详情等页面仍显示旧快照和可点的按钮，
  // 点了只会报「记录不存在」。
  testWidgets('页面打开期间设备被移除时改为说明已移除并提供返回设备列表', (tester) async {
    final devices = _Devices(const [_phone]);
    await _show(tester, devices);
    expect(find.text('工作台内容'), findsOneWidget);

    devices.set(DeviceListState());
    await tester.pump();
    expect(find.text('工作台内容'), findsOneWidget);

    devices.set(DeviceListState(loading: false));
    await tester.pump();
    expect(find.text('工作台内容'), findsNothing);
    expect(find.text('这台设备已移除'), findsWidgets);
    expect(find.text('返回设备列表'), findsOneWidget);
  });

  testWidgets('列表还没包含刚打开的设备时保持原页面', (tester) async {
    await _show(tester, _Devices(const []));
    expect(find.text('工作台内容'), findsOneWidget);
  });
}

Future<void> _show(WidgetTester tester, _Devices devices) => tester.pumpWidget(
  ProviderScope(
    overrides: [
      deviceListProvider.overrideWith(() => devices),
      recoveryStateProvider.overrideWith(FixedRecovery.new),
    ],
    child: MaterialApp(
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      theme: ConnectTokens.theme(Brightness.light),
      home: const RemovedDeviceGuard(deviceId: 'pixel', child: Text('工作台内容')),
    ),
  ),
);

class _Devices extends DeviceListNotifier {
  _Devices(this.initial);
  final List<DeviceSnapshot> initial;

  @override
  DeviceListState build() => DeviceListState(devices: initial, loading: false);

  void set(DeviceListState next) => state = next;

  @override
  Future<void> refresh() async {}
}

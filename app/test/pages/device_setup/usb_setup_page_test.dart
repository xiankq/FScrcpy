import 'dart:async';

import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';

import 'package:fscrcpy/pages/device_setup/connection/connection_help_page.dart';
import 'package:fscrcpy/pages/device_setup/connection/models/add_device_mode.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/device_management.dart';
import 'package:fscrcpy/core/devices/device_setup.dart';
import 'package:fscrcpy/core/identity/models/setup_identity.dart';
import 'package:fscrcpy/pages/device_setup/usb/usb_setup_page.dart';
import 'package:fscrcpy/styles/theme.dart';

import '../../support/fixed_state.dart';

void main() {
  for (final mode in [
    AddDeviceMode.usb,
    AddDeviceMode.pairing,
    AddDeviceMode.qr,
  ]) {
    testWidgets('连接帮助按当前方式给出步骤 $mode', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [recoveryStateProvider.overrideWith(FixedRecovery.new)],
          child: MaterialApp(
            theme: ConnectTokens.theme(Brightness.light),
            home: ConnectionHelpPage(mode: mode, legacyTcp: false),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final usb = mode == AddDeviceMode.usb;
      expect(find.text('打开 USB 调试'), usb ? findsOneWidget : findsNothing);
      expect(find.textContaining('插好数据线'), usb ? findsOneWidget : findsNothing);
      expect(
        find.textContaining('使用二维码配对设备'),
        mode == AddDeviceMode.qr ? findsOneWidget : findsNothing,
      );
      expect(
        find.textContaining('使用配对码配对设备'),
        mode == AddDeviceMode.pairing ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('离页取消原能力拥有的 USB 尝试，迟到回执不再刷新状态', (tester) async {
    final setup = _Setup();
    final management = _Management();
    var refreshes = 0;
    final container = ProviderContainer(
      overrides: [
        deviceSetupProvider.overrideWithValue(setup),
        deviceManagementProvider.overrideWithValue(management),
        deviceListProvider.overrideWith(
          () => FixedDeviceList(onRefresh: () => refreshes++),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_page(container));
    await tester.pumpAndSettle();
    await tester.tap(find.text('检查连接'));
    await tester.pump();
    expect(setup.attempts, hasLength(1));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const SizedBox.shrink(),
      ),
    );
    await tester.pump();
    expect(management.cancelled, [setup.attempts.single.id]);
    setup.attempts.single.result.complete(
      const UsbSetupResult.selectionRequired([], message: 'retired'),
    );
    await tester.pump();
    expect(refreshes, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('手机弹出授权提示后卡片提示点允许，重新检查可立即重发', (tester) async {
    final setup = _Setup();
    final management = _Management();
    final container = ProviderContainer(
      overrides: [
        deviceSetupProvider.overrideWithValue(setup),
        deviceManagementProvider.overrideWithValue(management),
        deviceListProvider.overrideWith(FixedDeviceList.new),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_page(container));
    await tester.pumpAndSettle();
    await tester.tap(find.text('检查连接'));
    await tester.pump();
    setup.attempts.single.prompt!();
    await tester.pump();
    expect(find.text('请在手机上点「允许」'), findsOneWidget);
    await tester.tap(find.text('重新检查'));
    await tester.pump();
    expect(management.cancelled, [setup.attempts.first.id]);
    setup.attempts.first.result.completeError(StateError('cancelled'));
    await tester.pump();
    expect(setup.attempts, hasLength(2));
    setup.attempts.last.result.complete(
      const UsbSetupResult.selectionRequired([]),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('替换能力后由原能力取消尝试，旧回执不写入新的页面流程', (tester) async {
    final previous = _Setup();
    final previousManagement = _Management();
    var refreshes = 0;
    final deviceList = deviceListProvider.overrideWith(
      () => FixedDeviceList(onRefresh: () => refreshes++),
    );
    final container = ProviderContainer(
      overrides: [
        deviceSetupProvider.overrideWithValue(previous),
        deviceManagementProvider.overrideWithValue(previousManagement),
        deviceList,
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(_page(container));
    await tester.pumpAndSettle();
    await tester.tap(find.text('检查连接'));
    await tester.pump();
    final replacement = _Setup();
    final replacementManagement = _Management();
    container.updateOverrides([
      deviceSetupProvider.overrideWithValue(replacement),
      deviceManagementProvider.overrideWithValue(replacementManagement),
      deviceList,
    ]);
    await tester.pumpAndSettle();
    expect(previousManagement.cancelled, [previous.attempts.single.id]);
    expect(replacementManagement.cancelled, isEmpty);
    previous.attempts.single.result.complete(
      const UsbSetupResult.selectionRequired([], message: 'retired'),
    );
    await tester.pumpAndSettle();
    expect(find.text('retired'), findsNothing);
    expect(refreshes, 0);
    await tester.tap(find.text('检查连接'));
    await tester.pump();
    replacement.attempts.single.result.complete(
      const UsbSetupResult.selectionRequired([], message: 'current'),
    );
    await tester.pumpAndSettle();
    expect(find.text('current'), findsOneWidget);
    expect(refreshes, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

Widget _page(ProviderContainer container) => UncontrolledProviderScope(
  container: container,
  child: MaterialApp(
    theme: ConnectTokens.theme(Brightness.light),
    home: const Scaffold(
      body: CustomScrollView(slivers: [UsbSetupPage(embedded: true)]),
    ),
  ),
);

class _Setup implements DeviceSetup {
  final attempts =
      <
        ({String id, void Function()? prompt, Completer<UsbSetupResult> result})
      >[];
  @override
  Future<UsbSetupResult> connectUsb({
    String? deviceId,
    String? attemptId,
    String? serial,
    String? usbDeviceId,
    bool connect = false,
    SetupIdentity? identity,
    void Function()? onAuthorizationRequested,
  }) {
    final result = Completer<UsbSetupResult>();
    attempts.add((
      id: attemptId!,
      prompt: onAuthorizationRequested,
      result: result,
    ));
    return result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Management implements DeviceManagement {
  final cancelled = <String>[];
  @override
  Future<void> cancelConnectionAttempt(String id) async => cancelled.add(id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

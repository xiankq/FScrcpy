import 'dart:async';

import 'package:adb/adb.dart' show AdbCancellation;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/devices/device_inspection.dart';
import 'package:fscrcpy/core/devices/device_management.dart';
import 'package:fscrcpy/core/devices/models/device_battery.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_connection_control.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/models/device_app.dart';
import 'package:fscrcpy/core/devices/models/device_call.dart';
import 'package:fscrcpy/core/devices/models/device_list_state.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/media/audio_error_notifier.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/device_setup/connection/widgets/connection_attempt_status.dart';
import 'package:fscrcpy/pages/devices/devices_page.dart';
import 'package:fscrcpy/pages/devices/widgets/device_card.dart';
import 'package:fscrcpy/pages/devices/widgets/first_device_illustration.dart';
import 'package:fscrcpy/pages/devices/workspace/device_workspace_page.dart';
import 'package:fscrcpy/pages/session_pending/session_content.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/app_session_scope.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/desktop_window_frame.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';

import 'package:fscrcpy/styles/locale.dart';

import '../../support/fixed_state.dart';

const _phone = DeviceSnapshot(
  id: 'pixel',
  name: 'Pixel 8',
  androidVersion: '15',
  transport: .tls,
  status: .connected,
  battery: 78,
);
const _offline = DeviceSnapshot(
  id: 'redmi',
  name: 'Redmi Note 13',
  status: .offline,
  transport: .tls,
);
const _tablet = DeviceSnapshot(
  id: 'tablet',
  name: 'Galaxy Tab S9',
  model: 'SM-X710',
  status: .connected,
  transport: .usb,
);
const _failed = DeviceSnapshot(
  id: 'failed',
  name: 'Pixel 7a',
  status: .failed,
  transport: .tls,
);

void main() {
  testWidgets('USB 已识别但未授权时只提示在手机上允许调试', (tester) async {
    final phone = _tablet.copyWith(status: .unauthorized);
    await _show(
      tester,
      DeviceWorkspacePage(device: phone, manageButton: null),
      devices: [phone],
    );
    expect(find.textContaining('在 USB 调试提示中点「允许」'), findsOneWidget);
    expect(find.textContaining('换一根'), findsNothing);
  });

  testWidgets('应用启动时设备页的加载指示位于可用内容区中心', (tester) async {
    for (final (size, brightness, textScale) in [
      (const Size(390, 844), Brightness.light, 1.0),
      (const Size(320, 360), Brightness.dark, 2.0),
      (const Size(1200, 700), Brightness.dark, 1.0),
    ]) {
      await _show(
        tester,
        AppSessionScope(
          ready: false,
          failure: null,
          onRetry: () {},
          child: const AppSessionContent(
            title: '设备',
            root: true,
            child: DevicesPage(),
          ),
        ),
        size: size,
        brightness: brightness,
        textScale: textScale,
      );
      final loader = find.byType(ContentLoadingIndicator);
      final bounds = tester.getRect(
        find
            .ancestor(
              of: loader,
              matching: find.byWidgetPredicate(
                (widget) => widget is NotificationListener<ScrollNotification>,
              ),
            )
            .first,
      );
      final insets = PageChromePadding.of(tester.element(loader));
      expect(tester.getCenter(loader), insets.deflateRect(bounds).center);
      expect(find.text('设备'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('设备首次读取用列表骨架，已有设备刷新时行不移动', (tester) async {
    await _show(tester, const DevicesPage(), loading: true);
    await tester.pump(const Duration(milliseconds: 150));
    final skeleton = find.byType(SkeletonRows);
    expect(skeleton, findsOneWidget);
    expect(find.byType(EditableText), findsNothing);
    expect(find.byKey(const ValueKey('page-search-open')), findsOneWidget);
    expect(find.byType(ContentLoadingIndicator), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await _show(tester, const DevicesPage(), devices: [_offline]);
    final row = find.byType(DeviceCard);
    final beforeRefresh = tester.getRect(row);
    final container = ProviderScope.containerOf(tester.element(row));
    (container.read(deviceListProvider.notifier) as _Devices).startRefresh();
    await tester.pump();
    expect(tester.getRect(row), beforeRefresh);
    expect(find.byType(ContentLoadingIndicator), findsNothing);
  });

  testWidgets('设备列表按状态展示独立行尾动作，连接无需先打开菜单', (tester) async {
    final connections = _Connections();
    await _show(
      tester,
      const DevicesPage(),
      devices: [_phone, _offline, _tablet, _failed],
      connections: connections,
      management: _HangingManagement(),
    );
    expect(
      find.byWidgetPredicate(
        (widget) => widget is GlassActionIcon && widget.tooltip == '添加设备',
      ),
      findsOneWidget,
    );
    expect(find.text('打开屏幕'), findsNWidgets(2));
    expect(find.text('重试'), findsOneWidget);

    await tester.tap(find.text('连接'));
    await tester.pumpAndSettle();
    expect(connections.starts, [_offline.id]);
    await tester.longPress(find.text('Redmi Note 13'));
    await tester.pumpAndSettle();
    expect(find.text('连接配置'), findsOneWidget);
    expect(find.text('移除此设备'), findsOneWidget);
    await tester.tap(find.text('移除此设备'));
    await tester.pumpAndSettle();
    expect(find.text('取消').hitTestable(), findsOneWidget);
  });

  // 防回归：断网时旧连接收尾要等一阵，卡片按钮直接变灰、文字不变，用户不知道是否点上了。
  testWidgets('停止连接等待收尾时卡片按钮显示正在停止', (tester) async {
    final management = _HangingManagement();
    await _show(
      tester,
      const DevicesPage(),
      devices: [_offline.copyWith(autoReconnect: true)],
      management: management,
    );
    await tester.tap(find.text('停止自动重连'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('停止连接').last);
    await tester.pump();

    expect(management.stops, [_offline.id]);
    expect(find.text('正在停止…'), findsOneWidget);
    management.result.complete();
    await tester.pumpAndSettle();
    expect(find.text('正在停止…'), findsNothing);
  });

  // 防回归：用户在连接途中点「停止连接」后，原连接以「已取消」结束，又弹出一条错误横幅。
  testWidgets('用户停止后原连接以已取消结束，不弹出错误提示', (tester) async {
    await _show(
      tester,
      const DevicesPage(),
      devices: [_offline],
      connections: _Connections(
        failure: const RequestFailure('cancelled', '连接已取消。'),
      ),
    );
    await tester.tap(find.text('连接'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('页头搜索取得焦点，关闭后恢复标题、完整列表和同一滚动区', (tester) async {
    await _show(tester, const DevicesPage(), devices: [_phone, _offline]);
    final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
    expect(find.text('设备'), findsOneWidget);
    expect(find.byType(EditableText), findsNothing);

    await tester.tap(find.byKey(const ValueKey('page-search-open')));
    await tester.pumpAndSettle();
    final editor = find.byType(EditableText);
    expect(find.text('设备').hitTestable(), findsNothing);
    expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isTrue);
    await tester.enterText(editor, 'Redmi');
    await tester.pumpAndSettle();
    expect(find.byType(DeviceCard), findsOneWidget);
    expect(find.text('Redmi Note 13'), findsOneWidget);

    final semantics = tester.ensureSemantics();
    try {
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('关闭搜索'));
    } finally {
      semantics.dispose();
    }
    await tester.pumpAndSettle();
    expect(find.text('设备'), findsOneWidget);
    expect(find.byType(DeviceCard), findsNWidgets(2));
    expect(
      tester.state<ScrollableState>(find.byType(Scrollable).first),
      same(scroll),
    );

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyF);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(tester.widget<EditableText>(editor).focusNode.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(editor, findsNothing);
    expect(find.text('设备').hitTestable(), findsOneWidget);
  });

  testWidgets('首次添加在设备页显示完整靠近插画及通栏动作', (tester) async {
    await _show(tester, const DevicesPage());
    expect(find.byType(FirstDeviceIllustration), findsOneWidget);
    expect(find.text('添加第一台设备'), findsOneWidget);
    expect(find.textContaining('只授权可信设备'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, '添加设备'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.widgetWithText(AppBar, '设备'), findsOneWidget);
  });

  testWidgets('桌面页头在切换搜索时连续过渡并保留输入焦点', (tester) async {
    await _show(
      tester,
      const DesktopWindowInsets(
        left: 69,
        right: 0,
        top: 23,
        child: DevicesPage(),
      ),
      devices: [_phone],
      reducedMotion: false,
    );
    await tester.tap(find.byKey(const ValueKey('page-search-open')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 80));
    final finder = find.byType(EditableText);
    expect(find.text('设备'), findsOneWidget);
    final editor = tester.state<EditableTextState>(finder);
    await tester.pumpAndSettle();
    expect(find.text('设备').hitTestable(), findsNothing);
    expect(tester.state<EditableTextState>(finder), same(editor));
    expect(tester.widget<EditableText>(finder).focusNode.hasFocus, isTrue);

    // 收起弹簧落到终点后整层搜索玻璃移除，不残留在搜索按钮上。
    final semantics = tester.ensureSemantics();
    try {
      await tester.pump();
      await tester.tap(find.bySemanticsLabel('关闭搜索'));
    } finally {
      semantics.dispose();
    }
    await tester.pumpAndSettle();
    expect(find.byType(EditableText), findsNothing);
    expect(find.text('设备').hitTestable(), findsOneWidget);
    expect(
      find.byKey(const ValueKey('page-search-open')).hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('工作台读取当前连接的电量，并刷新实际充电状态', (tester) async {
    final phone = _phone.copyWith(
      connectionId: 'live',
      batteryUpdatedAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
    );
    final inspection = _BatteryInspection();
    await _show(
      tester,
      DeviceWorkspacePage(device: phone, manageButton: null),
      devices: [phone],
      inspection: inspection,
    );

    expect(find.text('100%'), findsOneWidget);
    expect(find.text('78%'), findsNothing);
    expect(find.byIcon(LucideIcons.batteryCharging), findsNothing);
    expect(inspection.connections, ['live']);

    inspection.response = 'USB powered: true\nstatus: 2\nlevel: 63\nscale: 100';
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('63%'), findsOneWidget);
    expect(find.byIcon(LucideIcons.batteryCharging), findsOneWidget);

    inspection.response = 'USB powered: true\nstatus: 4\nlevel: 64\nscale: 100';
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('64%'), findsOneWidget);
    expect(find.byIcon(LucideIcons.batteryCharging), findsNothing);

    inspection.failed = true;
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('64%'), findsNothing);
    expect(find.text('—'), findsNothing);

    inspection.failed = false;
    inspection.response = 'present: false\nstatus: 5\nlevel: 100\nscale: 100';
    await tester.pump(const Duration(seconds: 30));
    await tester.pumpAndSettle();
    expect(find.text('100%'), findsNothing);
    expect(find.text('—'), findsNothing);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(DeviceWorkspacePage)),
    );
    final devices = container.read(deviceListProvider.notifier) as _Devices;
    final readsBeforeDisconnect = inspection.connections.length;
    devices.setDevice(phone.copyWith(status: .offline, connectionId: null));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 30));
    expect(inspection.connections, hasLength(readsBeforeDisconnect));
    expect(find.text('—'), findsNothing);

    inspection.response = 'status: 3\nlevel: 25\nscale: 50';
    devices.setDevice(phone.copyWith(connectionId: 'new'));
    await tester.pumpAndSettle();
    expect(inspection.connections.last, 'new');
    expect(find.text('50%'), findsOneWidget);
    expect(find.byIcon(LucideIcons.batteryCharging), findsNothing);
  });

  testWidgets('常用只显示固定应用，离线和在线都不混入托盘最近项', (tester) async {
    for (final phone in [_phone, _offline]) {
      await _show(
        tester,
        DeviceWorkspacePage(device: phone, manageButton: null),
        devices: [phone],
        preferences: Preferences(
          deviceSettings: {
            phone.id: const DevicePreferences(
              favoriteApps: [
                (name: '我的笔记', packageName: 'org.test.notes', userId: null),
              ],
              recentApps: [
                (name: '最近打开', packageName: 'org.test.recent', userId: null),
              ],
            ),
          },
        ),
      );
      expect(find.text('我的笔记'), findsOneWidget);
      expect(find.text('最近打开'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    }
  });

  testWidgets('工作台空态可进入全部应用和常用应用选择', (tester) async {
    await _show(
      tester,
      DeviceWorkspacePage(
        device: _phone.copyWith(
          batteryUpdatedAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        ),
        onBack: () {},
        manageButton: GlassActionIcon(
          tooltip: '设备管理',
          onPressed: () {},
          icon: const Icon(Icons.settings_outlined),
        ),
      ),
    );
    for (final label in ['文件', '相册', '通知', '电话', '设备详情']) {
      expect(find.text(label), findsOneWidget);
    }
    expect(find.text('发送文件'), findsNothing);
    expect(find.byType(EditableText), findsNothing);
    expect(find.text('当前没有正在运行的应用'), findsOneWidget);
    expect(find.text('全部应用').hitTestable(), findsOneWidget);
    await tester.tap(find.text('添加常用应用'));
    await tester.pumpAndSettle();
    expect(find.text('选择常用应用'), findsOneWidget);
    expect(
      find.widgetWithText(FilledButton, '完成').hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('英文按钮较长时设备名不被拆字，按钮移到副标题下方', (tester) async {
    const device = DeviceSnapshot(
      id: 'xiaomi',
      name: '2201123C',
      status: .connected,
      transport: .tcp,
      address: '192.168.10.171',
      port: 5555,
    );
    for (final width in [330.0, 600.0]) {
      await _show(
        tester,
        const DevicesPage(),
        devices: [device],
        size: Size(width, 844),
        locale: const Locale('en'),
      );
      final paragraph = tester.renderObject<RenderParagraph>(
        find.text('2201123C'),
      );
      final line = paragraph.getFullHeightForCaret(
        const TextPosition(offset: 0),
      );
      expect(paragraph.size.height, lessThan(1.5 * line));
      final name = tester.getRect(find.text('2201123C'));
      final action = tester.getRect(find.text('Open screen'));
      if (width < 400) {
        expect(action.top, greaterThan(name.bottom));
      } else {
        expect(action.left, greaterThan(name.right));
      }
    }
  });

  // 防回归：等待自动重连的设备在列表里是「等待重连 / 停止自动重连」，工作台却只有「连接」。
  testWidgets('工作台上等待重连的设备提供停止连接，等待收尾时显示正在停止', (tester) async {
    final management = _HangingManagement();
    final waiting = _offline.copyWith(autoReconnect: true);
    await _show(
      tester,
      DeviceWorkspacePage(device: waiting, manageButton: null),
      devices: [waiting],
      management: management,
    );
    expect(find.text('连接'), findsNothing);
    // 等待重连按「连接中」显示转圈，不显示断开图标。
    expect(find.byIcon(LucideIcons.unplug), findsNothing);

    await tester.tap(find.text('停止自动重连'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('停止连接').last);
    await tester.pump();

    expect(management.stops, [waiting.id]);
    expect(find.text('正在停止…'), findsOneWidget);
    management.result.complete();
    await tester.pumpAndSettle();
  });

  // 防回归：工作台点「连接」失败时页面没有任何反应。
  testWidgets('工作台手动连接失败时提示原因', (tester) async {
    final connections = _Connections(
      failure: const RequestFailure('capture_cleanup_unverified', '未确认'),
    );
    await _show(
      tester,
      DeviceWorkspacePage(device: _offline, manageButton: null),
      devices: [_offline],
      connections: connections,
    );
    await tester.tap(find.text('连接'));
    await tester.pumpAndSettle();

    expect(connections.starts, [_offline.id]);
    expect(find.text('无法连接手机。请确认手机开着，再试一次。'), findsOneWidget);
    expect(find.text('连接'), findsOneWidget);
  });

  testWidgets('窄屏深色大字保留连接取消及工作台快捷入口', (tester) async {
    await _show(
      tester,
      DeviceWorkspacePage(
        device: _phone.copyWith(status: .connecting),
        onBack: () {},
        manageButton: null,
      ),
      size: const Size(300, 700),
      brightness: Brightness.dark,
      textScale: 2,
    );
    expect(find.text('取消连接').hitTestable(), findsOneWidget);
    expect(find.text('正在运行'), findsNothing);
    expect(find.text('添加常用应用'), findsNothing);
    final notices = find.text('通知');
    await Scrollable.ensureVisible(tester.element(notices), alignment: .5);
    await tester.pumpAndSettle();
    expect(notices.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('全屏连接等待保留设备、阶段和底部取消', (tester) async {
    var cancelled = false;
    await _show(
      tester,
      ConnectionAttemptStatus(
        busy: true,
        checking: false,
        cancelling: false,
        address: 'phone.local',
        paired: false,
        pairing: true,
        legacyTcp: false,
        onCancel: () => cancelled = true,
        onEdit: () {},
        onRetry: () {},
        onRecheck: () {},
      ),
    );
    final cancel = find.widgetWithText(OutlinedButton, '取消连接');
    expect(find.text('本机'), findsOneWidget);
    expect(find.text('手机'), findsOneWidget);
    expect(find.text('正在配对并查找手机的连接地址'), findsOneWidget);
    await tester.tap(cancel);
    expect(cancelled, isTrue);
  });
}

Future<void> _show(
  WidgetTester tester,
  Widget page, {
  List<DeviceSnapshot> devices = const [],
  _Connections? connections,
  Preferences? preferences,
  DeviceInspection? inspection,
  DeviceManagement? management,
  bool reducedMotion = true,
  bool loading = false,
  Size size = const Size(390, 844),
  Brightness brightness = Brightness.light,
  double textScale = 1,
  Locale? locale,
}) async {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        deviceListProvider.overrideWith(() => _Devices(devices, loading)),
        deviceConnectionsProvider.overrideWithValue(
          connections ?? _Connections(),
        ),
        if (inspection != null)
          deviceInspectionProvider.overrideWithValue(inspection),
        if (management != null)
          deviceManagementProvider.overrideWithValue(management),
        runtimeEventsProvider.overrideWithValue(const Stream.empty()),
        recoveryStateProvider.overrideWith(FixedRecovery.new),
        preferencesProvider.overrideWith(() => FixedPreferences(preferences)),
        audioErrorProvider.overrideWith(_Audio.new),
        deviceCallsSnapshotProvider(_phone.id).overrideWith(
          (_) async => const DeviceCallsSnapshot(deviceId: 'pixel'),
        ),
        runningDeviceAppsProvider(_phone.id).overrideWith(
          (_) async =>
              const RunningDeviceApps(deviceId: 'pixel', apps: [], userId: 0),
        ),
        installedDeviceAppsProvider(_phone.id)
            .overrideWith((_) async => const []),
      ],
      child: MaterialApp(
        locale: locale,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        theme: ConnectTokens.theme(brightness),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            padding: const EdgeInsets.only(top: 54, bottom: 34),
            viewPadding: const EdgeInsets.only(top: 54, bottom: 34),
            disableAnimations: reducedMotion,
            textScaler: TextScaler.linear(textScale),
          ),
          child: child!,
        ),
        home: page,
      ),
    ),
  );
  if (reducedMotion) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
}

class _Devices extends DeviceListNotifier {
  _Devices(this.devices, this.loading);

  final List<DeviceSnapshot> devices;
  final bool loading;

  @override
  DeviceListState build() =>
      DeviceListState(devices: devices, loading: loading);

  void startRefresh() => state = state.copyWith(loading: true);

  void setDevice(DeviceSnapshot device) =>
      state = state.copyWith(devices: [device]);

  @override
  Future<void> refresh() async {}
}

class _Connections implements DeviceConnectionControl {
  _Connections({this.failure});
  final Object? failure;
  final starts = <String>[];

  @override
  Future<DeviceConnectionReceipt> connectDevice(
    String deviceId, {
    String? attemptId,
    ConnectionCandidateSource candidateSource = .saved,
    AdbCancellation? cancellation,
  }) async {
    starts.add(deviceId);
    if (failure case final error?) throw error;
    return DeviceConnectionReceipt(
      device: _offline.copyWith(status: .connected),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _HangingManagement implements DeviceManagement {
  final stops = <String>[];
  final result = Completer<void>();
  @override
  Future<void> disconnectDevice(String id) {
    stops.add(id);
    return result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Audio extends AudioErrorNotifier {
  @override
  String? build() => null;
}

class _BatteryInspection implements DeviceInspection {
  String response =
      'USB powered: true\nstatus: 5\npresent: true\nlevel: 100\nscale: 100';
  final connections = <String?>[];
  bool failed = false;

  @override
  Future<DeviceReading<DeviceBattery>> readBattery(
    String deviceId, {
    String? connectionId,
    AdbCancellation? cancellation,
  }) async {
    connections.add(connectionId);
    if (failed) throw const RequestFailure('query_unavailable', '电池数据未读取。');
    return DeviceReading(
      deviceId: deviceId,
      connectionId: connectionId,
      value: DeviceBattery.fromDumpsys(response),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

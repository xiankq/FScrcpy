import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrcpy_connect/core/control/control_capabilities_provider.dart';
import 'package:scrcpy_connect/core/control/models/keep_awake_snapshot.dart';
import 'package:scrcpy_connect/core/control/models/video_session.dart';
import 'package:scrcpy_connect/core/control/remote_control.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/media/media_capabilities_provider.dart';
import 'package:scrcpy_connect/core/media/video_sessions.dart';
import 'package:scrcpy_connect/core/recovery/recovery_state_notifier.dart';
import 'package:scrcpy_connect/core/settings/models/preferences.dart';
import 'package:scrcpy_connect/core/settings/preferences_notifier.dart';
import 'package:scrcpy_connect/core/devices/device_query_provider.dart';
import 'package:scrcpy_connect/pages/apps/widgets/phone_app_icon.dart';
import 'package:scrcpy_connect/router/app_router.dart';
import 'package:scrcpy_connect/router/remote_windows.dart';
import 'package:scrcpy_connect/styles/theme.dart';

import '../support/fixed_state.dart';

void main() {
  testWidgets('从全部应用打开的独立会话可以返回所属设备工作台', (tester) async {
    const target = (deviceId: 'phone', packageName: 'com.example.settings');
    final workspace = WorkspaceRoute(deviceId: target.deviceId).location;
    final router = GoRouter(
      initialLocation: '/apps',
      routes: [
        GoRoute(
          path: '/apps',
          builder: (_, _) => const Scaffold(body: Text('全部应用')),
        ),
        GoRoute(
          path: workspace,
          builder: (_, _) => const Scaffold(body: Text('设备工作台')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceAppIconProvider((
            deviceId: target.deviceId,
            packageName: target.packageName,
            userId: null,
          )).overrideWith((_) async => throw StateError('图标暂不可用')),
        ],
        child: MaterialApp.router(
          theme: ConnectTokens.theme(Brightness.light),
          routerConfig: router,
          builder: (context, child) =>
              RemoteWindows(router: router, child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final windows = RemoteWindows.maybeOf(tester.element(find.text('全部应用')))!;
    windows.open(
      target,
      (observer) => GoRouter(
        observers: [observer],
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('独立应用画面')),
          ),
        ],
      ),
      workbenchLocation: workspace,
      appName: '设置',
    );
    await tester.pumpAndSettle();

    final show = windows.showSwitcher(tester.element(find.text('独立应用画面')));
    await tester.pumpAndSettle();
    expect(find.byType(PhoneAppIcon), findsOneWidget);
    expect(find.byTooltip('关闭窗口'), findsNothing);
    await tester.tap(find.text('返回工作台'));
    await tester.pumpAndSettle();
    await show;

    expect(find.text('设备工作台'), findsOneWidget);
    expect(find.text('全部应用'), findsNothing);
    expect(windows.windowFor(target), isNotNull);
  });
  // 防回归：Android 系统关闭窗口（最近任务划掉、窗口关闭键）和工作台关闭独立窗口曾直接停止会话，
  // 「关闭最后画面时熄屏」不生效。
  testWidgets('不经过控制页关闭最后画面时，先发送休眠键再停止会话', (tester) async {
    final events = <String>[];
    final windows = await _pumpWindows(
      tester,
      control: _Control((keyCode) => events.add('key $keyCode')),
    );

    await windows.closeScreen(_phone, () async => events.add('stop'));

    expect(events, ['key 223', 'key 223', 'stop']);
  });

  testWidgets('熄屏失败时仍停止会话，并在工作台提示', (tester) async {
    final events = <String>[];
    final windows = await _pumpWindows(
      tester,
      control: _Control(
        (_) => throw const RequestFailure('session_stopped', '控制窗口已停止。'),
      ),
    );

    await windows.closeScreen(_phone, () async => events.add('stop'));
    await tester.pump();

    expect(events, ['stop']);
    expect(find.byType(SnackBar), findsOneWidget);
  });
}

const _phone = (deviceId: 'phone', packageName: null);

Future<RemoteWindowsState> _pumpWindows(
  WidgetTester tester, {
  required RemoteControl control,
}) async {
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('工作台')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        recoveryStateProvider.overrideWith(FixedRecovery.new),
        preferencesProvider.overrideWith(
          () => FixedPreferences(
            Preferences(
              deviceSettings: {
                _phone.deviceId: const DevicePreferences(lockOnClose: true),
              },
            ),
          ),
        ),
        remoteControlProvider.overrideWithValue(control),
        videoSessionsProvider.overrideWithValue(_Videos()),
      ],
      child: MaterialApp.router(
        theme: ConnectTokens.theme(Brightness.light),
        routerConfig: router,
        builder: (context, child) => Scaffold(
          body: RemoteWindows(router: router, child: child!),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return RemoteWindows.maybeOf(tester.element(find.text('工作台')))!;
}

class _Control implements RemoteControl {
  _Control(this.onKey);
  final void Function(int keyCode) onKey;

  @override
  Future<ControlReceipt> sendControl(
    ControlTarget target,
    ControlAction action,
  ) async {
    onKey((action as ControlKey).keyCode);
    return const ControlReceipt.emptyText();
  }
}

class _Videos implements VideoSessions {
  @override
  Future<List<VideoSessionView>> readVideoSessions({String? deviceId}) async =>
      const [
        VideoSessionView(
          session: VideoSessionSnapshot(
            sessionId: 'screen',
            deviceId: 'phone',
            name: 'Phone',
            kind: .screen,
            status: .paused,
          ),
          wake: KeepAwakeSnapshot(deviceId: 'phone'),
        ),
      ];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

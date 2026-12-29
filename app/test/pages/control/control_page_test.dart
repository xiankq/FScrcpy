import 'package:fscrcpy/core/settings/app_text.dart';

import 'dart:async';

import 'package:fscrcpy/core/events/models/app_event.dart';
import 'package:fscrcpy/core/media/models/video_session_changed.dart';
import 'package:fscrcpy/core/devices/models/device_list_changed.dart';
import 'package:adb/adb.dart' show AdbCancellation;
import 'package:flutter/gestures.dart'
    show kMiddleMouseButton, kSecondaryButton;
import 'package:flutter/services.dart' show LogicalKeyboardKey, SystemChannels;
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:hooks_riverpod/misc.dart' show Override;
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy/scrcpy.dart' show ScrcpyControlCompletion;
import 'package:fscrcpy/core/clipboard/clipboard_focus_notifier.dart';
import 'package:fscrcpy/core/control/control_capabilities_provider.dart';
import 'package:fscrcpy/core/control/models/keep_awake_snapshot.dart';
import 'package:fscrcpy/core/control/models/session_activity.dart';
import 'package:fscrcpy/core/control/models/video_session.dart';
import 'package:fscrcpy/core/control/remote_control.dart';
import 'package:fscrcpy/core/control/video_display.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/current_device_notifier.dart';
import 'package:fscrcpy/core/devices/device_inspection.dart';
import 'package:fscrcpy/core/devices/device_management.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/devices/device_reader.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/lifecycle/app_session_provider.dart';
import 'package:fscrcpy/core/lifecycle/models/app_state.dart';
import 'package:fscrcpy/core/media/media_capabilities_provider.dart';
import 'package:fscrcpy/core/media/models/video_output.dart';
import 'package:fscrcpy/core/media/remote_audio.dart';
import 'package:fscrcpy/core/media/video_sessions.dart';
import 'package:fscrcpy/core/recovery/models/runtime_snapshot.dart';
import 'package:fscrcpy/core/recovery/recovery_actions_provider.dart';
import 'package:fscrcpy/core/recovery/models/recovery_event.dart';
import 'package:fscrcpy/core/settings/settings_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/settings_management.dart';
import 'package:fscrcpy/pages/control/control_page.dart';
import 'package:fscrcpy/pages/control/widgets/exit_handle.dart';
import 'package:fscrcpy/pages/control/widgets/remote_tools.dart';
import 'package:fscrcpy/pages/control/widgets/remote_surface.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/router/route_observers.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/models/device_audio_view_snapshot.dart';
import 'package:fscrcpy/widgets/remote_views.dart';

void main() {
  testWidgets('整机和独立应用按设备保留，重开聚焦已有窗口，关闭只停止所属会话', (tester) async {
    final tablet = _device.copyWith(id: 'tablet', name: 'Tablet');
    final dependencies = _Session([_device, tablet]);
    final control = _Control();
    final videos = _Videos()
      ..startPlan = (plan) async {
        final id = plan.packageName ?? plan.deviceId;
        return VideoSessionView(
          session: VideoSessionSnapshot(
            sessionId: id,
            deviceId: plan.deviceId,
            name: id,
            kind: .screen,
            packageName: plan.packageName,
            status: .streaming,
            captureGeneration: 2,
            generation: 3,
            width: 100,
            height: 200,
          ),
          wake: KeepAwakeSnapshot(deviceId: plan.deviceId),
          output: _output().copyWith(sessionId: id, deviceId: plan.deviceId),
        );
      };
    final container = ProviderContainer(
      overrides: _overrides(dependencies, videos, control: control),
    );
    final views = _views(videos, const Stream.empty());
    late BuildContext workbench;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) {
            workbench = context;
            return const Scaffold(body: RemoteWindowsButton());
          },
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RemoteViewsScope(
          views: views,
          child: MaterialApp.router(
            theme: ConnectTokens.theme(Brightness.light),
            routerConfig: router,
            builder: (context, child) =>
                RemoteWindows(router: router, child: child!),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final windows = RemoteWindows.maybeOf(workbench)!;

    await openRemoteRoute(workbench, deviceId: 'device');
    await tester.pumpAndSettle();
    expect(
      tester.widget<ControlPage>(find.byType(ControlPage)).device.id,
      'device',
    );
    windows.showWorkbench();
    await tester.pumpAndSettle();
    expect(videos.pauses, ['device']);
    expect(videos.stops, isEmpty);

    await openRemoteRoute(workbench, deviceId: tablet.id);
    await tester.pumpAndSettle();
    expect(
      tester.widget<ControlPage>(find.byType(ControlPage)).device.id,
      tablet.id,
    );
    windows.showWorkbench();
    await tester.pumpAndSettle();
    const package = 'com.example.remote';
    await openRemoteRoute(
      workbench,
      deviceId: 'device',
      packageName: package,
      appName: '示例应用',
    );
    await tester.pumpAndSettle();
    expect(
      tester.widget<ControlPage>(find.byType(ControlPage)).packageName,
      package,
    );
    windows.showWorkbench();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(RemoteWindowsButton),
        matching: find.byType(IconButton),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('手机屏幕'), findsNWidgets(2));
    await tester.tap(find.text('示例应用'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<ControlPage>(find.byType(ControlPage)).packageName,
      package,
    );
    expect(videos.starts, 3);

    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1040, 700);
    await tester.pumpAndSettle();
    final switcher = windows.showSwitcher(
      tester.element(find.byType(ControlPage)),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(
          ValueKey<RemoteWindowTarget>((
            destination: null,
            deviceId: tablet.id,
            packageName: null,
          )),
        ),
        matching: find.byTooltip('与当前画面并排'),
      ),
    );
    await tester.pumpAndSettle();
    await switcher;
    expect(find.byType(ControlPage), findsNWidgets(2));
    expect(videos.resumes, contains(tablet.id));
    final paired = find.byWidgetPredicate(
      (widget) =>
          widget is RemoteWindowScope &&
          widget.pane.target.deviceId == tablet.id,
    );
    expect(tester.widget<RemoteWindowScope>(paired).focused, isFalse);
    await tester.tapAt(const Offset(995, 30));
    await tester.pumpAndSettle();
    expect(tester.widget<RemoteWindowScope>(paired).focused, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(control.sent.map((call) => call.$1.sessionId), ['tablet', 'tablet']);
    control.sent.clear();
    tester.view.physicalSize = const Size(700, 700);
    await tester.pumpAndSettle();
    expect(find.byType(ControlPage), findsOneWidget);
    expect(
      tester.widget<ControlPage>(find.byType(ControlPage)).device.id,
      tablet.id,
    );
    tester.view.physicalSize = const Size(1040, 700);
    await tester.pumpAndSettle();
    expect(find.byType(ControlPage), findsNWidgets(2));
    expect(videos.starts, 3);

    final pane = windows.windowFor((
      destination: null,
      deviceId: 'device',
      packageName: package,
    ))!;
    final closed = pane.close!();
    await tester.pumpAndSettle();
    expect(await closed, isTrue);
    expect(videos.stops, [package]);
    expect(
      tester.widget<ControlPage>(find.byType(ControlPage)).device.id,
      tablet.id,
    );
    await openRemoteRoute(workbench, deviceId: 'device');
    await tester.pumpAndSettle();
    expect(videos.starts, 3);
    expect(videos.resumes, contains('device'));

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(control.sent.map((call) => call.$1.sessionId), ['device', 'device']);
    control.sent.clear();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(control.sent.map((call) => call.$1.sessionId), ['device', 'device']);
    expect(control.sent.map((call) => (call.$2 as ControlKey).keyCode), [4, 4]);

    await openRemoteRoute(
      workbench,
      deviceId: 'device',
      packageName: package,
      onPhoneScreen: true,
    );
    await tester.pumpAndSettle();
    expect(videos.starts, 3);
    expect(control.sent.last.$1.sessionId, 'device');
    expect(
      control.sent.last.$2,
      const ControlAction.launchApplication(package),
    );
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    views.dispose();
    router.dispose();
    container.dispose();
  });

  testWidgets('声明式路由覆盖和恢复控制页时安全转移剪贴板焦点', (tester) async {
    final videos = _Videos();
    final dependencies = _Session();
    final container = ProviderContainer(
      overrides: _overrides(dependencies, videos),
    );
    final views = _views(videos, const Stream.empty());
    final router = GoRouter(
      observers: [sessionRouteObserver],
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const ControlPage(
            device: _device,
            packageName: 'com.example.remote',
          ),
        ),
        GoRoute(
          path: '/screenshot',
          builder: (_, _) => const Scaffold(body: Text('截图')),
        ),
      ],
    );
    videos.starting.complete(
      VideoSessionView(
        session: const VideoSessionSnapshot(
          sessionId: 'session',
          deviceId: 'device',
          name: 'Phone',
          kind: .screen,
          packageName: 'com.example.remote',
          status: .streaming,
          captureGeneration: 2,
          generation: 3,
          width: 100,
          height: 200,
        ),
        wake: const KeepAwakeSnapshot(deviceId: 'device'),
        output: _output(),
      ),
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RemoteViewsScope(
          views: views,
          child: MaterialApp.router(
            theme: ConnectTokens.theme(Brightness.light),
            routerConfig: router,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(container.read(clipboardFocusProvider)?.sessionId, 'session');
    expect(container.read(currentDeviceProvider), 'device');
    unawaited(router.push<void>('/screenshot'));
    await tester.pumpAndSettle();
    expect(container.read(clipboardFocusProvider), isNull);
    expect(videos.pauses, ['session']);
    expect(tester.takeException(), isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    router.pop();
    await tester.pumpAndSettle();
    expect(videos.resumes, ['session']);
    expect(container.read(clipboardFocusProvider), isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(container.read(clipboardFocusProvider)?.sessionId, 'session');
    expect(container.read(currentDeviceProvider), 'device');
    expect(videos.resumes, ['session']);
    expect(videos.starts, 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(container.read(clipboardFocusProvider), isNull);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(videos.resumes, ['session']);
    expect(container.read(clipboardFocusProvider)?.sessionId, 'session');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.detached);
    await tester.pump();
    expect(videos.stops, ['session']);
    container.updateOverrides(
      _overrides(
        dependencies,
        _Videos(),
        control: container.read(remoteControlProvider),
        inspection: container.read(deviceInspectionProvider),
        apps: container.read(deviceAppsProvider),
        displays: container.read(videoDisplayProvider),
      ),
    );
    await tester.pump();
    expect(container.read(clipboardFocusProvider), isNull);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    expect(container.read(clipboardFocusProvider), isNull);
    views.dispose();
    router.dispose();
    container.dispose();
    expect(tester.takeException(), isNull);
  });

  testWidgets('控制页直接消费类型化输出及会话，丢弃旧捕获失败并等待画质双回执', (tester) async {
    final videos = _Videos();
    final events = StreamController<RuntimeEvent>.broadcast(sync: true);
    final dependencies = _Session();
    final container = ProviderContainer(
      overrides: _overrides(dependencies, videos, events: events.stream),
    );
    final views = _views(videos, events.stream);
    final originalOutput = _output();
    final original = VideoSessionView(
      session: const VideoSessionSnapshot(
        sessionId: 'session',
        deviceId: 'device',
        name: 'Phone',
        kind: .screen,
        status: .streaming,
        captureGeneration: 2,
        generation: 3,
        width: 100,
        height: 200,
      ),
      wake: const KeepAwakeSnapshot(deviceId: 'device'),
      output: originalOutput,
    );
    videos.starting.complete(original);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: RemoteViewsScope(
            views: views,
            child: const ControlPage(device: _device),
          ),
        ),
      ),
    );
    await tester.pump();
    final presentation = tester
        .widget<RemoteStage>(find.byType(RemoteStage))
        .presentation;
    expect(
      presentation.canSendInput(foreground: true, ownerCurrent: true),
      isTrue,
    );
    events.add(
      const VideoOutputFailed(
        sessionId: 'session',
        deviceId: 'device',
        captureGeneration: 1,
        generation: 3,
        reason: AppText.verbatim('old capture'),
      ).toApplicationEvent(),
    );
    await tester.pump();
    expect(presentation.error, isNull);
    expect(presentation.paused, isFalse);
    events.add(
      VideoSessionChanged(
        .updated,
        original.copyWith(
          session: original.session.copyWith(
            qualityRebuilding: true,
            qualityRebuildTarget: 3,
          ),
          output: null,
        ),
      ).toApplicationEvent(),
    );
    await tester.pump();
    expect(presentation.qualityRebuilding, isTrue);
    expect(
      presentation.canSendInput(foreground: true, ownerCurrent: true),
      isFalse,
    );
    final replacement = _output().copyWith(
      captureGeneration: 3,
      generation: 4,
      textureId: 4,
      decodedWidth: 200,
      decodedHeight: 100,
    );
    events.add(VideoOutputChanged(replacement).toApplicationEvent());
    await tester.pump();
    expect(presentation.qualityRebuilding, isTrue);
    expect(presentation.session!.output, originalOutput);
    events.add(
      VideoSessionChanged(
        .updated,
        original.copyWith(
          session: original.session.copyWith(
            captureGeneration: 3,
            generation: 4,
            width: 200,
            height: 100,
            qualityRebuildOutcome: .applied,
          ),
          output: null,
        ),
      ).toApplicationEvent(),
    );
    await tester.pump();
    expect(presentation.qualityRebuilding, isFalse);
    expect(presentation.session!.output, replacement);
    expect(
      presentation.canSendInput(foreground: true, ownerCurrent: true),
      isTrue,
    );
    // 底层原因是诊断文字，画面上显示统一的核对失败说明。
    events.add(
      RuntimeEvent(const RecoveryFailed('TimeoutException after 0:00:05')),
    );
    await tester.pump();
    expect(presentation.stateUnverified, isTrue);
    expect(presentation.error, '暂时无法确认手机的连接状态，正在自动重试。也可以立即重新检查。');
    expect(presentation.session!.output, replacement);
    expect(
      presentation.canSendInput(foreground: true, ownerCurrent: true),
      isFalse,
    );
    expect(videos.starts, 1);
    expect(videos.stops, isEmpty);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    views.dispose();
    container.dispose();
    await events.close();
    expect(videos.stops, ['session']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('等待首帧时系统返回退出本页，迟到的会话会停止且不向手机发键', (tester) async {
    final videos = _Videos();
    final control = _Control();
    final container = ProviderContainer(
      overrides: _overrides(_Session(), videos, control: control),
    );
    final views = _views(videos, const Stream.empty());
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('工作台')),
        ),
        GoRoute(
          path: '/test',
          builder: (_, _) => RemoteViewsScope(
            views: views,
            child: const ControlPage(device: _device),
          ),
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          theme: ConnectTokens.theme(Brightness.light),
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
    unawaited(router.push<void>('/test'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(videos.starts, 1);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('工作台'), findsOneWidget);
    expect(find.byType(ControlPage), findsNothing);
    videos.starting.complete(
      const VideoSessionView(
        session: VideoSessionSnapshot(
          sessionId: 'late-session',
          deviceId: 'device',
          name: 'Phone',
          kind: .screen,
          status: .streaming,
        ),
        wake: KeepAwakeSnapshot(deviceId: 'device'),
      ),
    );
    await tester.pump();
    expect(videos.stops, ['late-session']);
    expect(control.sent, isEmpty);
    await tester.pumpWidget(const SizedBox());
    router.dispose();
    views.dispose();
    container.dispose();
  });

  testWidgets('控制页能力换源不重放打开，迟到启动只由原能力清理', (tester) async {
    final original = _Videos();
    final replacement = _Videos();
    final events = StreamController<RuntimeEvent>.broadcast(sync: true);
    final dependencies = _Session();
    final control = _Control();
    final inspection = _Inspection();
    final apps = _Apps();
    final displays = _Displays();
    final container = ProviderContainer(
      overrides: _overrides(
        dependencies,
        original,
        events: events.stream,
        control: control,
        inspection: inspection,
        apps: apps,
        displays: displays,
      ),
    );
    final views = _views(original, events.stream);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: RemoteViewsScope(
            views: views,
            child: const ControlPage(device: _device),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(original.starts, 1);
    expect(find.byType(ControlPage), findsOneWidget);
    expect(original.stops, isEmpty);
    expect(control.sent, isEmpty);
    container.updateOverrides(
      _overrides(
        dependencies,
        replacement,
        events: events.stream,
        control: control,
        inspection: inspection,
        apps: apps,
        displays: displays,
      ),
    );
    await tester.pump();
    expect(find.text('画面来源已变化，请关闭本页后重新打开。'), findsOneWidget);
    original.starting.complete(
      const VideoSessionView(
        session: VideoSessionSnapshot(
          sessionId: 'late-session',
          deviceId: 'device',
          name: 'Phone',
          kind: .screen,
          status: .streaming,
        ),
        wake: KeepAwakeSnapshot(deviceId: 'device'),
      ),
    );
    await tester.pump();
    expect(original.stops, ['late-session']);
    expect(replacement.starts, 0);
    expect(replacement.reads, 0);
    expect(replacement.stops, isEmpty);
    events.add(
      RuntimeEvent(
        RecoveryCompleted(
          RuntimeSnapshot(sequence: 1, settings: Preferences()),
        ),
      ),
    );
    await tester.pump();
    expect(replacement.starts, 0);
    await tester.pumpWidget(const SizedBox());
    views.dispose();
    container.dispose();
    await events.close();
    expect(tester.takeException(), isNull);
  });
  // 防回归：断线后旧会话还在停止中（或核心尚未发现它已断开），重连后恢复和「检查连接」
  // 都去接续这个死会话，恢复画面失败，画面一直停在「已暂停」。
  for (final stale in [
    VideoSessionStatus.stopping,
    VideoSessionStatus.streaming,
  ]) {
    testWidgets('断线时旧会话仍为 ${stale.name}，设备重连后手机画面换新会话自行恢复', (tester) async {
      final events = StreamController<RuntimeEvent>.broadcast(sync: true);
      final phone = _device.copyWith(transport: .tcp, autoReconnect: true);
      final dependencies = _Session(
        [phone],
        const DevicePreferences(wakeOnConnect: false),
        events.stream,
      );
      var opened = 0;
      VideoSessionView screen(String id, VideoSessionStatus status) =>
          VideoSessionView(
            session: VideoSessionSnapshot(
              sessionId: id,
              deviceId: 'device',
              name: 'Phone',
              kind: .screen,
              status: status,
              captureGeneration: 2,
              generation: 3,
              width: 100,
              height: 200,
            ),
            wake: const KeepAwakeSnapshot(deviceId: 'device'),
            output: _output().copyWith(sessionId: id),
          );
      final videos = _Videos()
        ..startPlan = (_) async => screen('session-${++opened}', .streaming);
      final container = ProviderContainer(
        overrides: _overrides(dependencies, videos, sessionEvents: true),
      );
      final views = _views(videos, container.read(runtimeEventsProvider));
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(body: Text('设备页')),
            routes: [
              GoRoute(
                path: 'remote',
                builder: (_, _) => ControlPage(device: phone),
              ),
            ],
          ),
        ],
      );
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RemoteViewsScope(
            views: views,
            child: MaterialApp.router(
              theme: ConnectTokens.theme(Brightness.light),
              routerConfig: router,
            ),
          ),
        ),
      );
      unawaited(router.push<void>('/remote'));
      await tester.pumpAndSettle();
      final presentation = tester
          .widget<RemoteStage>(find.byType(RemoteStage))
          .presentation;
      expect(presentation.sessionId, 'session-1');

      events.add(
        DeviceListChanged([
          phone.copyWith(status: .offline, connectionId: null),
        ]).toApplicationEvent(),
      );
      await tester.pumpAndSettle();
      // 旧连接上的会话仍在清单里，画面已无法恢复。
      videos.listed = () => [screen('session-1', stale)];
      videos.resumeFailure = const RequestFailure(
        'disconnected',
        '这台设备当前没有可用连接。',
      );
      events.add(
        DeviceListChanged([phone.copyWith(connectionId: 'connection-2')])
            .toApplicationEvent(),
      );
      await tester.pumpAndSettle();

      expect(videos.resumes, isEmpty);
      expect(videos.starts, 2);
      expect(presentation.sessionId, 'session-2');
      expect(presentation.paused, isFalse);
      expect(find.text('已暂停'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      views.dispose();
      router.dispose();
      container.dispose();
      await events.close();
      expect(tester.takeException(), isNull);
    });
  }

  // 防回归：断线期间的状态核验确认原会话已结束后，画面曾停在「已暂停」，
  // 连接恢复也不重开；「检查连接」只做核验，要再按一次也仍然打不开。
  for (final reconnect in [true, false]) {
    testWidgets(
      reconnect
          ? '核验确认原会话已结束且手机已重连时，手机画面自行重新打开'
          : '待核对时按一次「检查连接」先核验，原会话已结束就直接重新打开画面',
      (tester) async {
        final events = StreamController<RuntimeEvent>.broadcast(sync: true);
        final phone = _device.copyWith(transport: .tcp, autoReconnect: true);
        final dependencies = _Session(
          [phone],
          const DevicePreferences(wakeOnConnect: false),
          events.stream,
        );
        var opened = 0;
        var sequence = 0;
        final videos = _Videos()
          ..startPlan = (_) async {
            final id = 'session-${++opened}';
            return VideoSessionView(
              session: VideoSessionSnapshot(
                sessionId: id,
                deviceId: 'device',
                name: 'Phone',
                kind: .screen,
                status: .streaming,
                captureGeneration: 2,
                generation: 3,
                width: 100,
                height: 200,
              ),
              wake: const KeepAwakeSnapshot(deviceId: 'device'),
              output: _output().copyWith(sessionId: id),
            );
          };
        // 核验结果里没有原会话：它已随旧连接结束。
        void verify() {
          events.add(RuntimeEvent(const RecoveryStarted()));
          events.add(
            RuntimeEvent(
              RecoveryCompleted(
                RuntimeSnapshot(
                  sequence: ++sequence,
                  settings: Preferences(),
                  devices: [phone.copyWith(connectionId: 'connection-2')],
                ),
              ),
            ),
          );
        }

        final container = ProviderContainer(
          overrides: [
            ..._overrides(dependencies, videos, sessionEvents: true),
            reconcileStateProvider.overrideWithValue(() async => verify()),
          ],
        );
        final views = _views(videos, container.read(runtimeEventsProvider));
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => const Scaffold(body: Text('设备页')),
              routes: [
                GoRoute(
                  path: 'remote',
                  builder: (_, _) => ControlPage(device: phone),
                ),
              ],
            ),
          ],
        );
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: RemoteViewsScope(
              views: views,
              child: MaterialApp.router(
                theme: ConnectTokens.theme(Brightness.light),
                routerConfig: router,
              ),
            ),
          ),
        );
        unawaited(router.push<void>('/remote'));
        await tester.pumpAndSettle();
        final presentation = tester
            .widget<RemoteStage>(find.byType(RemoteStage))
            .presentation;
        expect(presentation.sessionId, 'session-1');

        if (reconnect) {
          events.add(
            DeviceListChanged([
              phone.copyWith(status: .offline, connectionId: null),
            ]).toApplicationEvent(),
          );
          events.add(RuntimeEvent(const RecoveryStarted()));
          events.add(
            DeviceListChanged([phone.copyWith(connectionId: 'connection-2')])
                .toApplicationEvent(),
          );
          events.add(
            RuntimeEvent(
              RecoveryCompleted(
                RuntimeSnapshot(
                  sequence: ++sequence,
                  settings: Preferences(),
                  devices: [phone.copyWith(connectionId: 'connection-2')],
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        } else {
          // 自动核验失败，画面停在待核对。
          events.add(RuntimeEvent(const RecoveryStarted()));
          events.add(RuntimeEvent(const RecoveryFailed('连接状态核对失败。')));
          await tester.pumpAndSettle();
          expect(presentation.stateUnverified, isTrue);
          await tester.tap(find.text('检查连接'));
          await tester.pumpAndSettle();
        }

        expect(videos.starts, 2);
        expect(presentation.sessionId, 'session-2');
        expect(presentation.stateUnverified, isFalse);
        expect(presentation.paused, isFalse);
        expect(find.text('已暂停'), findsNothing);
        expect(find.text('检查连接'), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        views.dispose();
        router.dispose();
        container.dispose();
        await events.close();
        expect(tester.takeException(), isNull);
      },
    );
  }

  // 防回归：断线后停止旧会话的回执一直不来时，「关闭画面」曾一直等待，窗口关不掉，之后再点也没有反应。
  testWidgets('旧会话停止迟迟没有回执时，关闭画面仍立即关闭窗口并在工作台提示', (tester) async {
    final dependencies = _Session();
    final videos = _Videos()
      ..stopGate = Completer<void>().future
      ..startPlan = (plan) async => VideoSessionView(
        session: const VideoSessionSnapshot(
          sessionId: 'session',
          deviceId: 'device',
          name: 'Phone',
          kind: .screen,
          status: .streaming,
          captureGeneration: 2,
          generation: 3,
          width: 100,
          height: 200,
        ),
        wake: const KeepAwakeSnapshot(deviceId: 'device'),
        output: _output(),
      );
    final container = ProviderContainer(
      overrides: _overrides(dependencies, videos),
    );
    final views = _views(videos, const Stream.empty());
    late BuildContext workbench;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) {
            workbench = context;
            return const Scaffold(body: Text('设备页'));
          },
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RemoteViewsScope(
          views: views,
          child: MaterialApp.router(
            theme: ConnectTokens.theme(Brightness.light),
            routerConfig: router,
            builder: (context, child) =>
                RemoteWindows(router: router, child: child!),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openRemoteRoute(workbench, deviceId: 'device');
    await tester.pumpAndSettle();
    expect(find.byType(ControlPage), findsOneWidget);

    tester
        .widget<ExitHandle>(find.byKey(const ValueKey('remote-exit-handle')))
        .tools
        .onExit();
    await tester.pumpAndSettle();
    expect(videos.stops, ['session']);
    expect(find.byType(ControlPage), findsNothing);

    await tester.pump(const Duration(seconds: 10));
    await tester.pumpAndSettle();
    expect(find.text('画面可能还开着。'), findsOneWidget);
    // 提示要给出下一步，不能只让用户自己去找页面。
    expect(find.text('查看').hitTestable(), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    views.dispose();
    router.dispose();
    container.dispose();
    expect(tester.takeException(), isNull);
  });
  // 防回归：停止独立应用画面失败时，「移回手机屏幕」曾把窗口留在原地并显示错误。
  testWidgets('停止独立应用画面失败时，移回手机屏幕仍关闭应用窗口并在手机屏幕打开应用', (tester) async {
    const package = 'com.example.remote';
    final dependencies = _Session();
    final control = _Control();
    final videos = _Videos()
      ..stopFailure = const RequestFailure('disconnected', '这台设备当前没有可用连接。')
      ..startPlan = (plan) async {
        final id = plan.packageName ?? plan.deviceId;
        return VideoSessionView(
          session: VideoSessionSnapshot(
            sessionId: id,
            deviceId: plan.deviceId,
            name: id,
            kind: plan.packageName == null ? .screen : .app,
            packageName: plan.packageName,
            status: .streaming,
            captureGeneration: 2,
            generation: 3,
            width: 100,
            height: 200,
          ),
          wake: KeepAwakeSnapshot(deviceId: plan.deviceId),
          output: _output().copyWith(sessionId: id),
        );
      };
    final container = ProviderContainer(
      overrides: _overrides(dependencies, videos, control: control),
    );
    final views = _views(videos, const Stream.empty());
    late BuildContext workbench;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) {
            workbench = context;
            return const Scaffold(body: Text('设备页'));
          },
        ),
      ],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: RemoteViewsScope(
          views: views,
          child: MaterialApp.router(
            theme: ConnectTokens.theme(Brightness.light),
            routerConfig: router,
            builder: (context, child) =>
                RemoteWindows(router: router, child: child!),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openRemoteRoute(
      workbench,
      deviceId: 'device',
      packageName: package,
      appName: '示例应用',
    );
    await tester.pumpAndSettle();
    final handle = tester.widget<ExitHandle>(
      find.byKey(const ValueKey('remote-exit-handle')),
    );

    handle.tools.onMoveToPhone!();
    await tester.pumpAndSettle();

    expect(videos.stops, [package]);
    expect(find.byType(ControlPage), findsOneWidget);
    expect(
      tester.widget<ControlPage>(find.byType(ControlPage)).packageName,
      isNull,
    );
    expect(
      control.sent.last.$2,
      const ControlAction.launchApplication(package),
    );
    // 提示在工作台的消息区，切到手机屏幕窗口后它在后台。
    expect(find.byType(SnackBar, skipOffstage: false), findsOneWidget);
    videos.stopFailure = null;
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    views.dispose();
    router.dispose();
    container.dispose();
    expect(tester.takeException(), isNull);
  });

  // 防回归：新画面点亮失败曾让打开直接失败，规格要求点亮失败不阻止打开画面。
  testWidgets('新画面点亮失败时仍打开画面，并提示无法确认屏幕已点亮', (tester) async {
    final videos = _Videos();
    final wakes = <String>[];
    final container = ProviderContainer(
      overrides: [
        ..._overrides(
          _Session(const [_device], const DevicePreferences()),
          videos,
        ),
        deviceWakeProvider.overrideWithValue(_FailingWake(wakes)),
      ],
    );
    final views = _views(videos, const Stream.empty());
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: RemoteViewsScope(
            views: views,
            child: const ControlPage(device: _device),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();

    await tester.pump(const Duration(milliseconds: 500));

    expect(wakes, ['device']);
    expect(videos.starts, 1);
    expect(find.byType(SnackBar), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    views.dispose();
    container.dispose();
  });

  group('画面输入', () {
    Future<(_Control, Offset)> openScreen(
      WidgetTester tester, {
      bool mouseShortcuts = true,
    }) async {
      final dependencies = _Session(
        [_device],
        DevicePreferences(wakeOnConnect: false, mouseShortcuts: mouseShortcuts),
      );
      final control = _Control();
      final videos = _Videos()
        ..startPlan = (plan) async => VideoSessionView(
          session: const VideoSessionSnapshot(
            sessionId: 'device',
            deviceId: 'device',
            name: '测试手机',
            kind: .screen,
            status: .streaming,
            captureGeneration: 2,
            generation: 3,
            width: 100,
            height: 200,
          ),
          wake: KeepAwakeSnapshot(deviceId: plan.deviceId),
          output: _output().copyWith(
            sessionId: 'device',
            deviceId: plan.deviceId,
          ),
        );
      final container = ProviderContainer(
        overrides: _overrides(dependencies, videos, control: control),
      );
      final views = _views(videos, const Stream.empty());
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(seconds: 20));
        views.dispose();
        container.dispose();
      });
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: RemoteViewsScope(
            views: views,
            child: MaterialApp(
              theme: ConnectTokens.theme(Brightness.light),
              home: const ControlPage(device: _device),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      control.sent.clear();
      return (control, tester.getCenter(find.byType(RemoteSurface)));
    }

    List<ControlAction> drain(_Control control) {
      final sent = [for (final (_, action) in control.sent) action];
      control.sent.clear();
      return sent;
    }

    testWidgets('触控板双指滑动换成一根手指拖动，捏合换成两根手指开合', (tester) async {
      final (control, center) = await openScreen(tester);
      final pan = await tester.createGesture(kind: .trackpad);
      await pan.panZoomStart(center);
      await pan.panZoomUpdate(center, pan: const Offset(0, -20));
      await pan.panZoomUpdate(center, pan: const Offset(0, -60));
      await pan.panZoomEnd();
      await tester.pump();
      final swipe = drain(control).cast<ControlTouch>();
      expect(swipe.first.action, ControlTouchAction.down);
      expect(swipe.last.action, ControlTouchAction.up);
      expect(swipe.last.point.y, lessThan(swipe.first.point.y));

      final pinch = await tester.createGesture(kind: .trackpad);
      await pinch.panZoomStart(center);
      await pinch.panZoomUpdate(center, scale: 1.2);
      await pinch.panZoomUpdate(center, scale: 1.8);
      await pinch.panZoomEnd();
      await tester.pump();
      final fingers = drain(control).cast<ControlTouch>();
      expect({for (final touch in fingers) touch.pointerId}, hasLength(2));
      int spread(Iterable<ControlTouch> pair) =>
          (pair.first.point.x - pair.last.point.x).abs();
      expect(
        spread(fingers.where((touch) => touch.action == .up)),
        greaterThan(spread(fingers.where((touch) => touch.action == .down))),
      );
    });

    testWidgets('按住滑出画面后贴着边缘继续，松开时正常抬起', (tester) async {
      final (control, center) = await openScreen(tester);
      final gesture = await tester.startGesture(center);
      await gesture.moveTo(Offset(center.dx, -400));
      await gesture.up();
      await tester.pump();
      final touches = drain(control).whereType<ControlTouch>().toList();
      expect(touches.last.action, ControlTouchAction.up);
      expect(touches.last.point.y, 0);
      expect(touches.any((touch) => touch.action == .cancel), isFalse);
    });

    testWidgets('打开键盘工具后，方向键和 Tab 仍发给手机', (tester) async {
      final (control, center) = await openScreen(tester);
      tester.widget<ExitHandle>(find.byType(ExitHandle)).tools.onKeyboard!();
      await tester.pumpAndSettle();
      for (final tapSurface in [false, true]) {
        if (tapSurface) {
          await tester.tapAt(center, kind: .mouse);
          await tester.pump();
        }
        control.sent.clear();
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        expect(
          [
            for (final action in drain(control))
              if (action case ControlKey(:final keyCode, action: .down))
                keyCode,
          ],
          [20, 61],
          reason: '点过画面：$tapSurface',
        );
      }
    });

    testWidgets('Mac 上 ⌘V 粘贴本机文字，⌘C 按 Ctrl+C 发送，⌘W 留给系统', (tester) async {
      final (control, _) = await openScreen(tester);
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async =>
            call.method == 'Clipboard.getData' ? {'text': '来自电脑'} : null,
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.sendKeyDownEvent(LogicalKeyboardKey.metaLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyW);
      await tester.pump();
      expect(drain(control), isEmpty);

      await tester.sendKeyEvent(LogicalKeyboardKey.keyV);
      await tester.pump();
      expect(drain(control), [const ControlAction.paste('来自电脑')]);
      // 第一次使用时问是否自动同步。
      await tester.pumpAndSettle();
      await tester.tap(find.text('不同步'));
      await tester.pumpAndSettle();

      control.sent.clear();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyC);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.metaLeft);
      await tester.pump();
      expect(drain(control), [
        const ControlAction.key(31, action: .down, metaState: 0x1000),
        const ControlAction.key(31, action: .up, metaState: 0x1000),
      ]);
      expect(find.text('不同步'), findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.macOS));

    testWidgets('关闭鼠标快捷键后右键和中键不会传给手机，左键仍能点按', (tester) async {
      final (control, center) = await openScreen(tester, mouseShortcuts: false);
      for (final button in [kSecondaryButton, kMiddleMouseButton]) {
        await tester.tapAt(center, buttons: button, kind: .mouse);
        await tester.pump();
        expect(drain(control), isEmpty);
      }
      await tester.tapAt(center, kind: .mouse);
      await tester.pump();
      expect(drain(control).whereType<ControlTouch>(), isNotEmpty);
    });

    testWidgets('鼠标右键是返回，中键回主屏幕', (tester) async {
      final (control, center) = await openScreen(tester);
      for (final (button, code) in [
        (kSecondaryButton, 4),
        (kMiddleMouseButton, 3),
      ]) {
        await tester.tapAt(center, buttons: button, kind: .mouse);
        await tester.pump();
        expect(drain(control).whereType<ControlKey>(), [
          ControlAction.key(code, action: .down),
          ControlAction.key(code, action: .up),
        ]);
      }
    });

    testWidgets('返回手势发给手机，首次可操作时已说明怎么退出画面', (tester) async {
      final (control, _) = await openScreen(tester);
      expect(find.textContaining('返回会操作对方的手机'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(drain(control), [
        ControlAction.key(4, action: .down),
        ControlAction.key(4, action: .up),
      ]);

      await tester.pumpAndSettle(const Duration(seconds: 7));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.textContaining('返回会操作对方的手机'), findsNothing);
    });

    testWidgets('关闭手机屏幕只关显示，再点一次点亮；锁定手机才发送休眠键', (tester) async {
      final (control, _) = await openScreen(tester);
      RemoteTools tools() =>
          tester.widget<ExitHandle>(find.byType(ExitHandle)).tools;
      tools().onScreenOff!();
      await tester.pumpAndSettle();
      tools().onScreenOff!();
      await tester.pumpAndSettle();
      expect(drain(control), const [
        ControlAction.screenPower(on: false),
        ControlAction.screenPower(on: true),
      ]);
      tools().onLock!();
      await tester.pump();
      expect(drain(control).first, const ControlAction.key(223, action: .down));
    });
  });
}

class _FailingWake implements DeviceWake {
  _FailingWake(this.wakes);
  final List<String> wakes;
  @override
  Future<DeviceWakeReceipt> wakeDevice(String id, {String? connectionId}) {
    wakes.add(id);
    throw const RequestFailure('wake_failed', '设备拒绝执行唤醒命令。');
  }
}

List<Override> _overrides(
  _Session session,
  VideoSessions videos, {
  Stream<RuntimeEvent> events = const Stream.empty(),
  RemoteControl? control,
  DeviceInspection? inspection,
  DeviceApps? apps,
  VideoDisplayControl? displays,
  bool sessionEvents = false,
}) => [
  appSessionProvider.overrideWithValue(session),
  deviceReaderProvider.overrideWithValue(session.devices),
  settingsManagementProvider.overrideWithValue(session.settings),
  // 真实装配下运行时事件来自应用会话的状态订阅。
  if (!sessionEvents) runtimeEventsProvider.overrideWithValue(events),
  videoSessionsProvider.overrideWithValue(videos),
  remoteControlProvider.overrideWithValue(control ?? _Control()),
  deviceInspectionProvider.overrideWithValue(inspection ?? _Inspection()),
  deviceAppsProvider.overrideWithValue(apps ?? _Apps()),
  videoDisplayProvider.overrideWithValue(displays ?? _Displays()),
];

RemoteViews _views(VideoSessions videos, Stream<RuntimeEvent> events) =>
    RemoteViews(
      videos: videos,
      audio: _Audio(),
      events: events,
      current: () => true,
      readSnapshot: () => const DeviceAudioViewSnapshot(
        devices: [],
        reconciliationPending: false,
      ),
      onAudioError: (_) {},
    );

const _device = DeviceSnapshot(
  id: 'device',
  name: 'Phone',
  status: .connected,
  connectionId: 'connection',
);

VideoOutputReceipt _output() => const VideoOutputReceipt(
  sessionId: 'session',
  deviceId: 'device',
  relayId: 'relay',
  textureId: 3,
  decodedWidth: 100,
  decodedHeight: 200,
  codec: 'h264',
  generation: 3,
  captureGeneration: 2,
  paused: false,
  decodedReceipts: 1,
  snapshotReceipts: 1,
);

class _Session implements AppSession {
  _Session([
    List<DeviceSnapshot> records = const [_device],
    DevicePreferences preferences = const DevicePreferences(
      wakeOnConnect: false,
    ),
    this.events = const Stream.empty(),
  ]) : devices = _Devices(records),
       initialState = AppState(
         devices: records,
         loading: false,
         settings: Preferences(
           deviceSettings: {
             for (final device in records) device.id: preferences,
           },
         ),
       );

  @override
  final AppState initialState;
  final DeviceReader devices;
  late final SettingsManagement settings = _Settings(initialState.settings);
  @override
  final Stream<RuntimeEvent> events;
  @override
  bool get initialize => false;
  @override
  Future<void> Function()? get close => null;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Videos implements VideoSessions {
  final starting = Completer<VideoSessionView>();
  Future<VideoSessionView> Function(VideoSessionPlan)? startPlan;
  final _opened = <String, VideoSessionView>{};
  final stops = <String>[];
  final pauses = <String>[];
  final resumes = <String>[];
  Future<void>? stopGate;
  Object? stopFailure;
  List<VideoSessionView> Function()? listed;
  Object? resumeFailure;
  int starts = 0, reads = 0;
  @override
  Future<List<VideoSessionView>> readVideoSessions({String? deviceId}) async {
    reads++;
    return listed?.call() ?? [];
  }

  @override
  Future<VideoSessionView> startVideo(VideoSessionPlan plan) async {
    starts++;
    final view = await (startPlan?.call(plan) ?? starting.future);
    _opened[view.sessionId] = view;
    return view;
  }

  @override
  Future<VideoStopReceipt> stopVideo(
    ControlTarget target, {
    bool keepLaunchRecord = false,
  }) async {
    stops.add(target.sessionId!);
    await stopGate;
    if (stopFailure case final failure?) throw failure;
    return VideoStopReceipt(sessionId: target.sessionId!);
  }

  @override
  Future<VideoPlaybackReceipt> pauseVideo(ControlTarget target) async {
    pauses.add(target.sessionId!);
    return _playback(target.sessionId!, .paused);
  }

  @override
  Future<VideoPlaybackReceipt> resumeVideo(ControlTarget target) async {
    resumes.add(target.sessionId!);
    if (resumeFailure case final failure?) throw failure;
    return _playback(target.sessionId!, .streaming);
  }

  VideoPlaybackReceipt _playback(String id, VideoSessionStatus status) =>
      VideoPlaybackReceipt(
        session: _opened[id]!.session.copyWith(status: status),
        output: _opened[id]!.output!.copyWith(paused: status == .paused),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Inspection implements DeviceInspection {
  @override
  Future<DeviceReading<DeviceScreenState>> readScreenState(
    String deviceId, {
    String? connectionId,
    AdbCancellation? cancellation,
  }) async => throw StateError('screen state unavailable');
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Audio implements RemoteAudio {
  @override
  Future<List<DeviceAudioSnapshot>> readAudioSources({
    String? deviceId,
  }) async => [];
  @override
  Future<Set<String>> readAudioEligibleDevices() async => {};
  @override
  Future<void> stopAudio(DeviceAudioTarget target) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Control implements RemoteControl {
  final sent = <(ControlTarget, ControlAction)>[];

  @override
  Future<ControlReceipt> sendControl(
    ControlTarget target,
    ControlAction action,
  ) async {
    sent.add((target, action));
    return const ControlReceipt.delivered(ScrcpyControlCompletion.written);
  }
}

class _Apps implements DeviceApps {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Displays implements VideoDisplayControl {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Devices implements DeviceReader {
  _Devices(this.devices);
  final List<DeviceSnapshot> devices;

  @override
  Future<DeviceSnapshot> readDevice(String deviceId) async =>
      devices.singleWhere((device) => device.id == deviceId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Settings implements SettingsManagement {
  _Settings(this._values);
  Preferences _values;

  @override
  Future<Preferences> read() async => _values;

  @override
  Future<Preferences> update(
    PreferenceChanges changes, {
    int? expectedRevision,
  }) async => _values = _values.apply(changes);
}

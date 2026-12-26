import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show kSecondaryButton;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:fscrcpy/core/control/models/keep_awake_snapshot.dart';
import 'package:fscrcpy/core/control/models/video_session.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/media/media_capabilities_provider.dart';
import 'package:fscrcpy/core/media/video_sessions.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/apps/phone_app_launcher.dart';
import 'package:fscrcpy/pages/apps/device_apps_page.dart';
import 'package:fscrcpy/styles/theme.dart';

import '../../support/fixed_state.dart';

void main() {
  testWidgets('在应用上右键列出两种打开方式和固定到常用', (tester) async {
    final videos = _Videos();
    const device = DeviceSnapshot(id: 'device');
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceListProvider.overrideWith(FixedDeviceList.new),
          preferencesProvider.overrideWith(FixedPreferences.new),
          recoveryStateProvider.overrideWith(FixedRecovery.new),
          videoSessionsProvider.overrideWithValue(videos),
          installedDeviceAppsProvider(device.id).overrideWith(
            (_) async => [const DeviceApp(packageName: 'package', name: 'App')],
          ),
          deviceAppIconProvider((
            deviceId: device.id,
            packageName: 'package',
            userId: null,
          )).overrideWith((_) async => throw StateError('no test icon')),
        ],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: const DeviceAppsPage(device: device),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('App'), buttons: kSecondaryButton);
    videos.reads.single.complete([]);
    await tester.pumpAndSettle();
    for (final label in ['在手机屏幕中打开', '在独立窗口中打开', '固定到常用']) {
      expect(
        find.widgetWithText(liquid.GlassContextMenuAction, label),
        findsOneWidget,
      );
    }
  });

  for (final (name, size, saved, expected) in [
    ('手机上第一次点开在手机屏幕打开', Size(400, 800), null, '/devices/device/remote'),
    (
      '大屏上第一次点开用独立窗口',
      Size(1000, 800),
      null,
      '/devices/device/apps/package/remote',
    ),
    (
      '之后按这个应用上次选的方式打开',
      Size(400, 800),
      AppOpenMode.window,
      '/devices/device/apps/package/remote',
    ),
  ]) {
    testWidgets('$name，不再每次都问', (tester) async {
      addTearDown(tester.view.reset);
      tester.view
        ..devicePixelRatio = 1
        ..physicalSize = size;
      final videos = _Videos();
      final settings = _Settings(
        Preferences(
          appOpenModes: {
            if (saved != null) 'device': {'package': saved},
          },
        ),
      );
      final router = GoRouter(
        routes: [
          GoRoute(path: '/', builder: (_, _) => const _Launcher()),
          GoRoute(
            path: '/devices/:rest(.*)',
            builder: (_, state) => Text(state.uri.path),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            deviceListProvider.overrideWith(FixedDeviceList.new),
            preferencesProvider.overrideWith(() => settings),
            videoSessionsProvider.overrideWithValue(videos),
          ],
          child: MaterialApp.router(routerConfig: router),
        ),
      );
      await tester.tap(find.text('open'));
      videos.reads.single.complete([]);
      await tester.pump();
      videos.reads.last.complete([]);
      await tester.pumpAndSettle();
      expect(find.text(expected), findsOneWidget);
      expect(settings._recent.single.packageName, 'package');
    });
  }

  testWidgets('同一应用不重复打开，换源及离页后的旧核验不继续导航', (tester) async {
    final previous = _Videos();
    final replacement = _Videos();
    final container = ProviderContainer(
      overrides: [videoSessionsProvider.overrideWithValue(previous)],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: _Launcher()),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.tap(find.text('open'));
    expect(previous.reads, hasLength(1));
    container.updateOverrides([
      videoSessionsProvider.overrideWithValue(replacement),
    ]);
    await tester.pump();
    previous.reads.single.complete([]);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('open'));
    expect(replacement.reads, hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
    replacement.reads.single.complete([]);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('应用已有独立画面时右键可以移回或切回，取消后不再核验', (tester) async {
    final videos = _Videos();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          deviceListProvider.overrideWith(FixedDeviceList.new),
          preferencesProvider.overrideWith(FixedPreferences.new),
          videoSessionsProvider.overrideWithValue(videos),
        ],
        child: const MaterialApp(home: _Launcher(choose: true)),
      ),
    );
    await tester.tap(find.text('open'));
    videos.reads.single.complete([_appView]);
    await tester.pumpAndSettle();
    expect(find.text('放回手机'), findsWidgets);
    expect(find.text('切到已打开的窗口'), findsWidgets);
    await tester.tapAt(const Offset(760, 550));
    await tester.pumpAndSettle();
    expect(find.text('切到已打开的窗口'), findsNothing);
    expect(videos.reads, hasLength(1));
    expect(tester.takeException(), isNull);
  });
}

const _appView = VideoSessionView(
  session: VideoSessionSnapshot(
    sessionId: 'app',
    deviceId: 'device',
    name: 'App',
    packageName: 'package',
    kind: .app,
    status: .streaming,
  ),
  wake: KeepAwakeSnapshot(deviceId: 'device'),
);

class _Launcher extends ConsumerWidget {
  const _Launcher({this.choose = false});
  final bool choose;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    body: Builder(
      builder: (source) => TextButton(
        onPressed: () => openPhoneApp(
          context,
          ref,
          const DeviceSnapshot(id: 'device'),
          const DeviceApp(packageName: 'package', name: 'App'),
          chooseAt: choose ? source : null,
        ),
        child: const Text('open'),
      ),
    ),
  );
}

class _Settings extends FixedPreferences {
  _Settings(super.values);
  List<FavoriteDeviceApp> _recent = const [];

  @override
  Future<void> updateDevice(String deviceId, DevicePreferences patch) async {
    _recent = patch.recentApps ?? _recent;
  }
}

class _Videos implements VideoSessions {
  final reads = <Completer<List<VideoSessionView>>>[];
  @override
  Future<List<VideoSessionView>> readVideoSessions({String? deviceId}) {
    final result = Completer<List<VideoSessionView>>();
    reads.add(result);
    return result.future;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

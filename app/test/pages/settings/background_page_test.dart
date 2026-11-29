import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/core/events/runtime_events_provider.dart';
import 'package:scrcpy_connect/core/lifecycle/app_snapshot_notifier.dart';
import 'package:scrcpy_connect/core/lifecycle/models/app_state.dart';
import 'package:scrcpy_connect/core/notifications/system_notification_sink.dart';
import 'package:scrcpy_connect/core/notifications/system_notification_sink_provider.dart';
import 'package:scrcpy_connect/core/platform/background_control.dart';
import 'package:scrcpy_connect/core/platform/platform_capabilities_provider.dart';
import 'package:scrcpy_connect/core/platform/system_settings.dart';
import 'package:scrcpy_connect/core/recovery/recovery_state_notifier.dart';
import 'package:scrcpy_connect/core/settings/models/preferences.dart';
import 'package:scrcpy_connect/core/settings/preferences_notifier.dart';
import 'package:scrcpy_connect/pages/settings/background/background_page.dart';
import 'package:scrcpy_connect/styles/theme.dart';

import '../../support/fixed_state.dart';

const _stoppedBySystem = BackgroundStatus(
  supported: true,
  stopped: true,
  stopReason: .system,
  batteryRestricted: true,
  title: '设备活动后台已停止',
  reason: '系统结束了后台连接。',
);

void main() {
  // 防回归：系统结束后台后，页面只写「可在设置中重新开启」，用户得自己找设置项。
  testWidgets('从本页改完电池设置回到应用时，自动重新开启后台保持', (tester) async {
    final opened = <String>[];
    final saved = <bool?>[];
    await _showBackground(
      tester,
      onOpen: opened.add,
      onSave: (changes) => saved.add(changes.backgroundKeepAlive),
    );
    expect(find.text('受限制'), findsOneWidget);

    await tester.tap(find.text('电池使用'));
    await tester.pumpAndSettle();
    _resume(tester);
    await tester.pumpAndSettle();

    expect(opened, ['batteryOptimization']);
    expect(saved, [true]);
  });

  testWidgets('没有从本页去系统设置时，回到前台只重新检查，不替用户开启', (tester) async {
    final saved = <bool?>[];
    await _showBackground(
      tester,
      onSave: (changes) => saved.add(changes.backgroundKeepAlive),
    );

    _resume(tester);
    await tester.pumpAndSettle();
    expect(saved, isEmpty);

    await tester.tap(find.text('重新开启后台保持'));
    await tester.pumpAndSettle();
    expect(saved, [true]);
  });
}

void _resume(WidgetTester tester) {
  tester.binding
    ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
    ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
}

Future<void> _showBackground(
  WidgetTester tester, {
  void Function(String page)? onOpen,
  required void Function(PreferenceChanges) onSave,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        runtimeEventsProvider.overrideWithValue(const Stream.empty()),
        recoveryStateProvider.overrideWith(FixedRecovery.new),
        appSnapshotProvider.overrideWithValue(AppState(loading: false)),
        systemNotificationSinkProvider.overrideWithValue(
          const NoopSystemNotificationSink(),
        ),
        backgroundControlProvider.overrideWithValue(_Background()),
        preferencesProvider.overrideWith(() => _RecordingPreferences(onSave)),
        systemSettingsProvider.overrideWithValue(
          SystemSettings(
            request: (_, params) async {
              onOpen?.call(params['page'] as String);
              return {'opened': true};
            },
            launch: (_) async => false,
            operatingSystem: 'android',
          ),
        ),
      ],
      child: MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: const BackgroundPage(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Background implements BackgroundControl {
  @override
  Future<BackgroundStatus> readBackgroundStatus() async => _stoppedBySystem;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingPreferences extends FixedPreferences {
  _RecordingPreferences(this._onSave) : super(Preferences());
  final void Function(PreferenceChanges) _onSave;

  @override
  Future<void> update(PreferenceChanges patch) async => _onSave(patch);
}

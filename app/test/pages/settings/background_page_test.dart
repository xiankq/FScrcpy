import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/lifecycle/app_snapshot_notifier.dart';
import 'package:fscrcpy/core/lifecycle/models/app_state.dart';
import 'package:fscrcpy/core/notifications/system_notification_sink.dart';
import 'package:fscrcpy/core/notifications/system_notification_sink_provider.dart';
import 'package:fscrcpy/core/platform/background_control.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/core/platform/system_settings.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/settings/background/background_page.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';

import '../../support/fixed_state.dart';

final _stoppedBySystem = BackgroundStatus.fromJson(const {
  'supported': true,
  'stopped': true,
  'stopReason': 'system',
  'batteryRestricted': true,
});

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

  // 防回归：后台状态的标题和说明在读取时按当时的语言生成并缓存在 provider 里，
  // 切换界面语言后本页仍显示旧语言，直到重新读取。
  testWidgets('切换界面语言后，后台状态的标题和说明跟着换语言', (tester) async {
    final locale = ValueNotifier(appChineseLocale);
    addTearDown(locale.dispose);
    addTearDown(() => useAppLocale(appChineseLocale));
    await _showBackground(tester, onSave: (_) {}, locale: locale);
    expect(find.text('允许后台运行'), findsOneWidget);
    expect(find.textContaining('系统已停止后台连接'), findsOneWidget);

    locale.value = appEnglishLocale;
    await tester.pumpAndSettle();

    expect(find.text('Allow background activity'), findsOneWidget);
    expect(
      find.textContaining('The system stopped the connection'),
      findsOneWidget,
    );
    expect(find.textContaining('系统已停止后台连接'), findsNothing);
  });

  // 防回归：系统提醒状态的说明读取一次后缓存，切换语言后仍显示旧语言。
  testWidgets('切换界面语言后，系统提醒的说明跟着换语言', (tester) async {
    await tester.binding.setSurfaceSize(const Size(800, 1200));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final locale = ValueNotifier(appChineseLocale);
    addTearDown(locale.dispose);
    addTearDown(() => useAppLocale(appChineseLocale));
    await _showBackground(
      tester,
      onSave: (_) {},
      locale: locale,
      alerts: SystemNotificationStatus(
        reason: AppText(
          'sysNotifyUnavailableWindows',
          (l10n) => l10n.sysNotifyUnavailableWindows,
        ),
      ),
    );
    final explanation = find.text('Windows 上暂时无法显示系统提醒。请在应用内查看。');
    expect(explanation, findsOneWidget);

    locale.value = appEnglishLocale;
    await tester.pumpAndSettle();

    expect(
      find.text(
        'System alerts can’t be shown on Windows right now. Check in the app.',
      ),
      findsOneWidget,
    );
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
  ValueNotifier<Locale>? locale,
  SystemNotificationStatus alerts = const SystemNotificationStatus(),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        runtimeEventsProvider.overrideWithValue(const Stream.empty()),
        recoveryStateProvider.overrideWith(FixedRecovery.new),
        appSnapshotProvider.overrideWithValue(AppState(loading: false)),
        systemNotificationSinkProvider.overrideWithValue(_Alerts(alerts)),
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
      child: ValueListenableBuilder(
        valueListenable: locale ?? ValueNotifier(appChineseLocale),
        builder: (context, current, _) => MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          locale: current,
          supportedLocales: appSupportedLocales,
          localizationsDelegates: appLocalizationsDelegates,
          builder: (context, child) {
            useAppLocale(Localizations.localeOf(context));
            return child!;
          },
          home: const BackgroundPage(),
        ),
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

class _Alerts extends NoopSystemNotificationSink {
  const _Alerts(this.current);
  final SystemNotificationStatus current;
  @override
  Future<SystemNotificationStatus> status() async => current;
}

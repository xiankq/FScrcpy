import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';

import '../../support/fixed_state.dart';

import 'package:fscrcpy/pages/settings/alerts_page.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/lifecycle/app_snapshot_notifier.dart';
import 'package:fscrcpy/core/lifecycle/models/app_state.dart';
import 'package:fscrcpy/core/notifications/system_notification_sink.dart';
import 'package:fscrcpy/core/notifications/system_notification_sink_provider.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/models/preferences_state.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/notifications/widgets/alerts_link.dart';
import 'package:fscrcpy/styles/theme.dart';

void main() {
  Future<ProviderContainer> show(
    WidgetTester tester, {
    DeviceConnectionStatus status = .connected,
    bool supported = true,
    bool settings = true,
    bool granted = true,
    bool callChannel = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          recoveryStateProvider.overrideWith(FixedRecovery.new),
          runtimeEventsProvider.overrideWithValue(const Stream.empty()),
          appSnapshotProvider.overrideWithValue(AppState(loading: false)),
          systemNotificationSinkProvider.overrideWithValue(
            _Sink(supported, granted, callChannel),
          ),
          preferencesProvider.overrideWith(_Preferences.new),
        ],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: settings
              ? const AlertsPage()
              : Scaffold(
                  body: AlertsLink(
                    device: DeviceSnapshot(id: 'device', status: status),
                  ),
                ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  testWidgets('开启通知后才可设置隐藏提醒内容，关闭后保留隐私选择', (tester) async {
    final container = await show(tester);
    expect(find.text('隐藏提醒内容'), findsNothing);
    for (final index in [0, 2, 0]) {
      await tester.tap(find.byType(ConnectSwitch).at(index));
      await tester.pumpAndSettle();
    }
    expect(container.read(preferencesProvider).values.hideAlertContent, isTrue);
    expect(find.text('隐藏提醒内容'), findsNothing);
  });

  testWidgets('只开启来电提醒不会打开通知提醒', (tester) async {
    final container = await show(tester);
    await tester.tap(find.byType(ConnectSwitch).at(1));
    await tester.pumpAndSettle();
    final values = container.read(preferencesProvider).values;
    expect(values.callAlerts, isTrue);
    expect(values.notificationAlerts, isFalse);
  });

  for (final blocked in ['未授权', '来电渠道关闭']) {
    testWidgets('首次提醒$blocked时不开启两项偏好', (tester) async {
      final container = await show(
        tester,
        granted: blocked != '未授权',
        callChannel: blocked != '来电渠道关闭',
      );
      await tester.tap(find.byType(ConnectSwitch).at(1));
      await tester.pumpAndSettle();
      final values = container.read(preferencesProvider).values;
      expect(values.notificationAlerts, isFalse);
      expect(values.callAlerts, isFalse);
      expect(find.text('来电提醒'), findsOneWidget);
    });
  }

  testWidgets('手机没连上或本机没有系统提醒时不问', (tester) async {
    await show(tester, settings: false, status: .offline);
    expect(find.text('系统提醒'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await show(tester, settings: false, supported: false);
    expect(find.text('系统提醒'), findsNothing);
  });
}

class _Preferences extends PreferencesNotifier {
  @override
  PreferencesState build() => PreferencesState(values: Preferences());

  @override
  Future<void> update(PreferenceChanges changes) async {
    state = PreferencesState(
      values: state.values.copyWith(
        hideAlertContent:
            changes.hideAlertContent ?? state.values.hideAlertContent,
        notificationAlerts:
            changes.notificationAlerts ?? state.values.notificationAlerts,
        callAlerts: changes.callAlerts ?? state.values.callAlerts,
      ),
    );
  }
}

class _Sink extends NoopSystemNotificationSink {
  const _Sink(this.supported, this.granted, this.callChannel);
  final bool granted, callChannel;
  final bool supported;
  @override
  Future<SystemNotificationStatus> status() async => SystemNotificationStatus(
    supported: supported,
    permissionGranted: granted,
    callChannelEnabled: callChannel,
  );
}

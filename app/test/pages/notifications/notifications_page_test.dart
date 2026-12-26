import 'package:adb/adb.dart' show AdbCancellation;
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_notifications.dart';
import 'package:fscrcpy/core/devices/device_observation.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/lifecycle/app_snapshot_notifier.dart';
import 'package:fscrcpy/core/lifecycle/models/app_state.dart';
import 'package:fscrcpy/core/notifications/system_notification_sink.dart';
import 'package:fscrcpy/core/notifications/system_notification_sink_provider.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/notifications/notifications_page.dart';
import 'package:fscrcpy/styles/theme.dart';

import '../../support/fixed_state.dart';

void main() {
  testWidgets('通知页只列通知，不要求开启系统提醒', (tester) async {
    await _showNotifications(tester, observing: true);

    expect(find.text('没有当前通知'), findsOneWidget);
    expect(find.textContaining('系统提醒'), findsNothing);
  });

  testWidgets('同步停用后只给恢复这一个动作', (tester) async {
    await _showNotifications(tester, observing: false);

    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text('在手机上查看'), findsNothing);
  });
}

Future<void> _showNotifications(
  WidgetTester tester, {
  required bool observing,
}) async {
  const device = DeviceSnapshot(id: 'device', status: .connected);
  final source = _Notifications(observing);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        runtimeEventsProvider.overrideWithValue(const Stream.empty()),
        recoveryStateProvider.overrideWith(FixedRecovery.new),
        appSnapshotProvider.overrideWithValue(AppState(loading: false)),
        systemNotificationSinkProvider.overrideWithValue(
          const NoopSystemNotificationSink(),
        ),
        preferencesProvider.overrideWith(() => FixedPreferences(Preferences())),
        deviceNotificationsProvider.overrideWithValue(source),
        deviceObservationProvider.overrideWithValue(source),
      ],
      child: MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: const NotificationsPage(device: device),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _Notifications implements DeviceNotifications, DeviceObservation {
  _Notifications(this.observing);
  final bool observing;

  @override
  Future<DeviceNotificationsSnapshot> readNotifications(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => DeviceNotificationsSnapshot(
    deviceId: deviceId,
    status: observing ? .available : .stopped,
    live: observing,
    observationEnabled: observing,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

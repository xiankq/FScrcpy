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
  // 防回归：Windows、Linux 没有系统提醒，「开启系统提醒」一直显示，点了只提示不支持，
  // 还把「通知提醒」偏好悄悄改成开启。
  testWidgets('主控不支持系统提醒时不显示「开启系统提醒」', (tester) async {
    await _showNotifications(tester, alerts: const SystemNotificationStatus());

    expect(find.text('开启系统提醒'), findsNothing);
  });

  testWidgets('系统提醒可用但尚未允许时显示「开启系统提醒」', (tester) async {
    await _showNotifications(
      tester,
      alerts: const SystemNotificationStatus(
        supported: true,
        permissionGranted: false,
        canRequest: true,
        canOpenSettings: true,
      ),
    );

    expect(find.text('开启系统提醒'), findsOneWidget);
  });
}

Future<void> _showNotifications(
  WidgetTester tester, {
  required SystemNotificationStatus alerts,
}) async {
  const device = DeviceSnapshot(id: 'device', status: .connected);
  final source = _Notifications();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        runtimeEventsProvider.overrideWithValue(const Stream.empty()),
        recoveryStateProvider.overrideWith(FixedRecovery.new),
        appSnapshotProvider.overrideWithValue(AppState(loading: false)),
        systemNotificationSinkProvider.overrideWithValue(_Sink(alerts)),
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
  @override
  Future<DeviceNotificationsSnapshot> readNotifications(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => DeviceNotificationsSnapshot(
    deviceId: deviceId,
    status: .available,
    live: true,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Sink extends NoopSystemNotificationSink {
  const _Sink(this.current);
  final SystemNotificationStatus current;
  @override
  Future<SystemNotificationStatus> status() async => current;
}

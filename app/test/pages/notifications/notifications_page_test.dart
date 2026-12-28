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
  for (final (status, title, canOpen)
      in <(DeviceNotificationAvailability, String, bool)>[
        (.checking, '正在检查', false),
        (.starting, '正在启动', false),
        (.needsSetup, '通知访问需要设置', true),
        (.limited, '通知同步受限', true),
        (.unknown, '没能读取手机通知', true),
      ]) {
    testWidgets('通知列表为空时按 $status 显示下一步', (tester) async {
      await _showNotifications(tester, status: status);
      expect(find.text(title), findsOneWidget);
      expect(find.text('打开手机屏幕'), canOpen ? findsOneWidget : findsNothing);
      expect(
        find.textContaining('可以刷新列表'),
        status == .unknown ? findsOneWidget : findsNothing,
      );
      expect(find.text('手机上没有通知'), findsNothing);
    });
  }

  testWidgets('通知页只列通知，不要求开启系统提醒', (tester) async {
    await _showNotifications(tester, status: .available);

    expect(find.text('手机上没有通知'), findsOneWidget);
    expect(find.textContaining('系统提醒'), findsNothing);
  });

  testWidgets('同步停用后只给恢复这一个动作', (tester) async {
    await _showNotifications(tester, status: .stopped);

    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text('开启通知与来电'), findsOneWidget);
    expect(find.textContaining('刷新列表'), findsNothing);
    expect(find.text('打开手机屏幕'), findsNothing);
  });
}

Future<void> _showNotifications(
  WidgetTester tester, {
  required DeviceNotificationAvailability status,
}) async {
  const device = DeviceSnapshot(id: 'device', status: .connected);
  final source = _Notifications(status);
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
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

class _Notifications implements DeviceNotifications, DeviceObservation {
  _Notifications(this.status);
  final DeviceNotificationAvailability status;

  @override
  Future<DeviceNotificationsSnapshot> readNotifications(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => DeviceNotificationsSnapshot(
    deviceId: deviceId,
    status: status,
    live: status == .available,
    observationEnabled: status != .stopped,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

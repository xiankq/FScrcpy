import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:fscrcpy/core/notifications/models/system_notice.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/lifecycle/app_snapshot_notifier.dart';
import 'package:fscrcpy/core/notifications/system_notifications.dart';
import 'package:fscrcpy/core/notifications/system_notification_sink_provider.dart';
import 'package:fscrcpy/core/notifications/models/system_notification_snapshot.dart';

/// 界面拥有提醒订阅、展示与销毁；provider 只提供可替换的系统能力。
SystemNotifications useSystemNotifications(
  BuildContext context,
  WidgetRef ref,
) {
  final shared = context
      .dependOnInheritedWidgetOfExactType<SystemNotificationsScope>()
      ?.notifications;
  final events = ref.watch(runtimeEventsProvider);
  final sink = ref.watch(systemNotificationSinkProvider);
  final notifications = useMemoized(
    () =>
        shared ??
        SystemNotifications(
          events: events,
          sink: sink,
          current: () =>
              context.mounted &&
              identical(ref.read(runtimeEventsProvider), events) &&
              identical(ref.read(systemNotificationSinkProvider), sink),
          readSnapshot: () {
            final snapshot = ref.read(appSnapshotProvider);
            return SystemNotificationSnapshot(
              devices: snapshot.devices,
              settings: snapshot.settings,
              loading: snapshot.loading,
              reconciliationPending: snapshot.reconciliationPending,
            );
          },
        ),
    [shared, events, sink],
  );
  ref.listen(
    appSnapshotProvider.select(
      (state) => (
        state.devices,
        state.settings,
        state.loading,
        state.reconciliationPending,
      ),
    ),
    (_, next) {
      if (shared == null) notifications.configure();
    },
  );
  useEffect(() {
    if (shared != null) return null;
    unawaited(notifications.initialize());
    return notifications.dispose;
  }, [shared, notifications]);
  return notifications;
}

class SystemNotificationsScope extends InheritedWidget {
  const SystemNotificationsScope({
    super.key,
    required this.notifications,
    required super.child,
  });
  final SystemNotifications notifications;
  @override
  bool updateShouldNotify(SystemNotificationsScope oldWidget) =>
      notifications != oldWidget.notifications;
}

/// 工作台和设置页共用授权流程。离开应用去设置时，返回后需再次核对渠道。
Future<bool> requestAlertPermission(
  BuildContext context,
  SystemNotifications alerts,
  SystemNotificationKind kind, {
  bool includeCalls = false,
  required VoidCallback onSettingsOpened,
}) async {
  final permission = await alerts.ensurePermission(
    kind,
    includeCalls: includeCalls,
  );
  if (!context.mounted) return false;
  switch (permission) {
    case .granted:
      return true;
    case .needsSettings:
      if (await confirm(
            context,
            (l10n) => l10n.settingsAlertsNotAllowedTitle,
            (l10n) => l10n.settingsAlertsNotAllowedMessage,
            action: (l10n) => l10n.settingsOpenSettingsAction,
          ) &&
          context.mounted) {
        final opened = await alerts.openSettings();
        if (!context.mounted) return false;
        if (opened) {
          onSettingsOpened();
        } else {
          feedback(
            context,
            context.l10n.settingsOpenNotificationSettingsFailed,
          );
        }
      }
      return false;
    case .unavailable:
      final reason = alerts.status.reason;
      feedback(
        context,
        reason == null
            ? context.l10n.settingsAlertsNotAllowedYet
            : context.text(reason),
      );
      return false;
  }
}

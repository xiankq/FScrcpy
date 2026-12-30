import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/notifications/models/system_notice.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/widgets/system_notifications.dart';

import 'widgets/settings_row.dart';

class AlertsPage extends HookConsumerWidget {
  const AlertsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    final settings = preferences.values;
    final alerts = useSystemNotifications(context, ref);
    useStream(alerts.changes);
    final busy = useValueNotifier(false, [alerts]);
    useValueListenable(busy);
    final owner = ref.watch(preferencesProvider.notifier);
    bool current() =>
        context.mounted &&
        identical(owner, ref.read(preferencesProvider.notifier));
    Future<void> update(Future<void> Function() operation) async {
      if (busy.value) return;
      busy.value = true;
      try {
        await operation();
      } catch (error) {
        if (context.mounted && current()) {
          feedback(
            context,
            failureMessage(error, fallback: context.l10n.settingsSaveFailed),
          );
        }
      } finally {
        if (current()) busy.value = false;
      }
    }

    Future<void> save(PreferenceChanges changes) =>
        ref.read(preferencesProvider.notifier).update(changes);

    // 用户打开提醒开关、被带去系统设置后，回到前台时再核对一次，允许了就替用户开启。
    final pendingAlert = useRef<SystemNotificationKind?>(null);

    Future<void> setAlert(bool enabled, {required bool isCall}) =>
        update(() async {
          final kind = isCall
              ? SystemNotificationKind.call
              : SystemNotificationKind.notification;
          if (enabled) {
            final allowed = await requestAlertPermission(
              context,
              alerts,
              kind,
              onSettingsOpened: () => pendingAlert.value = kind,
            );
            if (!allowed || !context.mounted || !current()) return;
          }
          await save(
            isCall
                ? PreferenceChanges(callAlerts: enabled)
                : PreferenceChanges(notificationAlerts: enabled),
          );
        });

    useEffect(() {
      final listener = AppLifecycleListener(
        onResume: () async {
          final kind = pendingAlert.value;
          pendingAlert.value = null;
          if (kind == null) {
            alerts.refreshStatus();
            return;
          }
          final status = await alerts.refreshStatus();
          if (context.mounted && current() && status.allows(kind)) {
            await setAlert(true, isCall: kind == .call);
          }
        },
      );
      return listener.dispose;
    }, [alerts, owner]);

    final enabled = !busy.value && preferences.error == null;
    final alertStatus = alerts.status;
    return PageFrame(
      title: context.l10n.settingsSystemAlertsSection,
      child: GroupedListView(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        children: [
          if (preferences.error case final error?)
            StateNote(context.text(error)),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.bell,
                title: context.l10n.settingsNotificationAlertsTitle,
                trailing: ConnectSwitch(
                  value: settings.notificationAlerts,
                  onChanged:
                      enabled &&
                          (alertStatus.supported || settings.notificationAlerts)
                      ? (value) => setAlert(value, isCall: false)
                      : null,
                ),
              ),
              SettingsRow(
                icon: LucideIcons.phone,
                title: context.l10n.settingsCallAlertsTitle,
                trailing: ConnectSwitch(
                  value: settings.callAlerts,
                  onChanged:
                      enabled && (alertStatus.supported || settings.callAlerts)
                      ? (value) => setAlert(value, isCall: true)
                      : null,
                ),
              ),
              if (settings.notificationAlerts)
                SettingsRow(
                  icon: LucideIcons.eyeOff,
                  title: context.l10n.settingsHideAlertContentTitle,
                  subtitle: context.l10n.settingsHideAlertContentHint,
                  trailing: ConnectSwitch(
                    value: settings.hideAlertContent,
                    onChanged: enabled
                        ? (value) => update(
                            () => save(
                              PreferenceChanges(hideAlertContent: value),
                            ),
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

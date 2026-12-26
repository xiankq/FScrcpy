import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/system_notifications.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 在通知页按需选择本机提醒，未选的渠道不申请权限。
class AlertsOffer extends HookConsumerWidget {
  const AlertsOffer({super.key, required this.device});

  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = useSystemNotifications(context, ref);
    useStream(alerts.changes);
    final wanted = ref.watch(
      preferencesProvider.select(
        (state) =>
            state.error == null &&
            !state.values.alertsOffered &&
            !state.values.notificationAlerts &&
            !state.values.callAlerts,
      ),
    );
    final expanded = useState(false);
    final notify = useState(true);
    final calls = useState(false);
    final hideContent = useState(
      ref.read(preferencesProvider).values.hideAlertContent,
    );
    final busy = useState(false);
    final pending = useRef(false);
    // 主控没有系统提醒时不问。
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);

    Future<void> choose(bool enable, {bool resumed = false}) async {
      busy.value = true;
      try {
        pending.value = false;
        if (resumed) {
          final status = await alerts.refreshStatus();
          if (!context.mounted ||
              (notify.value && !status.allows(.notification)) ||
              (calls.value && !status.allows(.call))) {
            return;
          }
        } else if (enable) {
          final allowed = await requestAlertPermission(
            context,
            alerts,
            notify.value ? .notification : .call,
            includeCalls: notify.value && calls.value,
            onSettingsOpened: () => pending.value = true,
          );
          if (!allowed || !context.mounted) return;
        }
        await ref
            .read(preferencesProvider.notifier)
            .update(
              PreferenceChanges(
                alertsOffered: true,
                notificationAlerts: enable && notify.value ? true : null,
                callAlerts: enable && calls.value ? true : null,
                hideAlertContent: enable && notify.value
                    ? hideContent.value
                    : null,
              ),
            );
      } catch (error) {
        if (context.mounted) {
          feedback(
            context,
            failureMessage(error, fallback: context.l10n.settingsSaveFailed),
          );
        }
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    useEffect(() {
      final listener = AppLifecycleListener(
        onResume: () async {
          if (pending.value && wanted && !busy.value) {
            await choose(true, resumed: true);
          }
        },
      );
      return listener.dispose;
    }, [alerts, wanted]);
    if (!wanted || device.status != .connected || !alerts.status.supported) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: DesignTokens.spacingMd),
      child: ContentPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DesignTokens.spacingXs,
          children: [
            if (!expanded.value)
              AppButton(
                role: AppButtonRole.text,
                size: AppButtonSize.section,
                label: context.l10n.settingsSystemAlertsSection,
                onPressed: () => expanded.value = true,
              )
            else ...[
              Text(context.l10n.devicesAlertsOfferTitle, style: type.headline),
              Text(
                context.l10n.devicesAlertsOfferMessage,
                style: type.subheadline.copyWith(color: colors.textSecondary),
              ),
              const SizedBox(height: DesignTokens.spacingXs),
              ConnectSwitchRow(
                title: Text(context.l10n.settingsNotificationAlertsTitle),
                value: notify.value,
                onChanged: busy.value || pending.value
                    ? null
                    : (v) => notify.value = v,
              ),
              ConnectSwitchRow(
                title: Text(context.l10n.settingsCallAlertsTitle),
                value: calls.value,
                onChanged: busy.value || pending.value
                    ? null
                    : (v) => calls.value = v,
              ),
              if (notify.value)
                ConnectSwitchRow(
                  title: Text(context.l10n.settingsHideAlertContentTitle),
                  value: hideContent.value,
                  onChanged: busy.value || pending.value
                      ? null
                      : (v) => hideContent.value = v,
                ),
              Wrap(
                spacing: DesignTokens.spacingSm,
                runSpacing: DesignTokens.spacingSm,
                children: [
                  AppButton(
                    size: AppButtonSize.section,
                    onPressed: busy.value || (!calls.value && !notify.value)
                        ? null
                        : () => choose(true),
                    label: context.l10n.devicesAlertsOfferAccept,
                  ),
                  AppButton(
                    size: AppButtonSize.section,
                    role: AppButtonRole.text,
                    onPressed: busy.value ? null : () => choose(false),
                    label: context.l10n.devicesAlertsOfferDecline,
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

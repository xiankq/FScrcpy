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
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/system_notifications.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 第一次连上手机后问一次要不要提醒，选过就不再出现；以后在设置里改。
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
              !status.allows(.notification) ||
              !status.allows(.call)) {
            return;
          }
        } else if (enable) {
          final allowed = await requestAlertPermission(
            context,
            alerts,
            .notification,
            includeCalls: true,
            onSettingsOpened: () => pending.value = true,
          );
          if (!allowed || !context.mounted) return;
        }
        await ref
            .read(preferencesProvider.notifier)
            .update(
              PreferenceChanges(
                alertsOffered: true,
                notificationAlerts: enable ? true : null,
                callAlerts: enable ? true : null,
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
      padding: const EdgeInsets.only(top: DesignTokens.spacingMd),
      child: ContentPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: DesignTokens.spacingXs,
          children: [
            Text(context.l10n.devicesAlertsOfferTitle, style: type.headline),
            Text(
              context.l10n.devicesAlertsOfferMessage,
              style: type.subheadline.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: DesignTokens.spacingXs),
            Wrap(
              spacing: DesignTokens.spacingSm,
              runSpacing: DesignTokens.spacingSm,
              children: [
                AppButton(
                  size: AppButtonSize.section,
                  onPressed: busy.value ? null : () => choose(true),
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
        ),
      ),
    );
  }
}

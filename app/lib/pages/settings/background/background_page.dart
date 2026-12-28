import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/platform/background_control.dart';
import 'package:fscrcpy/core/platform/background_status_provider.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/core/platform/system_settings.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/widgets/system_notifications.dart';

import '../widgets/settings_row.dart';

/// 后台运行详情：显示系统给出的后台状态，并把用户直接带到要改的系统设置页。
/// 从这里离开去改电池或自启动设置后，回到前台时重新检查，并在用户开着「后台保持」时自动重新开启。
class BackgroundPage extends HookConsumerWidget {
  const BackgroundPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final background = ref.watch(backgroundStatusProvider);
    final keepAlive = ref.watch(
      preferencesProvider.select((state) => state.values.backgroundKeepAlive),
    );
    final settings = ref.watch(systemSettingsProvider);
    final alerts = useSystemNotifications(context, ref);
    useStream(alerts.changes);
    final status = alerts.status;
    // 只有从本页打开电池或自启动设置后回来，才自动重新开启后台保持。
    final returningFromSettings = useRef(false);
    final restarting = useValueNotifier(false);
    useListenable(restarting);

    Future<void> restart() async {
      if (restarting.value) return;
      restarting.value = true;
      try {
        // 保存偏好会以用户操作的身份重新申请后台保持，同时清除之前的停止记录。
        await ref
            .read(preferencesProvider.notifier)
            .update(PreferenceChanges(backgroundKeepAlive: true));
        ref.invalidate(backgroundStatusProvider);
      } catch (error) {
        if (context.mounted) {
          feedback(
            context,
            failureMessage(
              error,
              fallback: context.l10n.settingsRestartKeepAliveFailed,
            ),
            tone: BannerTone.error,
          );
        }
      } finally {
        if (context.mounted) restarting.value = false;
      }
    }

    final changing = useState(false);
    Future<void> setKeepAlive(bool enabled) async {
      if (changing.value) return;
      changing.value = true;
      try {
        final result = await ref
            .read(backgroundControlProvider)
            .requestBackground(
              enabled: enabled,
              askNotificationPermission: enabled,
            );
        if (!context.mounted) return;
        ref.invalidate(backgroundStatusProvider);
        if (enabled && (result.requested == false || result.stopped)) {
          feedback(context, context.l10n.settingsBackgroundUnavailable);
          return;
        }
        await ref
            .read(preferencesProvider.notifier)
            .update(PreferenceChanges(backgroundKeepAlive: enabled));
      } catch (error) {
        if (context.mounted) {
          feedback(
            context,
            failureMessage(error, fallback: context.l10n.settingsSaveFailed),
            tone: BannerTone.error,
          );
        }
      } finally {
        if (context.mounted) changing.value = false;
      }
    }

    Future<void> refresh() async {
      alerts.refreshStatus();
      ref.invalidate(backgroundStatusProvider);
      if (!returningFromSettings.value) return;
      returningFromSettings.value = false;
      final BackgroundStatus next;
      try {
        next = await ref.read(backgroundStatusProvider.future);
      } catch (_) {
        // 读取失败由状态行显示「无法读取后台运行状态」，用户可点按重试。
        return;
      }
      if (!context.mounted) return;
      if (ref.read(preferencesProvider).values.backgroundKeepAlive &&
          next.supported &&
          !next.running &&
          next.connectionRequested != true) {
        await restart();
      }
    }

    useEffect(() {
      final listener = AppLifecycleListener(onResume: refresh);
      return listener.dispose;
    }, [alerts]);

    Future<void> openSettings(SystemSettingsPage page) async {
      try {
        final opened = await settings.open(page);
        if (!context.mounted) return;
        if (opened) {
          returningFromSettings.value = true;
        } else {
          feedback(context, context.l10n.settingsOpenSystemPageFailed);
        }
      } catch (error) {
        if (context.mounted) {
          feedback(
            context,
            failureMessage(
              error,
              fallback: context.l10n.settingsOpenSystemPageFailed,
            ),
            tone: BannerTone.error,
          );
        }
      }
    }

    Future<void> allowNotifications() async {
      final permission = await alerts.ensurePermission(.notification);
      if (!context.mounted) return;
      switch (permission) {
        case .granted:
          // 已允许时点按进入系统通知设置，查看各渠道的开关。
          if (!await alerts.openSettings() && context.mounted) {
            feedback(
              context,
              context.l10n.settingsOpenNotificationSettingsFailed,
            );
          }
        case .needsSettings:
          if (!await confirm(
                context,
                (AppLocalizations l10n) =>
                    l10n.settingsNotificationsNotAllowedTitle,
                (AppLocalizations l10n) =>
                    l10n.settingsNotificationsNotAllowedMessage,
                action: (AppLocalizations l10n) =>
                    l10n.settingsOpenSettingsAction,
              ) ||
              !context.mounted) {
            return;
          }
          if (!await alerts.openSettings() && context.mounted) {
            feedback(
              context,
              context.l10n.settingsOpenNotificationSettingsFailed,
            );
          }
        case .unavailable:
          feedback(context, switch (alerts.status.reason) {
            final reason? => context.text(reason),
            null => context.l10n.settingsSystemAlertsUnavailable,
          });
      }
    }

    final data = background.value;
    final stopped =
        data != null &&
        data.supported &&
        keepAlive &&
        !data.running &&
        data.connectionRequested != true;
    final battery = data?.batteryRestricted;
    return PageFrame(
      title: context.l10n.settingsBackgroundRunTitle,
      actions: [
        GlassActionIcon(
          tooltip: context.l10n.settingsRecheckTooltip,
          icon: AppRefreshIcon(refreshing: background.isLoading),
          onPressed: refresh,
        ),
      ],
      child: GroupedListView(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        children: [
          SettingsGroup(
            children: [
              if (data != null)
                SettingsRow(
                  icon: LucideIcons.shieldCheck,
                  title: data.supported
                      ? context.l10n.settingsAllowBackground
                      : data.title,
                  // 平台说明要完整显示（桌面会写到托盘怎么退出）。
                  subtitle: data.reason,
                  // 桌面和 iOS 由系统决定，没有可切换的开关。
                  trailing: data.supported
                      ? ConnectSwitch(
                          value: keepAlive,
                          onChanged:
                              !changing.value && (data.canRequest || keepAlive)
                              ? setKeepAlive
                              : null,
                        )
                      : null,
                )
              else
                SettingsRow(
                  icon: LucideIcons.shieldCheck,
                  title: background.hasError
                      ? context.l10n.settingsBackgroundStatusUnreadable
                      : context.l10n.settingsCheckingBackground,
                  onTap: background.hasError ? refresh : null,
                ),
              if (stopped)
                SettingsRow(
                  icon: AppIcons.refresh,
                  title: restarting.value
                      ? context.l10n.settingsRestarting
                      : context.l10n.settingsRestartKeepAlive,
                  onTap: restarting.value ? null : restart,
                ),
            ],
          ),
          if (data != null && data.supported && battery != null) ...[
            SectionTitle(context.l10n.settingsSystemLimitsSection),
            SettingsGroup(
              children: [
                SettingsRow(
                  icon: LucideIcons.batteryWarning,
                  title: context.l10n.settingsBatteryUsageTitle,
                  subtitle: battery
                      ? context.l10n.settingsBatteryRestrictedHint
                      : null,
                  value: battery
                      ? context.l10n.settingsRestricted
                      : context.l10n.settingsUnrestricted,
                  onTap: battery && settings.canOpen(.batteryOptimization)
                      ? () => openSettings(.batteryOptimization)
                      : null,
                ),
                if (data.autostartSettings && settings.canOpen(.autostart))
                  SettingsRow(
                    icon: LucideIcons.power,
                    title: context.l10n.settingsAutostartTitle,
                    subtitle: context.l10n.settingsAutostartHint,
                    onTap: () => openSettings(.autostart),
                  ),
              ],
            ),
          ],
          SectionTitle(context.l10n.settingsSystemAlertsSection),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.bell,
                title: context.l10n.settingsAlertPermissionTitle,
                value: switch (status.permissionGranted) {
                  true => context.l10n.settingsAllowed,
                  false => context.l10n.settingsNotAllowed,

                  null => null,
                },
                onTap: status.canOpenSettings ? allowNotifications : null,
              ),
            ],
          ),
          if (status.reason case final reason?) StateNote(context.text(reason)),
        ],
      ),
    );
  }
}

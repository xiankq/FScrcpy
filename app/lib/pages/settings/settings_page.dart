import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/locale.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/core/notifications/models/system_notice.dart';
import 'package:scrcpy_connect/core/platform/background_status_provider.dart';
import 'package:scrcpy_connect/core/platform/models/background_status.dart';
import 'package:scrcpy_connect/core/platform/platform_capabilities_provider.dart';
import 'package:scrcpy_connect/core/settings/models/preferences.dart';
import 'package:scrcpy_connect/core/settings/preferences_notifier.dart';
import 'package:scrcpy_connect/core/settings/settings_capabilities_provider.dart';
import 'package:scrcpy_connect/router/app_router.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/widgets/choice_picker.dart';
import 'package:scrcpy_connect/widgets/dialogs.dart';
import 'package:scrcpy_connect/widgets/form_controls.dart';
import 'package:scrcpy_connect/widgets/glass/glass_preferences.dart';
import 'package:scrcpy_connect/widgets/grouped_list.dart';
import 'package:scrcpy_connect/widgets/list_icon_badge.dart';
import 'package:scrcpy_connect/widgets/list_row.dart';
import 'package:scrcpy_connect/widgets/page_frame.dart';
import 'package:scrcpy_connect/widgets/section_title.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';
import 'package:scrcpy_connect/widgets/system_notifications.dart';

import 'widgets/settings_row.dart';

class SettingsPage extends HookConsumerWidget {
  const SettingsPage({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    final settings = preferences.values;
    final owner = ref.watch(settingsManagementProvider);
    final controller = ref.watch(backgroundControlProvider);
    final background = ref.watch(backgroundStatusProvider);
    final alerts = useSystemNotifications(context, ref);
    useStream(alerts.changes);
    final infoReader = ref.watch(appInfoReaderProvider);
    final info = useFuture(useMemoized(infoReader, [infoReader]));
    final busy = useValueNotifier(false, [owner, controller, alerts]);
    useValueListenable(busy);

    bool current() =>
        context.mounted &&
        identical(owner, ref.read(settingsManagementProvider)) &&
        identical(controller, ref.read(backgroundControlProvider));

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
            final permission = await alerts.ensurePermission(kind);
            if (!context.mounted || !current()) return;
            switch (permission) {
              case .granted:
                break;
              case .needsSettings:
                if (!await confirm(
                      context,
                      context.l10n.settingsAlertsNotAllowedTitle,
                      context.l10n.settingsAlertsNotAllowedMessage,
                      action: context.l10n.settingsOpenSettingsAction,
                    ) ||
                    !context.mounted ||
                    !current()) {
                  return;
                }
                if (await alerts.openSettings()) {
                  pendingAlert.value = kind;
                } else if (context.mounted && current()) {
                  feedback(
                    context,
                    context.l10n.settingsOpenNotificationSettingsFailed,
                  );
                }
                return;
              case .unavailable:
                final reason = alerts.status.reason;
                feedback(
                  context,
                  reason.isEmpty
                      ? context.l10n.settingsAlertsNotAllowedYet
                      : reason,
                );
                return;
            }
          }
          await save(
            isCall
                ? PreferenceChanges(callAlerts: enabled)
                : PreferenceChanges(notificationAlerts: enabled),
          );
        });

    Future<void> setBackground(bool enabled) => update(() async {
      final result = await controller.requestBackground(
        enabled: enabled,
        askNotificationPermission: enabled,
      );
      if (!context.mounted || !current()) return;
      ref.invalidate(backgroundStatusProvider);
      if (enabled && (result.requested == false || result.stopped)) {
        feedback(context, context.l10n.settingsBackgroundUnavailable);
        return;
      }
      await save(PreferenceChanges(backgroundKeepAlive: enabled));
    });

    useEffect(() {
      final listener = AppLifecycleListener(
        onResume: () async {
          ref.invalidate(backgroundStatusProvider);
          final kind = pendingAlert.value;
          pendingAlert.value = null;
          if (kind == null) {
            alerts.refreshStatus();
            return;
          }
          final status = await alerts.refreshStatus();
          final channel = kind == .call
              ? status.callChannelEnabled
              : status.notificationChannelEnabled;
          if (status.permissionGranted == true && channel != false) {
            await setAlert(true, isCall: kind == .call);
          }
        },
      );
      return listener.dispose;
    }, [alerts, owner, controller]);

    final enabled = !busy.value && preferences.error == null;
    final status = background.value;
    final alertStatus = alerts.status;
    // 外观分段与标题同行；大字时放不下，移到行下方。
    // 英文分段更宽，窄屏上同样移到行下方，避免标题被挤断。
    final chinese = Localizations.localeOf(context).languageCode == 'zh';
    final inlineAppearance =
        MediaQuery.textScalerOf(context)
                .scale(DesignTokens.typographyBodyFontSize) <=
            DesignTokens.typographyBodyFontSize * 1.3 &&
        (chinese || MediaQuery.sizeOf(context).width >= 440);
    final appearance = ConnectSegmentedControl<Appearance>(
      compact: inlineAppearance,
      options: [
        (Appearance.system, context.l10n.settingsAppearanceSystem),
        (Appearance.light, context.l10n.settingsAppearanceLight),
        (Appearance.dark, context.l10n.settingsAppearanceDark),
      ],
      selected: settings.appearance,
      onSelected: enabled
          ? (next) => update(() => save(PreferenceChanges(appearance: next)))
          : null,
    );
    // 未选择过时使用本平台的默认档位，不单独提供「跟随平台」选项。
    final effectiveGlass = settings.glassEffects == GlassEffects.automatic
        ? platformGlassEffects(Theme.of(context).platform)
        : settings.glassEffects;
    Future<void> chooseGlassEffects() async {
      final selected = await showChoicePicker<GlassEffects>(
        context: context,
        title: context.l10n.settingsGlassTitle,
        options: const [
          GlassEffects.premium,
          GlassEffects.standard,
          GlassEffects.off,
        ],
        label: _glassEffectsLabel,
        isSelected: (mode) => effectiveGlass == mode,
      );
      if (selected == null || selected == effectiveGlass || !current()) {
        return;
      }
      await update(() => save(PreferenceChanges(glassEffects: selected)));
    }

    String languageLabel(AppLanguage language) => switch (language) {
      AppLanguage.system => context.l10n.languageSystem,
      AppLanguage.zh => context.l10n.languageZh,
      AppLanguage.en => context.l10n.languageEn,
    };
    Future<void> chooseLanguage() async {
      final selected = await showChoicePicker<AppLanguage>(
        context: context,
        title: context.l10n.languageTitle,
        options: AppLanguage.values,
        label: languageLabel,
        isSelected: (language) => settings.language == language,
      );
      if (selected == null || selected == settings.language || !current()) {
        return;
      }
      await update(() => save(PreferenceChanges(language: selected)));
    }

    void openBackground() => const BackgroundRoute().push<void>(context);
    return PageFrame(
      root: embedded,
      title: context.l10n.settingsTitle,
      child: GroupedListView(
        padding: const EdgeInsets.fromLTRB(
          DesignTokens.componentPagePadding,
          0,
          DesignTokens.componentPagePadding,
          DesignTokens.componentPagePadding,
        ),
        children: [
          if (preferences.error case final error?) StateNote(error),
          SectionTitle(context.l10n.settingsPreferencesSection, first: true),
          SettingsGroup(
            children: [
              if (inlineAppearance)
                SettingsRow(
                  icon: LucideIcons.sun,
                  color: FunctionTone.display,
                  title: context.l10n.settingsAppearanceTitle,
                  trailing: SizedBox(
                    width: Localizations.localeOf(context).languageCode == 'zh'
                        ? _appearanceSegmentsWidth
                        : _appearanceSegmentsWidthLatin,
                    child: appearance,
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SettingsRow(
                      icon: LucideIcons.sun,
                      color: FunctionTone.display,
                      title: context.l10n.settingsAppearanceTitle,
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        tileRowSeparatorIndent,
                        0,
                        DesignTokens.componentListRowPadding,
                        DesignTokens.spacingMd,
                      ),
                      child: appearance,
                    ),
                  ],
                ),
              SettingsRow(
                icon: LucideIcons.languages,
                color: FunctionTone.display,
                title: context.l10n.languageTitle,
                value: languageLabel(settings.language),
                onTap: enabled ? chooseLanguage : null,
              ),
              SettingsRow(
                icon: LucideIcons.droplet,
                color: FunctionTone.display,
                title: context.l10n.settingsGlassTitle,
                value: _glassEffectsLabel(effectiveGlass),
                onTap: enabled ? chooseGlassEffects : null,
              ),
              SettingsRow(
                icon: LucideIcons.coffee,
                title: context.l10n.settingsKeepAliveTitle,
                enabled: status?.supported != false || _runsInTray(status),
                // 桌面没有开关：关闭主窗口后进程留在托盘或菜单栏，一直保持。
                value: status?.supported == false
                    ? _runsInTray(status)
                          ? context.l10n.settingsKeepAliveAlways
                          : context.l10n.settingsUnsupported
                    : null,
                trailing: status?.supported == false
                    ? null
                    : ConnectSwitch(
                        value: settings.backgroundKeepAlive,
                        onChanged:
                            enabled &&
                                status?.supported == true &&
                                (status!.canRequest ||
                                    settings.backgroundKeepAlive)
                            ? setBackground
                            : null,
                      ),
              ),
              SettingsRow(
                icon: LucideIcons.bell,
                color: FunctionTone.notification,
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
                color: FunctionTone.connection,
                title: context.l10n.settingsCallAlertsTitle,
                trailing: ConnectSwitch(
                  value: settings.callAlerts,
                  onChanged:
                      enabled && (alertStatus.supported || settings.callAlerts)
                      ? (value) => setAlert(value, isCall: true)
                      : null,
                ),
              ),
              SettingsRow(
                icon: LucideIcons.shieldCheck,
                title: context.l10n.settingsBackgroundRunTitle,
                onTap: openBackground,
              ),
            ],
          ),
          SectionTitle(context.l10n.settingsLocalDataSection),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.hardDrive,
                color: FunctionTone.media,
                title: context.l10n.settingsMediaCacheTitle,
                onTap: () => const MediaCacheRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.archive,
                color: FunctionTone.archive,
                title: context.l10n.settingsDataPreferencesTitle,
                onTap: () => const DataPreferencesRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.keyRound,
                color: FunctionTone.connection,
                title: context.l10n.settingsAdbIdentityTitle,
                onTap: () => const AdbIdentityRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.scrollText,
                title: context.l10n.settingsRuntimeLogsTitle,
                onTap: () => const RuntimeLogsRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.info,
                title: context.l10n.settingsAboutTitle,
                value: info.data?.version,
                onTap: () => const AppUpdatesRoute().push<void>(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _glassEffectsLabel(GlassEffects mode) => switch (mode) {
  GlassEffects.automatic || GlassEffects.premium => l10n.settingsGlassPremium,
  GlassEffects.standard => l10n.settingsGlassStandard,
  GlassEffects.off => l10n.settingsGlassOff,
};

/// 行尾外观分段宽度：三个两字标签的紧凑分段。
const _appearanceSegmentsWidth = 156.0;

/// 英文「System / Light / Dark」比两字中文宽。
const _appearanceSegmentsWidthLatin = 212.0;

bool _runsInTray(BackgroundStatus? status) =>
    const {'macos', 'windows', 'linux'}.contains(status?.platform);

import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/notifications/models/system_notice.dart';
import 'package:fscrcpy/core/platform/background_status_provider.dart';
import 'package:fscrcpy/core/platform/models/background_status.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/core/settings/settings_capabilities_provider.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/choice_picker.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart' show EscapeToClose;
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/widgets/system_notifications.dart';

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
                      (AppLocalizations l10n) =>
                          l10n.settingsAlertsNotAllowedTitle,
                      (AppLocalizations l10n) =>
                          l10n.settingsAlertsNotAllowedMessage,
                      action: (AppLocalizations l10n) =>
                          l10n.settingsOpenSettingsAction,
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
                  reason == null
                      ? context.l10n.settingsAlertsNotAllowedYet
                      : context.text(reason),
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
    const appearances = [Appearance.system, Appearance.light, Appearance.dark];
    String appearanceLabel(AppLocalizations l10n, Appearance mode) =>
        switch (mode) {
          .system => l10n.settingsAppearanceSystem,
          .light => l10n.settingsAppearanceLight,
          .dark => l10n.settingsAppearanceDark,
        };
    Future<void> setAppearance(Appearance next) =>
        update(() => save(PreferenceChanges(appearance: next)));
    Future<void> chooseAppearance(BuildContext anchor) async {
      final next = await showChoicePicker<Appearance>(
        context: context,
        anchor: anchor,
        title: (l10n) => l10n.settingsAppearanceTitle,
        options: appearances,
        label: appearanceLabel,
        isSelected: (mode) => mode == settings.appearance,
      );
      if (next != null && next != settings.appearance && current()) {
        await setAppearance(next);
      }
    }

    // 未选择过时使用本平台的默认档位，不单独提供「跟随平台」选项。
    final effectiveGlass = settings.glassEffects == GlassEffects.automatic
        ? platformGlassEffects(Theme.of(context).platform)
        : settings.glassEffects;
    final glassMenu = useMemoized(liquid.GlassMenuController.new);
    Future<void> chooseGlassEffects(GlassEffects selected) async {
      if (selected == effectiveGlass || !current()) return;
      await update(() => save(PreferenceChanges(glassEffects: selected)));
    }

    String languageLabel(AppLocalizations l10n, AppLanguage language) =>
        language == .system ? l10n.languageSystem : appLanguageName(language);
    Future<void> chooseLanguage() async {
      final selected = await showChoicePicker<AppLanguage>(
        context: context,
        title: (AppLocalizations l10n) => l10n.languageTitle,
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
          if (preferences.error case final error?)
            StateNote(context.text(error)),
          SectionTitle(context.l10n.settingsPreferencesSection, first: true),
          SettingsGroup(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final title = context.l10n.settingsAppearanceTitle;
                  final options = [
                    for (final mode in appearances)
                      (mode, appearanceLabel(context.l10n, mode)),
                  ];
                  final segments = ConnectSegmentedControl.widths(context, [
                    for (final (_, label) in options) label,
                  ], compact: true);
                  final titleWidth = _textWidth(
                    context,
                    title,
                    AppTypography.of(context).body,
                  );
                  final available =
                      constraints.maxWidth -
                      tileRowSeparatorIndent -
                      DesignTokens.componentListRowGap -
                      DesignTokens.componentListRowPadding;
                  final segmentWidth = math.min(
                    math.max(
                      segments.natural,
                      options.length * DesignTokens.componentListRowHeight +
                          2 * DesignTokens.componentSegmentedPadding,
                    ),
                    available - titleWidth * singleLineComfortScale,
                  );
                  final fitsInline = segmentWidth >= segments.minimum;
                  return SettingsRow(
                    icon: LucideIcons.sun,
                    color: FunctionTone.display,
                    title: title,
                    singleLineTitle: true,
                    value: fitsInline
                        ? null
                        : appearanceLabel(context.l10n, settings.appearance),
                    onTap: !fitsInline && enabled
                        ? () => chooseAppearance(context)
                        : null,
                    trailing: fitsInline
                        ? SizedBox(
                            width: segmentWidth,
                            child: ConnectSegmentedControl<Appearance>(
                              compact: true,
                              options: options,
                              selected: settings.appearance,
                              onSelected: enabled ? setAppearance : null,
                            ),
                          )
                        : null,
                  );
                },
              ),
              SettingsRow(
                icon: LucideIcons.languages,
                color: FunctionTone.display,
                title: context.l10n.languageTitle,
                value: languageLabel(context.l10n, settings.language),
                onTap: enabled ? chooseLanguage : null,
              ),
              liquid.GlassMenu(
                controller: glassMenu,
                menuSemanticLabel: context.l10n.settingsGlassTitle,
                autoAdjustToScreen: true,
                triggerBuilder: (context, toggle) => SettingsRow(
                  icon: LucideIcons.droplet,
                  color: FunctionTone.display,
                  title: context.l10n.settingsGlassTitle,
                  value: _glassEffectsLabel(effectiveGlass),
                  onTap: enabled ? toggle : null,
                ),
                items: [
                  for (final mode in [
                    GlassEffects.premium,
                    GlassEffects.standard,
                    GlassEffects.off,
                  ])
                    EscapeToClose(
                      autofocus: mode == GlassEffects.premium,
                      onClose: glassMenu.close,
                      child: liquid.GlassMenuItem(
                        title: _glassEffectsLabel(mode),
                        semanticsSelected: mode == effectiveGlass,
                        trailing: mode == effectiveGlass
                            ? const Icon(AppIcons.confirm)
                            : null,
                        onTap: () => chooseGlassEffects(mode),
                      ),
                    ),
                ],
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

double _textWidth(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

bool _runsInTray(BackgroundStatus? status) =>
    const {'macos', 'windows', 'linux'}.contains(status?.platform);

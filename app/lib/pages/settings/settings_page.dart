import 'dart:math' as math;

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/files/saved_copies.dart';
import 'package:path/path.dart' as p;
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
import 'package:fscrcpy/widgets/documents/document_picker.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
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
          ref.invalidate(backgroundStatusProvider);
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
                      options.length * listRowHeight +
                          2 * DesignTokens.componentSegmentedPadding,
                    ),
                    available - titleWidth * singleLineComfortScale,
                  );
                  final fitsInline = segmentWidth >= segments.minimum;
                  return SettingsRow(
                    icon: LucideIcons.sun,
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
                title: context.l10n.languageTitle,
                value: languageLabel(context.l10n, settings.language),
                onTap: enabled ? chooseLanguage : null,
              ),
              GlassMenuButton.custom(
                tooltip: context.l10n.settingsGlassTitle,
                triggerBuilder: (context, toggle) => SettingsRow(
                  icon: LucideIcons.droplet,
                  title: context.l10n.settingsGlassTitle,
                  value: _glassEffectsLabel(effectiveGlass),
                  onTap: enabled ? toggle : null,
                ),
                actions: [
                  for (final mode in [
                    GlassEffects.premium,
                    GlassEffects.standard,
                    GlassEffects.off,
                  ])
                    GlassMenuAction(
                      label: _glassEffectsLabel(mode),
                      selected: mode == effectiveGlass,
                      onPressed: () => chooseGlassEffects(mode),
                    ),
                ],
              ),
            ],
          ),
          SectionTitle(context.l10n.settingsSystemAlertsSection),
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
              SettingsRow(
                icon: LucideIcons.eyeOff,
                title: context.l10n.settingsHideAlertContentTitle,
                subtitle: context.l10n.settingsHideAlertContentHint,
                trailing: ConnectSwitch(
                  value: settings.hideAlertContent,
                  onChanged: enabled
                      ? (value) => update(
                          () =>
                              save(PreferenceChanges(hideAlertContent: value)),
                        )
                      : null,
                ),
              ),
            ],
          ),
          SectionTitle(context.l10n.settingsRunningSection),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.shieldCheck,
                title: context.l10n.settingsBackgroundRunTitle,
                value: _backgroundValue(
                  context,
                  status,
                  settings.backgroundKeepAlive,
                ),
                onTap: () => const BackgroundRoute().push<void>(context),
              ),
              if (SavedCopies.direct) const _SaveLocationRow(),
            ],
          ),
          const SizedBox(height: DesignTokens.componentListSectionGap),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.archive,
                title: context.l10n.settingsDataPreferencesTitle,
                onTap: () => const DataPreferencesRoute().push<void>(context),
              ),
            ],
          ),
          SectionTitle(context.l10n.settingsAdvancedSection),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.hardDrive,
                title: context.l10n.settingsMediaCacheTitle,
                onTap: () => const MediaCacheRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.keyRound,
                title: context.l10n.settingsAdbIdentityTitle,
                onTap: () => const AdbIdentityRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.scrollText,
                title: context.l10n.settingsRuntimeLogsTitle,
                onTap: () => const RuntimeLogsRoute().push<void>(context),
              ),
            ],
          ),
          const SizedBox(height: DesignTokens.componentListSectionGap),
          SettingsGroup(
            children: [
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

String? _backgroundValue(
  BuildContext context,
  BackgroundStatus? status,
  bool wanted,
) {
  if (status == null) return null;
  if (!status.supported) {
    return _runsInTray(status) ? context.l10n.settingsKeepAliveAlways : null;
  }
  return !wanted
      ? context.l10n.settingsBackgroundOff
      : status.running
      ? context.l10n.settingsBackgroundRunning
      : status.stopped || status.failed == true
      ? context.l10n.settingsBackgroundStopped
      : null;
}

/// 取回和截图存到哪里；只影响桌面，手机和平板固定交给系统的「下载」。
class _SaveLocationRow extends ConsumerWidget {
  const _SaveLocationRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final chosen = ref.watch(
      preferencesProvider.select((state) => state.values.saveDirectory),
    );
    Future<void> save(Future<String?> Function() pick) =>
        performAction(context, () async {
          final path = await pick();
          if (path == null || !context.mounted) return;
          await ref
              .read(preferencesProvider.notifier)
              .update(PreferenceChanges(saveDirectory: path));
        });
    return GlassMenuButton.custom(
      tooltip: context.l10n.settingsSaveLocationTitle,
      triggerBuilder: (context, toggle) => SettingsRow(
        icon: LucideIcons.folderDown,
        title: context.l10n.settingsSaveLocationTitle,
        value: chosen == null
            ? context.l10n.filesDownloads
            : p.basename(chosen),
        onTap: toggle,
      ),
      actions: [
        GlassMenuAction(
          label: context.l10n.settingsSaveLocationChoose,
          onPressed: () => save(
            () => DocumentPicker.pickLocalDirectory(
              dialogTitle: context.l10n.filesChooseSaveLocation,
            ),
          ),
        ),
        if (chosen != null)
          GlassMenuAction(
            label: context.l10n.settingsSaveLocationReset,
            onPressed: () => save(SavedCopies.directory),
          ),
      ],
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

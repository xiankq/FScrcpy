import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/platform/background_status_provider.dart';
import 'package:fscrcpy/core/platform/models/background_status.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/core/settings/settings_capabilities_provider.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/choice_picker.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/widgets/system_notifications.dart';

import 'widgets/settings_row.dart';

import 'package:fscrcpy/widgets/list_icon_badge.dart';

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

    useEffect(() {
      final listener = AppLifecycleListener(
        onResume: () => ref.invalidate(backgroundStatusProvider),
      );
      return listener.dispose;
    }, [controller]);
    final enabled = !busy.value && preferences.error == null;
    final status = background.value;
    String appearanceLabel(AppLocalizations l10n, Appearance mode) =>
        switch (mode) {
          .system => l10n.settingsAppearanceSystem,
          .light => l10n.settingsAppearanceLight,
          .dark => l10n.settingsAppearanceDark,
        };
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
              SettingsRow(
                icon: LucideIcons.sun,
                color: FunctionTone.display,
                title: context.l10n.settingsAppearanceTitle,
                value: appearanceLabel(context.l10n, settings.appearance),
                onTap: () => const AppearanceRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.languages,
                color: FunctionTone.device,
                title: context.l10n.languageTitle,
                value: languageLabel(context.l10n, settings.language),
                onTap: enabled ? chooseLanguage : null,
              ),
            ],
          ),
          const SizedBox(height: DesignTokens.componentListSectionGap),
          SettingsGroup(
            children: [
              if (alerts.status.supported ||
                  settings.notificationAlerts ||
                  settings.callAlerts)
                SettingsRow(
                  icon: LucideIcons.bell,
                  color: FunctionTone.notification,
                  title: context.l10n.settingsSystemAlertsSection,
                  onTap: () => const AlertsRoute().push<void>(context),
                ),
              SettingsRow(
                icon: LucideIcons.folderDown,
                color: FunctionTone.file,
                title: context.l10n.settingsMediaCacheTitle,
                onTap: () => const MediaCacheRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.shieldCheck,
                color: FunctionTone.connection,
                title: context.l10n.settingsBackgroundRunTitle,
                value: _backgroundValue(
                  context,
                  status,
                  settings.backgroundKeepAlive,
                ),
                onTap: () => const BackgroundRoute().push<void>(context),
              ),
            ],
          ),
          const SizedBox(height: DesignTokens.componentListSectionGap),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.archive,
                color: FunctionTone.archive,
                title: context.l10n.settingsDataPreferencesTitle,
                onTap: () => const DataPreferencesRoute().push<void>(context),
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

bool _runsInTray(BackgroundStatus? status) =>
    const {'macos', 'windows', 'linux'}.contains(status?.platform);

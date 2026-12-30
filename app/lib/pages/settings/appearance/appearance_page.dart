import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';

import '../widgets/settings_row.dart';

import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/settings/settings_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/widgets/choice_row.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/page_frame.dart';

class AppearancePage extends HookConsumerWidget {
  const AppearancePage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final source = ref.watch(settingsManagementProvider);
    final appSettings = ref.watch(
      preferencesProvider.select((state) => state.values),
    );
    Future<void> save(PreferenceChanges changes) async {
      try {
        await ref.read(preferencesProvider.notifier).update(changes);
      } catch (e) {
        if (context.mounted &&
            identical(ref.read(settingsManagementProvider), source)) {
          feedback(
            context,
            failureMessage(e, fallback: context.l10n.settingsSaveFailed),
          );
        }
      }
    }

    final effectiveGlass = appSettings.glassEffects == GlassEffects.automatic
        ? platformGlassEffects(Theme.of(context).platform)
        : appSettings.glassEffects;
    return PageFrame(
      title: context.l10n.settingsAppearanceTitle,
      child: GroupedListView(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        children: [
          SettingsGroup(
            children: [
              for (final option in [
                (
                  Appearance.light,
                  context.l10n.settingsAppearanceLight,
                  LucideIcons.sun,
                ),
                (
                  Appearance.dark,
                  context.l10n.settingsAppearanceDark,
                  LucideIcons.moon,
                ),
                (
                  Appearance.system,
                  context.l10n.settingsAppearanceSystem,

                  LucideIcons.monitor,
                ),
              ])
                ChoiceRow<Appearance>(
                  leading: ListIconBadge(icon: option.$3),
                  title: Text(option.$2),
                  value: option.$1,
                  selected: appSettings.appearance == option.$1,
                  onChanged: (mode) =>
                      save(PreferenceChanges(appearance: mode)),
                ),
            ],
          ),
          const SizedBox(height: DesignTokens.componentListSectionGap),
          SettingsGroup(
            children: [
              GlassMenuButton.custom(
                tooltip: context.l10n.settingsGlassTitle,
                triggerBuilder: (context, toggle) => SettingsRow(
                  icon: LucideIcons.droplet,
                  title: context.l10n.settingsGlassTitle,
                  value: _glassEffectsLabel(effectiveGlass),
                  onTap: toggle,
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
                      onPressed: () =>
                          save(PreferenceChanges(glassEffects: mode)),
                    ),
                ],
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

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/settings/metadata_management.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';

import '../../widgets/settings_row.dart';

class MetadataImportPreview extends HookWidget {
  const MetadataImportPreview({super.key, required this.preview});
  final SettingsImportPreview preview;
  @override
  Widget build(BuildContext context) {
    final importGlobal = useState(false);
    final duplicate = preview.alreadyImported;
    final changes = preview.globalChanges;
    return PageFrame(
      title: context.l10n.settingsImportPreviewTitle,
      onBack: () => Navigator.pop(context),
      bottom: AppButton(
        role: AppButtonRole.primary,
        expand: true,
        onPressed: () =>
            Navigator.pop(context, duplicate ? null : importGlobal.value),
        icon: AppIcons.download,
        label: duplicate
            ? context.l10n.settingsDoneAction
            : context.l10n.settingsImportRecordsAction(preview.newRecords),
      ),
      child: GroupedListView(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        children: [
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.smartphone,
                color: FunctionTone.archive,
                title: duplicate
                    ? context.l10n.settingsImportAlreadyDone
                    : context.l10n.settingsImportWillAdd(preview.newRecords),
                subtitle: duplicate
                    ? context.l10n.settingsImportLastAdded(
                        preview.receipt!.restored,
                      )
                    : null,
              ),
            ],
          ),
          if (duplicate)
            StateNote(switch (preview.preferencesStatus) {
              ImportPreferencesStatus.matchesCurrent =>
                context.l10n.settingsImportPrefsMatch,
              ImportPreferencesStatus.needsReview =>
                context.l10n.settingsImportPrefsChanged,
              _ => context.l10n.settingsImportPrefsKept,
            })
          else
            StateNote(context.l10n.settingsImportAuthNote),
          if (!duplicate && changes.isNotEmpty) ...[
            SectionTitle(context.l10n.settingsImportOptionsSection),
            SettingsGroup(
              children: [
                ConnectSwitchRow(
                  icon: AppIcons.viewOptions,
                  title: Text(context.l10n.settingsImportGlobalPrefs),
                  value: importGlobal.value,
                  onChanged: (value) => importGlobal.value = value,
                ),
                if (importGlobal.value)
                  for (final change in changes)
                    AppListRow(
                      title: Text(_preferenceName(change.key)),
                      subtitle: Text(
                        '${_preferenceValue(change.current, key: change.key)} → ${_preferenceValue(change.imported, key: change.key)}',
                      ),
                    ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

String _preferenceName(String key) =>
    {
      'appearance': l10n.settingsAppearanceTitle,
      'glassEffects': l10n.settingsGlassTitle,
      'backgroundKeepAlive': l10n.settingsKeepAliveTitle,
      'notificationAlerts': l10n.settingsNotificationAlertsTitle,
      'callAlerts': l10n.settingsCallAlertsTitle,
      'previewUpdates': l10n.settingsPreviewUpdatesTitle,
      'adbBurstMode': l10n.settingsPrefAdbBurstMode,
      'fileViewMode': l10n.settingsPrefFileViewMode,
      'fileSortKey': l10n.settingsPrefFileSortKey,
      'fileSortAscending': l10n.settingsPrefFileSortAscending,
      'qualityPreset': l10n.settingsPrefQualityPreset,
      'maxSize': l10n.settingsPrefMaxSize,
      'maxFps': l10n.settingsPrefMaxFps,
      'videoBitRate': l10n.settingsPrefVideoBitRate,
      'videoCodec': l10n.settingsPrefVideoCodec,
      'videoEncoder': l10n.settingsPrefVideoEncoder,
      'softwareVideoDecoding': l10n.controlVideoDecoder,
    }[key] ??
    l10n.settingsPrefGlobal;
String _preferenceValue(Object? input, {required String key}) =>
    switch (input) {
      'automatic' when key == 'glassEffects' =>
        l10n.settingsValueFollowPlatform,
      'premium' when key == 'glassEffects' => l10n.settingsGlassPremium,
      'standard' when key == 'glassEffects' => l10n.settingsGlassStandard,
      'off' when key == 'glassEffects' => l10n.settingsGlassOff,
      // 与「画面与控制」一致：0 表示不限制，即「原画」。
      0 when key == 'maxSize' || key == 'maxFps' => l10n.settingsValueOriginal,
      final int size when key == 'maxSize' => '${size}P',
      final int fps when key == 'maxFps' => '$fps FPS',
      true when key == 'softwareVideoDecoding' => l10n.controlSoftwareDecoder,
      false when key == 'softwareVideoDecoding' => l10n.controlAutomaticDecoder,
      true => l10n.settingsValueOn,
      false => l10n.settingsGlassOff,
      null => l10n.settingsValueAuto,
      'light' => l10n.settingsAppearanceLight,
      'dark' => l10n.settingsAppearanceDark,
      'system' => l10n.settingsValueFollowSystem,
      'grid' => l10n.settingsValueGrid,
      'list' => l10n.settingsValueList,
      'name' => l10n.settingsValueName,
      'size' => l10n.settingsValueSize,
      'modified' => l10n.settingsValueModified,
      'type' => l10n.settingsValueType,
      'smooth' => l10n.settingsValueSmooth,
      'balanced' => l10n.settingsValueBalanced,
      'clear' => l10n.settingsValueClear,
      _ => '$input',
    };

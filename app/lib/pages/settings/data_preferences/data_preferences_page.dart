import 'package:fscrcpy/router/app_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'package:fscrcpy/pages/settings/data_preferences/widgets/metadata_import_preview.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';

import '../widgets/settings_row.dart';
import 'metadata_operation_notifier.dart';

class DataPreferencesPage extends HookConsumerWidget {
  const DataPreferencesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final scope = useMemoized(Object.new);
    final provider = metadataOperationProvider(scope: scope);
    final operation = ref.watch(provider);
    final actions = ref.read(provider.notifier);
    ref.listen(provider, (previous, next) {
      if (next.message != null && next.message != previous?.message) {
        feedback(context, next.message!);
      }
    });
    return PageFrame(
      title: context.l10n.settingsDataPreferencesTitle,
      child: GroupedListView(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        children: [
          if (operation.refreshPending) ...[
            SettingsGroup(
              children: [
                SettingsRow(
                  icon: AppIcons.refresh,
                  title: context.l10n.settingsRecordsReloadAction,
                  onTap: operation.busy ? null : actions.refreshRecords,
                ),
              ],
            ),
            const SizedBox(height: DesignTokens.componentListSectionGap),
          ],
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.upload,
                title: context.l10n.settingsRecordsExportTitle,
                subtitle: context.l10n.settingsRecordsExportSubtitle,
                onTap: operation.busy
                    ? null
                    : () => actions.exportRecords(
                        saveFile: (bytes) => !context.mounted
                            ? Future<Uri?>.value(null)
                            : FilePicker.saveFile(
                                fileName: 'fscrcpy-devices.json',
                                mimeType: 'application/json',
                                bytes: bytes,
                              ),
                      ),
              ),
              SettingsRow(
                icon: AppIcons.download,
                title: context.l10n.settingsRecordsImportTitle,
                subtitle: context.l10n.settingsRecordsImportSubtitle,
                onTap: operation.busy
                    ? null
                    : () => actions.importRecords(
                        pickFile: () async => (await FilePicker.pickFile(
                          type: FileType.custom,
                          allowedExtensions: ['json'],
                        ))?.path,
                        confirm: (preview) => !context.mounted
                            ? Future<bool?>.value(null)
                            : Navigator.of(context).push<bool>(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      MetadataImportPreview(preview: preview),
                                ),
                              ),
                      ),
              ),
            ],
          ),
          SectionFooter(context.l10n.settingsRecordsFooter),
          const SizedBox(height: DesignTokens.componentListSectionGap),
          SettingsGroup(
            children: [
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
        ],
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/files/file_search.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/chips.dart';
import 'package:fscrcpy/widgets/choice_picker.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:fscrcpy/styles/locale.dart';

Map<FileCatalogFilter, String> _filters(AppLocalizations l10n) => {
  FileCatalogFilter.all: l10n.filesTypeAllTypes,
  FileCatalogFilter.images: l10n.filesTypeImages,
  FileCatalogFilter.videos: l10n.filesTypeVideos,
  FileCatalogFilter.audio: l10n.filesTypeAudio,
  FileCatalogFilter.documents: l10n.filesTypeDocuments,
  FileCatalogFilter.archives: l10n.filesTypeArchives,
  FileCatalogFilter.folders: l10n.filesTypeFolders,
};

String _scopeLabel(AppLocalizations l10n, bool entireStorage) => entireStorage
    ? l10n.filesInternalStorage
    : l10n.filesCurrentFolderAndItsSubfolders;

class FileSearchControls extends StatelessWidget {
  const FileSearchControls({
    super.key,
    required this.entireStorage,
    required this.filter,
    required this.onScopeChanged,
    required this.onTypeChanged,
  });

  final bool entireStorage;
  final FileCatalogFilter filter;
  final ValueChanged<bool> onScopeChanged;
  final ValueChanged<FileCatalogFilter> onTypeChanged;

  @override
  Widget build(BuildContext context) {
    final scopes = [
      for (final entire in [false, true])
        (entire, _scopeLabel(context.l10n, entire)),
    ];
    final widths = ConnectSegmentedControl.widths(
      context,
      scopes.map((option) => option.$2),
      compact: true,
    );
    Widget scopeChip(BuildContext context) => AppChip(
      label: _scopeLabel(context.l10n, entireStorage),
      selected: false,
      dropdown: true,
      onPressed: () async {
        final next = await showChoicePicker<bool>(
          context: context,
          anchor: context,
          title: (l10n) => l10n.filesSearchFiles,
          options: const [false, true],
          label: _scopeLabel,
          isSelected: (option) => option == entireStorage,
        );
        if (next != null && context.mounted) onScopeChanged(next);
      },
    );
    final type = FileSearchTypeField(value: filter, onChanged: onTypeChanged);
    return LayoutBuilder(
      builder: (context, row) {
        // 连分段本身都放不下时，两个菜单按实际标签宽度换行。
        if (row.maxWidth < widths.minimum) {
          return Wrap(
            spacing: DesignTokens.spacingSm,
            runSpacing: DesignTokens.spacingSm,
            children: [
              Builder(builder: scopeChip),
              type,
            ],
          );
        }
        return Row(
          children: [
            Flexible(
              child: LayoutBuilder(
                builder: (context, scope) {
                  if (scope.maxWidth < widths.minimum) {
                    return scopeChip(context);
                  }
                  return SizedBox(
                    width: widths.natural,
                    child: ConnectSegmentedControl<bool>(
                      options: scopes,
                      selected: entireStorage,
                      onSelected: onScopeChanged,
                      onPage: true,
                      compact: true,
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: DesignTokens.spacingSm),
            ConstrainedBox(
              constraints: BoxConstraints(maxWidth: row.maxWidth / 2),
              child: type,
            ),
          ],
        );
      },
    );
  }
}

/// 文件类型：带下拉的 chip，点按打开单选弹层。
class FileSearchTypeField extends StatelessWidget {
  const FileSearchTypeField({
    super.key,
    required this.value,
    required this.onChanged,
  });

  final FileCatalogFilter value;
  final ValueChanged<FileCatalogFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final labels = _filters(context.l10n);
    return AppChip(
      key: const ValueKey('file-search-type-field'),
      label: labels[value]!,
      selected: false,
      dropdown: true,
      onPressed: () async {
        final next = await showChoicePicker<FileCatalogFilter>(
          context: context,
          anchor: context,
          title: (AppLocalizations l10n) => l10n.filesChooseFileType,
          options: labels.keys,
          label: (l10n, option) => _filters(l10n)[option]!,
          isSelected: (option) => option == value,
        );
        if (next != null && context.mounted) onChanged(next);
      },
    );
  }
}

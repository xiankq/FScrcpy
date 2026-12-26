import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/glass/glass_action_bar.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/styles/locale.dart';

class FileSelectionBar extends StatelessWidget {
  const FileSelectionBar({
    super.key,
    required this.menuController,
    required this.directory,
    required this.onRetrieve,
    this.onRetrieveTo,
    required this.retrieveReason,
    required this.onDelete,
    required this.deleteReason,
    required this.onRename,
    required this.viewMode,
    required this.onToggleView,
  });

  final liquid.GlassMenuController menuController;
  final String directory;
  final VoidCallback? onRetrieve, onDelete, onRename;

  /// 这一次换个位置保存；不能自选位置的平台不提供。
  final VoidCallback? onRetrieveTo;
  final String retrieveReason, deleteReason;
  final FileViewMode viewMode;
  final VoidCallback onToggleView;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 说明浮在滚动内容上方，放进玻璃胶囊才不与底下的列表文字叠在一起。
        Padding(
          padding: const EdgeInsets.only(bottom: DesignTokens.spacingSm),
          child: Center(
            child: Glass(
              variant: GlassVariant.overlay,
              radius: DesignTokens.roundedFull,
              padding: const EdgeInsets.symmetric(
                horizontal: DesignTokens.spacingMd,
                vertical: DesignTokens.spacingXs,
              ),
              child: Text(
                context.l10n.filesCurrentFolderLabel(directory),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: type.captionEmphasis.copyWith(color: colors.text),
              ),
            ),
          ),
        ),
        GlassActionBar(
          actions: [
            GlassActionBarButton(
              label: context.l10n.filesRetrieveOriginal,
              icon: const Icon(AppIcons.download),
              onPressed: onRetrieve,
              tooltip: onRetrieve == null ? retrieveReason : null,
            ),
            GlassActionBarButton(
              label: context.l10n.filesDelete,
              icon: const Icon(AppIcons.delete),
              onPressed: onDelete,
              tooltip: onDelete == null ? deleteReason : null,
            ),
            GlassMenuButton(
              controller: menuController,
              label: context.l10n.filesMore,
              tooltip: context.l10n.filesMore,
              icon: const Icon(AppIcons.more),
              actions: [
                if (onRetrieveTo case final retrieve?)
                  GlassMenuAction(
                    label: context.l10n.filesRetrieveTo,
                    icon: const Icon(LucideIcons.folderDown),
                    onPressed: retrieve,
                  ),
                GlassMenuAction(
                  label: context.l10n.filesRename,
                  icon: const Icon(LucideIcons.squarePen),
                  onPressed: onRename,
                ),
                GlassMenuAction(
                  label: viewMode == FileViewMode.grid
                      ? context.l10n.filesSwitchToList
                      : context.l10n.filesSwitchToGrid,
                  icon: Icon(
                    viewMode == FileViewMode.grid
                        ? LucideIcons.list
                        : LucideIcons.layoutGrid,
                  ),
                  onPressed: onToggleView,
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

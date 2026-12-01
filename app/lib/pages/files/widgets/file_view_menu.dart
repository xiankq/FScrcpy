import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:fscrcpy/widgets/glass/glass_action_bar.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';
import 'package:fscrcpy/widgets/choice_row.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 视图与排序就地面板（Ardot F2 2:1594 41:1253）：库的 `GlassPopover` 从按钮液态展开，
/// 圆角 28，内距与间距 8，与底栏同宽（页面宽减左右 16）。
const _panelRounded = DesignTokens.roundedXxl;
const _panelMaxWidth = 370.0;

class FileViewMenuButton extends StatelessWidget {
  const FileViewMenuButton({
    super.key,
    required this.viewMode,
    required this.sortKey,
    required this.ascending,
    required this.onViewModeChanged,
    required this.onSortKeyChanged,
    required this.onAscendingChanged,
  });

  final FileViewMode viewMode;
  final FileSortKey sortKey;
  final bool ascending;
  final ValueChanged<FileViewMode> onViewModeChanged;
  final ValueChanged<FileSortKey> onSortKeyChanged;
  final ValueChanged<bool> onAscendingChanged;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return FileActionPopover(
      label: context.l10n.filesViewAndSort,
      icon: const Icon(AppIcons.viewOptions),
      content: (context, close) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            label: context.l10n.filesSort,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (index, (value, title)) in [
                  (FileSortKey.name, context.l10n.filesSortName),
                  (FileSortKey.size, context.l10n.filesSize),
                  (FileSortKey.modified, context.l10n.filesModified),
                  (FileSortKey.type, context.l10n.filesSortType),
                ].indexed) ...[
                  if (index > 0)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: DesignTokens.componentListRowPadding,
                      ),
                      child: SizedBox(
                        height: DesignTokens.componentSeparatorHeight,
                        child: ColoredBox(color: colors.separator),
                      ),
                    ),
                  ChoiceRow<FileSortKey>(
                    value: value,
                    title: Text(title),
                    selected: value == sortKey,
                    onChanged: (value) {
                      onSortKeyChanged(value);
                      close();
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: DesignTokens.spacingSm),
          Semantics(
            container: true,
            label: context.l10n.filesOrder,
            child: ConnectSegmentedControl<bool>(
              onGlass: true,
              options: [
                (true, context.l10n.filesAscending),
                (false, context.l10n.filesDescending),
              ],
              selected: ascending,
              onSelected: (value) {
                onAscendingChanged(value);
                close();
              },
            ),
          ),
          const SizedBox(height: DesignTokens.spacingSm),
          Semantics(
            container: true,
            label: context.l10n.filesLayout,
            child: ConnectSegmentedControl<FileViewMode>(
              onGlass: true,
              options: [
                (FileViewMode.list, context.l10n.filesList),
                (FileViewMode.grid, context.l10n.filesGrid),
              ],
              selected: viewMode,
              onSelected: (value) {
                onViewModeChanged(value);
                close();
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// 文件底栏的就地面板共用玻璃材质、宽度、展开方向和键盘行为。
class FileActionPopover extends HookWidget {
  const FileActionPopover({
    super.key,
    required this.label,
    required this.icon,
    required this.content,
    this.tooltip,
  });

  final String label;
  final Widget icon;
  final String? tooltip;
  final Widget Function(BuildContext context, VoidCallback close) content;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final menu = useMemoized(liquid.GlassPopoverController.new);
    final width = math.min(
      _panelMaxWidth,
      size.width -
          MediaQuery.paddingOf(context).horizontal -
          2 * DesignTokens.componentPagePadding,
    );
    return ReopenableGlassPopover(
      controller: menu,
      builder: (key, onClose) => liquid.GlassPopover(
        key: key,
        onClose: onClose,
        controller: menu,
        popoverWidth: width,
        popoverBorderRadius: _panelRounded,
        alignment: liquid.GlassMenuAlignment.bottomCenter,
        quality: opaqueGlass(context) ? liquid.GlassQuality.minimal : null,
        triggerBuilder: (context, toggle) => GlassActionBarButton(
          label: label,
          icon: icon,
          tooltip: tooltip,
          onPressed: toggle,
        ),
        contentBuilder: (context, close) => EscapeToClose(
          onClose: close,
          autofocus: true,
          child: Padding(
            padding: const EdgeInsets.all(DesignTokens.componentMenuPadding),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxHeight: size.height * .65),
              child: SingleChildScrollView(
                primary: false,
                child: content(context, close),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

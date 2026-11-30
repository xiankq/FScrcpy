import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/pages/files/widgets/file_kind_style.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 两列入口之间的间距（Ardot F1 2:1321 类型入口：行列间距 8）。
const _entryGap = DesignTokens.spacingSm;

/// 文件类型入口（Ardot 37:2267）：内距左右 16、上下 12，色块与名称间距 12，圆角 16。
const _entryPadding = EdgeInsets.symmetric(
  horizontal: DesignTokens.spacingLg,
  vertical: DesignTokens.spacingMd,
);
const _entryGlyphGap = DesignTokens.spacingMd;

class FileTypeFilterGrid extends StatelessWidget {
  const FileTypeFilterGrid({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  final FileTypeFilter selected;
  final ValueChanged<FileTypeFilter>? onSelected;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final entries = [
        (
          FileTypeFilter.documents,
          context.l10n.filesTypeDocuments,
          FileKind.documents,
        ),
        (FileTypeFilter.images, context.l10n.filesTypeImages, FileKind.images),
        (FileTypeFilter.videos, context.l10n.filesTypeVideos, FileKind.videos),
        (FileTypeFilter.audio, context.l10n.filesTypeAudio, FileKind.audio),
      ];
      // 两列时每个名称都要排得下一行（允许略微缩小）；放不下（长译文、大字）时改为一列。
      final half = (constraints.maxWidth - _entryGap) / 2;
      final labelRoom =
          half -
          _entryPadding.horizontal -
          DesignTokens.componentIconTileSize -
          _entryGlyphGap;
      final style = AppTypography.of(context).body;
      final painter = TextPainter(
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      );
      var widest = 0.0;
      for (final (_, label, _) in entries) {
        painter
          ..text = TextSpan(text: label, style: style)
          ..layout();
        if (painter.width > widest) widest = painter.width;
      }
      painter.dispose();
      final itemWidth = widest * singleLineComfortScale <= labelRoom
          ? half
          : constraints.maxWidth;
      return Wrap(
        spacing: _entryGap,
        runSpacing: _entryGap,
        children: [
          for (final (filter, label, kind) in entries)
            _FileTypeTile(
              width: itemWidth,
              filter: filter,
              label: label,
              icon: fileKindIcon(kind),
              color: fileKindColor(kind),
              selected: selected == filter,
              onTap: onSelected == null
                  ? null
                  : () => onSelected!(
                      selected == filter ? FileTypeFilter.all : filter,
                    ),
            ),
        ],
      );
    },
  );
}

class _FileTypeTile extends StatelessWidget {
  const _FileTypeTile({
    required this.width,
    required this.filter,
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final double width;
  final FileTypeFilter filter;
  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    const shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(DesignTokens.roundedMd)),
    );
    return Semantics(
      button: true,
      selected: selected,
      child: SizedBox(
        width: width,
        child: Material(
          color: selected ? colors.primaryContainer : colors.card,
          shape: shape,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: ValueKey('file-type-${filter.name}'),
            excludeFromSemantics: true,
            customBorder: shape,
            splashFactory: NoSplash.splashFactory,
            overlayColor: WidgetStateProperty.resolveWith(
              (states) =>
                  states.contains(WidgetState.pressed) ||
                      states.contains(WidgetState.focused) ||
                      states.contains(WidgetState.hovered)
                  ? colors.pressed
                  : colors.page.withAlpha(0),
            ),
            onTap: onTap,
            child: Padding(
              padding: _entryPadding,
              child: Row(
                children: [
                  ListIconBadge(
                    icon: icon,
                    backgroundColor: onTap == null ? colors.disabled : color,
                  ),
                  const SizedBox(width: _entryGlyphGap),
                  Expanded(
                    child: SingleLineText(
                      label,
                      style: type.body.copyWith(
                        color: selected
                            ? colors.onPrimaryContainer
                            : onTap == null
                            ? colors.disabled
                            : colors.text,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

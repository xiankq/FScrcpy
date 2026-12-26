import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:fscrcpy/pages/files/widgets/file_drag_source.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/content/media_thumbnail.dart';
import 'package:fscrcpy/widgets/drag_select.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 视频标签距缩略格边 6，内距左右 6、上下 2（Ardot 相册缩略格 37:2162「时长」）。
const _tagInset = 6.0;
const _tagPadding = EdgeInsets.symmetric(
  horizontal: 6.0,
  vertical: DesignTokens.spacingXxs,
);

/// 相册缩略格（Ardot 37:2162）：圆角 0，`block` 占位；视频右下角叠 `media-scrim`
/// 底的标签；选择态在缩略图正中叠放选择标记（Ardot 选择标记 · 叠放 44:5）。
class GalleryMediaTile extends StatelessWidget {
  const GalleryMediaTile({
    super.key,
    required this.file,
    required this.device,
    required this.selected,
    required this.onTap,
    this.onContextMenu,
    this.selectionActive = false,
  });

  final FileCatalogEntry file;
  final DeviceSnapshot device;
  final bool selected;
  final VoidCallback onTap;

  /// 鼠标右键的菜单，在 [Offset] 处展开。
  final ValueChanged<Offset>? onContextMenu;

  /// 选择态下所有可用缩略格都显示选择标记。
  final bool selectionActive;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final available = file.canOpen && file.path?.isNotEmpty == true;
    final tile = Semantics(
      label: file.name,
      selected: selected,
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: available ? onTap : null,
        onSecondaryTapUp: !available || onContextMenu == null
            ? null
            : (details) => onContextMenu!(details.globalPosition),
        child: ColoredBox(
          color: colors.block,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (!available)
                // 一屏可能有很多格打不开，格内只放图形，原因在悬停和读屏里说。
                AppTooltip(
                  message: fileUnavailableReason(file),
                  child: Center(
                    child: Icon(
                      LucideIcons.imageOff,
                      color: colors.textSecondary,
                    ),
                  ),
                )
              else
                MediaThumbnail(
                  name: file.name,
                  path: file.path!,
                  device: device,
                ),
              if (available && file.mime.startsWith('video/'))
                PositionedDirectional(
                  end: _tagInset,
                  bottom: _tagInset,
                  child: DecoratedBox(
                    decoration: const ShapeDecoration(
                      color: DesignTokens.colorMediaScrim,
                      shape: StadiumBorder(),
                    ),
                    child: Padding(
                      padding: _tagPadding,
                      child: Text(
                        switch (file.durationMs) {
                          final duration? => mediaDuration(duration),
                          null => context.l10n.galleryVideo,
                        },
                        style: type.caption.copyWith(
                          color: DesignTokens.colorOnMedia,
                        ),
                      ),
                    ),
                  ),
                ),
              if (selectionActive && available)
                Center(child: SelectionMark(selected: selected, overlay: true)),
            ],
          ),
        ),
      ),
    );
    return available
        ? FileDragSource(
            deviceId: device.id,
            file: file,
            child: DragSelectItem(id: file.path!, child: tile),
          )
        : tile;
  }
}

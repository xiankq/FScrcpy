import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';

/// designs/design.md「功能色」：内容类型和通话的色块底色，明暗主题相同。
abstract final class FunctionTone {
  /// 连接、通话。
  static const connection =
      DesignTokens.componentIconTileConnectionBackgroundColor;

  /// 文件与目录。
  static const file = DesignTokens.componentIconTileFileBackgroundColor;

  /// 照片和视频。
  static const media = DesignTokens.componentIconTileMediaBackgroundColor;

  /// 通知，以及危险动作的入口。
  static const notification =
      DesignTokens.componentIconTileNotificationBackgroundColor;
}

/// 紧凑色块用于宫格入口（Ardot「文件类型入口」37:2267），尺寸取不超过列表色块的档位。
const _compactTileSize = 26.0;
const _compactGlyphSize = 16.0;

/// 功能色块（Ardot 37:570）：30 点连续圆角方块，图形一律白色。
class ListIconBadge extends StatelessWidget {
  const ListIconBadge({
    super.key,
    required this.icon,
    this.backgroundColor,
    this.iconColor,
    this.compact = false,
    this.enabled = true,
  });

  final IconData icon;

  /// 取 [FunctionTone] 中的功能色，只给内容类型和状态用。省略时为单色：
  /// 设置和动作一行一个颜色，就分不出哪一行更重要。
  final Color? backgroundColor;
  final Color? iconColor;
  final bool enabled;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tone = backgroundColor;
    return SizedBox.square(
      dimension: compact
          ? _compactTileSize
          : DesignTokens.componentIconTileSize,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          color: tone == null
              ? colors.block
              : enabled
              ? tone
              : colors.disabled,
          shape: const RoundedSuperellipseBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(DesignTokens.componentIconTileRounded),
            ),
          ),
        ),
        child: Icon(
          icon,
          size: compact
              ? _compactGlyphSize
              : DesignTokens.componentIconTileGlyphSize,
          color: tone != null
              ? DesignTokens.componentIconTileTextColor
              : enabled
              ? iconColor ?? colors.text
              : colors.disabled,
        ),
      ),
    );
  }
}

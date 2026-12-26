import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';

/// 文件与相册底栏 `foot-bar`（Ardot 底栏 37:742）：高 64 的玻璃胶囊（库默认材质），内距 8，各项等宽。
/// 左右 16 的页面边距由宿主（例如 PageFrame 的底部槽）负责。
class GlassActionBar extends StatelessWidget {
  const GlassActionBar({
    super.key,
    required this.actions,
    this.variant = GlassVariant.regular,
  });

  final List<Widget> actions;
  final GlassVariant variant;

  @override
  Widget build(BuildContext context) => InlineActionBar.of(context)
      ? Glass(
          padding: EdgeInsets.zero,
          radius: DesignTokens.componentBarButtonSize / 2,
          variant: variant,
          child: Row(mainAxisSize: MainAxisSize.min, children: actions),
        )
      : Glass(
          padding: const EdgeInsets.all(DesignTokens.componentFootBarPadding),
          radius: DesignTokens.componentFootBarRounded,
          variant: variant,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final action in actions) Expanded(child: action)],
          ),
        );
}

/// 标记操作栏放在桌面页头里：各项按内容宽度排成一行，图形在前、标签在后。
class InlineActionBar extends InheritedWidget {
  const InlineActionBar({super.key, required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<InlineActionBar>() != null;

  @override
  bool updateShouldNotify(InlineActionBar oldWidget) => false;
}

/// 底栏中的一项：24 点图形在上、`caption-emphasis` 标签在下，间距 2；横向撑满所在格。
class GlassActionBarButton extends StatelessWidget {
  const GlassActionBarButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.tooltip,
  });

  final String label;
  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final inline = InlineActionBar.of(context);
    final button = TextButton(
      style: TextButton.styleFrom(
        foregroundColor: colors.text,
        disabledForegroundColor: colors.disabled,
        overlayColor: colors.pressed,
        textStyle: inline ? type.label : type.captionEmphasis,
        iconSize: inline
            ? DesignTokens.componentSectionGlyphSize
            : DesignTokens.componentBarGlyphSize,
        minimumSize: Size(
          DesignTokens.componentBarButtonSize,
          inline
              ? DesignTokens.componentBarButtonSize
              : DesignTokens.componentFootBarHeight -
                    2 * DesignTokens.componentFootBarPadding,
        ),
        padding: EdgeInsets.symmetric(
          horizontal: inline ? DesignTokens.spacingMd : DesignTokens.spacingXxs,
        ),
        shape: const StadiumBorder(),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
      ),
      onPressed: onPressed,
      child: inline
          ? Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DesignTokens.spacingSm,
              children: [icon, SingleLineText(label)],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                icon,
                const SizedBox(height: DesignTokens.spacingXxs),
                SingleLineText(label, textAlign: TextAlign.center),
              ],
            ),
    );
    final tooltip = this.tooltip;
    // 撑满所在的等宽格：放进浮层或菜单的触发位时，外层只给宽松约束，不撑满就会偏到格子左边。
    return SizedBox(
      width: inline ? null : double.infinity,
      child: tooltip == null
          ? button
          : AppTooltip(
              message: tooltip,
              excludeFromSemantics: onPressed != null,
              child: button,
            ),
    );
  }
}

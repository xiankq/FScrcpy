import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/glass/glass_action_bar.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';

/// 页头图标按钮：库的 `GlassIconButton`，44 点正圆，材质、按压形变与辉光用库的默认值。
/// 关闭玻璃或降低透明度时库自动换成实体面。
class GlassToolbarIconButton extends StatelessWidget {
  const GlassToolbarIconButton({
    super.key,
    required this.icon,
    required this.onPressed,
    required this.semanticLabel,
    this.focusNode,
    this.variant = GlassVariant.regular,
    this.size = DesignTokens.componentBarButtonSize,
    this.iconSize = DesignTokens.componentBarGlyphSize,
    this.tintColor,
  });

  final Widget icon;
  final VoidCallback? onPressed;
  final String semanticLabel;
  final FocusNode? focusNode;
  final GlassVariant variant;
  final double size;
  final double iconSize;

  /// 实色胶囊（例如抽屉的确认键）；前景由库按对比度自动取黑或白。
  final Color? tintColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final opaque = opaqueGlass(context);
    final foreground = onPressed == null
        ? colors.disabled
        : tintColor != null
        ? null
        : variant == GlassVariant.clear
        ? DesignTokens.colorOnMedia
        : colors.text;
    return liquid.GlassIconButton(
      icon: icon,
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      focusNode: focusNode,
      size: size,
      iconSize: iconSize,
      iconColor: foreground,
      tintColor: onPressed == null ? null : tintColor,
      useOwnLayer: true,
      settings: variant == GlassVariant.clear && !opaque
          ? GlassMaterial.settings(context, variant: variant)
          : null,
      surfaceStyle: opaque ? liquid.GlassSurfaceStyle.solid : null,
      color: opaque && tintColor == null ? glassSolidColor(context) : null,
    );
  }
}

/// 已有的单个应用动作，不了解设备或路由。
@immutable
class GlassMenuAction {
  const GlassMenuAction({
    required this.label,
    required this.onPressed,
    this.icon,
    this.destructive = false,
    this.selected = false,
  });
  final String label;
  final VoidCallback? onPressed;
  final Widget? icon;
  final bool destructive;

  /// 单选菜单的当前项：行尾显示对勾，读屏读作已选。
  final bool selected;
}

double _menuItemHeight(BuildContext context) {
  final style = AppTypography.of(context).body;
  return math.max(
    DesignTokens.componentMenuItemHeight,
    MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height! +
        2 * DesignTokens.spacingSm,
  );
}

/// 菜单中的一行：文字、图形、禁用、危险与已选样式的唯一来源，菜单和就地面板共用。
class GlassMenuActionItem extends StatelessWidget {
  const GlassMenuActionItem(this.action, {super.key, this.onPressed});
  final GlassMenuAction action;

  /// 替代 [GlassMenuAction.onPressed]，例如先收起面板再执行。动作禁用时不调用。
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final foreground = action.onPressed == null
        ? colors.disabled
        : action.destructive
        ? colors.error
        : colors.text;
    return liquid.GlassMenuItem(
      title: action.label,
      icon: action.icon,
      onTap: onPressed ?? action.onPressed ?? () {},
      enabled: action.onPressed != null,
      isDestructive: action.destructive,
      height: _menuItemHeight(context),
      titleStyle: AppTypography.of(context).body.copyWith(color: foreground),
      iconColor: foreground,
      semanticsSelected: action.selected,
      trailing: action.selected
          ? Icon(
              AppIcons.confirm,
              size: DesignTokens.componentMenuItemSize,
              color: colors.primary,
            )
          : null,
    );
  }
}

/// 从 [targetRect] 展开的菜单，用于长按、右键和点按已有控件。选中后先收起，再执行动作。
///
/// [actions] 在菜单自己的界面语言下构建，打开期间切换语言会跟着换，项数须保持不变。
/// 标签含换行时第二行是禁用说明。
Future<void> showGlassActionMenu({
  required BuildContext context,
  required Rect targetRect,
  required List<GlassMenuAction> Function(BuildContext context) actions,
  String? title,
}) async {
  final colors = AppColors.of(context);
  final type = AppTypography.of(context);
  final initial = actions(context);
  // 长译文优先加宽菜单，再缩小文字。菜单外层左右各 12 点，行内图标、间距和内距占 68 点。
  final painter = TextPainter(
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  );
  var width = DesignTokens.componentMenuWidth;
  for (final action in initial) {
    painter
      ..text = TextSpan(text: action.label.split('\n').first, style: type.body)
      ..layout();
    width = math.max(width, painter.width + 92);
  }
  painter.dispose();
  VoidCallback? selected;
  await liquid.showGlassContextMenu<void>(
    context: context,
    targetRect: targetRect,
    menuWidth: math.min(
      width,
      MediaQuery.sizeOf(context).width - 2 * DesignTokens.componentPagePadding,
    ),
    borderRadius: DesignTokens.componentMenuRounded,
    rowBorderRadius: DesignTokens.componentMenuItemRounded,
    settings: GlassMaterial.overlaySettings(context),
    quality: GlassMaterial.quality(context),
    barrierColor: colors.scrim,
    actions: [
      if (title != null)
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DesignTokens.componentMenuItemPadding,
            DesignTokens.spacingXxs,
            DesignTokens.componentMenuItemPadding,
            DesignTokens.spacingXs,
          ),
          child: Text(
            title,
            style: type.footnote.copyWith(color: colors.textSecondary),
          ),
        ),
      for (final (index, action) in initial.indexed)
        // 库按类型识别可滑动选中的行，这里不能再包一层。行高用库的默认值，
        // 库按它预留菜单空间，改大会溢出。
        liquid.GlassContextMenuAction(
          icon: action.icon,
          isDestructive: action.destructive,
          isSelected: action.selected,
          enabled: action.onPressed != null,
          onPressed: () => selected = action.onPressed,
          child: Builder(
            builder: (context) {
              final action = actions(context)[index];
              final detailed = action.label.contains('\n');
              final style = (detailed ? type.subheadline : type.body).copyWith(
                color: action.onPressed == null
                    ? colors.disabled
                    : action.destructive
                    ? colors.error
                    : colors.text,
              );
              return detailed
                  ? Text(
                      action.label,
                      style: style,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    )
                  : SingleLineText(action.label, style: style);
            },
          ),
        ),
    ],
  );
  selected?.call();
}

/// 就地面板：从触发控件展开的玻璃面板，内容由调用方提供，Esc 收起。
class GlassAnchoredPanel extends StatelessWidget {
  const GlassAnchoredPanel({
    super.key,
    required this.controller,
    required this.width,
    required this.radius,
    required this.alignment,
    required this.triggerBuilder,
    required this.contentBuilder,
  });
  final liquid.GlassPopoverController controller;
  final double width, radius;
  final liquid.GlassMenuAlignment alignment;
  final Widget Function(BuildContext context, VoidCallback toggle)
  triggerBuilder;
  final Widget Function(BuildContext context, VoidCallback close)
  contentBuilder;

  @override
  Widget build(BuildContext context) => liquid.GlassPopover(
    controller: controller,
    popoverWidth: width,
    popoverBorderRadius: radius,
    alignment: alignment,
    settings: GlassMaterial.overlaySettings(context),
    quality: opaqueGlass(context) ? liquid.GlassQuality.minimal : null,
    triggerBuilder: triggerBuilder,
    contentBuilder: (context, close) => EscapeToClose(
      onClose: close,
      autofocus: true,
      child: contentBuilder(context, close),
    ),
  );
}

/// 锚点菜单：库的 `GlassMenu`，从触发按钮以水滴形液态展开，弹簧用库的默认值。
/// 危险项用 `error`。
class GlassMenuButton extends StatefulWidget {
  const GlassMenuButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.actions,
    this.label,
    this.variant = GlassVariant.regular,
    this.enabled = true,
    this.controller,
  }) : triggerBuilder = null,
       assert(actions.length > 0);

  /// 从已有控件（例如设置行）展开，[tooltip] 作为菜单的读屏名称。
  const GlassMenuButton.custom({
    super.key,
    required this.tooltip,
    required this.actions,
    required Widget Function(BuildContext context, VoidCallback toggle)
    this.triggerBuilder,
    this.controller,
  }) : icon = null,
       label = null,
       variant = GlassVariant.regular,
       enabled = true,
       assert(actions.length > 0);
  final Widget? icon;
  final Widget Function(BuildContext context, VoidCallback toggle)?
  triggerBuilder;
  final String tooltip;
  final List<GlassMenuAction> actions;

  /// 提供时为底栏按钮（[GlassActionBarButton]，图形在上、标签在下），菜单从按钮上方展开。
  final String? label;
  final GlassVariant variant;
  final bool enabled;

  /// 由调用方开关菜单（例如退出选择时先收起菜单）。
  final liquid.GlassMenuController? controller;

  @override
  State<GlassMenuButton> createState() => _GlassMenuButtonState();
}

class _GlassMenuButtonState extends State<GlassMenuButton> {
  liquid.GlassMenuController? _owned;
  liquid.GlassMenuController get _controller =>
      widget.controller ?? (_owned ??= liquid.GlassMenuController());

  @override
  Widget build(BuildContext context) {
    final GlassMenuButton(
      :icon,
      :tooltip,
      :actions,
      :label,
      :variant,
      :enabled,
    ) = widget;
    Widget trigger(VoidCallback? onPressed) => switch (label) {
      final label? => GlassActionBarButton(
        label: label,
        icon: icon!,
        tooltip: tooltip,
        onPressed: onPressed,
      ),
      null => GlassToolbarIconButton(
        icon: icon!,
        semanticLabel: tooltip,
        variant: variant,
        onPressed: onPressed,
      ),
    };
    if (!enabled) return trigger(null);
    final controller = _controller;
    final opaque = opaqueGlass(context);
    return liquid.GlassMenu(
      controller: controller,
      autoAdjustToScreen: true,
      menuWidth: DesignTokens.componentMenuWidth,
      settings: GlassMaterial.overlaySettings(context),
      quality: opaque ? liquid.GlassQuality.minimal : null,
      // 设了实体底色，库就不画玻璃。实体菜单没有投影，用描边与同色卡片分开。
      opaqueColor: opaque ? glassSolidColor(context) : null,
      border: opaque ? BorderSide(color: AppColors.of(context).outline) : null,
      menuSemanticLabel: tooltip,
      triggerBuilder:
          widget.triggerBuilder ?? (context, toggle) => trigger(toggle),
      items: [
        for (final (index, action) in actions.indexed)
          EscapeToClose(
            onClose: controller.close,
            // 打开后焦点进入菜单，键盘可直接上下选择或按 Esc 收起。
            autofocus: index == 0,
            child: GlassMenuActionItem(action),
          ),
      ],
    );
  }
}

/// 库的菜单与就地面板不处理键盘：面板内容包在这里，Esc 收起；[autofocus] 让打开后
/// 焦点进入面板。
class EscapeToClose extends StatelessWidget {
  const EscapeToClose({
    super.key,
    required this.onClose,
    required this.child,
    this.autofocus = false,
  });

  final VoidCallback onClose;
  final Widget child;
  final bool autofocus;

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {const SingleActivator(LogicalKeyboardKey.escape): onClose},
    child: Focus(autofocus: autofocus, child: child),
  );
}

/// 页头按钮组：相邻图标按钮合成库的 `GlassButtonGroup` 胶囊，每项保留独立命中区。
/// 单个按钮直接是 44 点正圆。
class GlassToolbarGroup extends StatelessWidget {
  const GlassToolbarGroup({
    super.key,
    required this.children,
    this.variant = GlassVariant.regular,
  });
  final List<Widget> children;
  final GlassVariant variant;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final opaque = opaqueGlass(context);
    final compactStyle = IconButton.styleFrom(
      minimumSize: const Size.square(DesignTokens.componentBarButtonSize),
      foregroundColor: variant == GlassVariant.clear
          ? DesignTokens.colorOnMedia
          : colors.text,
      disabledForegroundColor: colors.disabled,
      iconSize: DesignTokens.componentBarGlyphSize,
      padding: EdgeInsets.zero,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
      shape: const CircleBorder(),
    );
    final row = IconButtonTheme(
      data: IconButtonThemeData(
        style:
            IconButtonTheme.of(context).style?.merge(compactStyle) ??
            compactStyle,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final action in children)
            SizedBox.square(
              dimension: DesignTokens.componentBarButtonSize,
              child: action,
            ),
        ],
      ),
    );
    // 降低透明度时由库按辅助偏好换成实体面；控件类型不变，切换偏好不重建按钮。
    return liquid.GlassButtonGroup(
      useOwnLayer: true,
      showDividers: false,
      borderRadius: DesignTokens.componentBarButtonSize / 2,
      itemPadding: EdgeInsets.zero,
      settings: variant == GlassVariant.clear && !opaque
          ? GlassMaterial.settings(context, variant: variant)
          : null,
      quality: opaque ? liquid.GlassQuality.minimal : null,
      children: [row],
    );
  }
}

/// iPhone Duo 竖栏：页头按钮沿系统指定外缘纵向排列，每个按钮拥有自己的轮廓。
class GlassSideToolbar extends StatelessWidget {
  const GlassSideToolbar({
    super.key,
    required this.bar,
    required this.children,
  });

  final liquid.GlassVerticalBarData bar;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final left = bar.edge == liquid.GlassVerticalBarEdge.leading;
    return Positioned(
      top: bar.top,
      left: left ? 0 : null,
      right: left ? null : 0,
      width: math.min(bar.width, liquid.GlassVerticalBarMetrics.stripWidth),
      // 竖栏按钮互不重叠，共用一次背景采样；每个按钮仍是自己的玻璃层，外观不变。
      child: liquid.GlassBackdropGroup(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: DesignTokens.spacingSm,
          children: children,
        ),
      ),
    );
  }
}

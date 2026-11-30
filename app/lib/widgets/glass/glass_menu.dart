import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/glass/glass_action_bar.dart';
import 'package:scrcpy_connect/widgets/glass/glass_material.dart';
import 'package:scrcpy_connect/widgets/glass/glass_preferences.dart';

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

/// 锚点菜单：库的 `GlassMenu`，从触发按钮以水滴形液态展开，材质与弹簧用库的默认值。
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
  }) : assert(actions.length > 0);
  final Widget icon;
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
    final colors = AppColors.of(context);
    final style = AppTypography.of(context).body;
    final itemHeight = math.max(
      DesignTokens.componentMenuItemHeight,
      MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height! +
          2 * DesignTokens.spacingSm,
    );
    Color foreground(GlassMenuAction action) => action.onPressed == null
        ? colors.disabled
        : action.destructive
        ? colors.error
        : colors.text;
    Widget trigger(VoidCallback? onPressed) => switch (label) {
      final label? => GlassActionBarButton(
        label: label,
        icon: icon,
        tooltip: tooltip,
        onPressed: onPressed,
      ),
      null => GlassToolbarIconButton(
        icon: icon,
        semanticLabel: tooltip,
        variant: variant,
        onPressed: onPressed,
      ),
    };
    if (!enabled) return trigger(null);
    final controller = _controller;
    return liquid.GlassMenu(
      controller: controller,
      autoAdjustToScreen: true,
      menuWidth: DesignTokens.componentMenuWidth,
      quality: opaqueGlass(context) ? liquid.GlassQuality.minimal : null,
      opaqueColor: glassSolidColor(context),
      menuSemanticLabel: tooltip,
      triggerBuilder: (context, toggle) => trigger(toggle),
      items: [
        for (final (index, action) in actions.indexed)
          EscapeToClose(
            onClose: controller.close,
            // 打开后焦点进入菜单，键盘可直接上下选择或按 Esc 收起。
            autofocus: index == 0,
            child: liquid.GlassMenuItem(
              title: action.label,
              icon: action.icon,
              onTap: action.onPressed ?? () {},
              enabled: action.onPressed != null,
              isDestructive: action.destructive,
              height: itemHeight,
              titleStyle: style.copyWith(color: foreground(action)),
              iconColor: foreground(action),
              semanticsSelected: action.selected,
              trailing: action.selected
                  ? Icon(
                      AppIcons.confirm,
                      size: DesignTokens.componentMenuItemSize,
                      color: colors.primary,
                    )
                  : null,
            ),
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

/// 库的 `GlassPopover`（liquid_glass_widgets 1.19.0）收起后，形变控制器的「正在收起」
/// 标志要等下次真正展开才复位，而下次展开前的内容测量见到这个标志就放弃，面板从此
/// 打不开。这里在每次完全收起后换一个新的面板状态；展开、收起仍是库的形变与弹簧。
class ReopenableGlassPopover extends StatefulWidget {
  const ReopenableGlassPopover({
    super.key,
    required this.controller,
    required this.builder,
  });

  final liquid.GlassPopoverController controller;

  /// 用给定的 key 与收起回调构建库的 `GlassPopover`（传给它的 `key` 与 `onClose`）。
  final liquid.GlassPopover Function(Key key, VoidCallback onClose) builder;

  @override
  State<ReopenableGlassPopover> createState() => _ReopenableGlassPopoverState();
}

class _ReopenableGlassPopoverState extends State<ReopenableGlassPopover> {
  var _generation = 0;
  var _watching = false;

  void _closing() {
    if (_watching) return;
    _watching = true;
    // 浮层在收起动画结束时隐藏并重建一帧；逐帧检查，隐藏后换状态。中途又展开时
    // 继续等到真正收起。
    void check(Duration _) {
      if (!mounted) return;
      if (widget.controller.isOpen) {
        SchedulerBinding.instance.addPostFrameCallback(check);
        return;
      }
      _watching = false;
      setState(() => _generation++);
    }

    SchedulerBinding.instance.addPostFrameCallback(check);
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(ValueKey(_generation), _closing);
}

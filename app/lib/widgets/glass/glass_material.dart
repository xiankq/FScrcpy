import 'dart:math' as math;
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/glass/glass_geometry.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';

/// 三种玻璃：`regular` 是库的 iOS 27 默认材质，用于按钮和工具栏；`overlay` 是承载文字的
/// 弹层（确认框、表单面板、抽屉、菜单、就地面板、提示气泡），磨砂更厚，背景文字不会透出来；
/// `clear` 用于照片、视频与通话舞台上的透明玻璃。
enum GlassVariant { regular, overlay, clear }

/// 在启动错误处理范围内初始化生产 shader 后端。
abstract final class GlassMaterial {
  static Future<void>? _initialization;
  static bool _initialized = false;

  static bool get isInitialized => _initialized;

  static Future<void> initialize() {
    return _initialization ??=
        liquid.LiquidGlassWidgets.initialize(
              enablePerformanceMonitor: false,
              warmUpMode: ImageFilter.isShaderFilterSupported
                  ? liquid.GlassWarmUpMode.always
                  : liquid.GlassWarmUpMode.auto,
            )
            .then((_) {
              _initialized = true;
            })
            .catchError((Object error, StackTrace stack) {
              _initialization = null;
              Error.throwWithStackTrace(error, stack);
            });
  }

  // 只配置官方组件；这些方法不构建 widget，不替换库的手势、焦点或组件生命周期。
  static bool reduceMotion(BuildContext context) =>
      liquid.GlassAccessibilityData.of(context).reduceMotion;

  static liquid.GlassQuality quality(BuildContext context) =>
      opaqueGlass(context)
      ? liquid.GlassQuality.minimal
      : GlassPreferences.qualityFor(GlassPreferences.effectsOf(context));

  static liquid.LiquidGlassSettings settings(
    BuildContext context, {
    GlassVariant variant = GlassVariant.regular,
  }) {
    final settings = Glass.optics(
      brightness: Theme.of(context).brightness,
      quality: quality(context),
      variant: variant,
    );
    return quality(context) == liquid.GlassQuality.minimal
        ? settings.copyWith(
            blur: 0,
            frost: 0,
            bodyShade: 0,
            glassColor: glassSolidColor(context),
            bodyMode: liquid.GlassBodyMode.clear,
          )
        : settings;
  }

  /// 库的菜单、就地面板和抽屉使用的 `overlay` 材质。实体回退由这些组件自己处理，返回空。
  static liquid.LiquidGlassSettings? overlaySettings(BuildContext context) =>
      opaqueGlass(context)
      ? null
      : settings(context, variant: GlassVariant.overlay);

  /// 底部导航胶囊高 62；200% 文字时随图形、间距与标签增高。
  static double navigationHeight(BuildContext context) {
    final label = AppTypography.of(context).tabLabel;
    return math.max(
      DesignTokens.componentNavigationDockHeight,
      DesignTokens.componentDockItemSize +
          DesignTokens.componentDockItemGap +
          MediaQuery.textScalerOf(context).scale(label.fontSize!) *
              label.height! +
          2 * DesignTokens.componentNavigationDockPadding,
    );
  }

  /// 实体导航保留托盘几何，托盘本身由 indicatorColor 着色；玻璃档位沿用库的镜片材质。
  static liquid.LiquidGlassSettings? navigationIndicatorSettings(
    BuildContext context,
  ) => opaqueGlass(context)
      ? settings(context)
            .copyWith(glassColor: AppColors.of(context).page.withAlpha(0))
      : null;

  /// 向后端注册 Material 明暗模式和系统辅助偏好。
  /// 背景采样组只属于局部控件组，不能放在根 Navigator。
  static Widget wrap({required Widget child}) => liquid.LiquidGlassWidgets.wrap(
    child: child,
    brightnessResolver: Theme.maybeBrightnessOf,
  );
}

/// 玻璃关闭、降低透明度或提高对比度时的实体浮层面：浅色 `card`，深色 `block`。
Color glassSolidColor(BuildContext context) {
  final colors = AppColors.of(context);
  return Theme.of(context).brightness == Brightness.dark
      ? colors.block
      : colors.card;
}

/// 玻璃上的二级填充（分段轨道、非主按钮）：`glass-on-glass`；
/// 玻璃回退为实体浮层面时取浮层面的下一层（浅色 `block`，深色 `inset`）。
Color glassOnGlassColor(BuildContext context) {
  final colors = AppColors.of(context);
  if (!opaqueGlass(context)) return colors.glassFill;
  return Theme.of(context).brightness == Brightness.dark
      ? colors.inset
      : colors.block;
}

/// 实体回退面的投影 `dock-shadow`。玻璃面的投影由库的预设自带。
List<BoxShadow> glassShadows(BuildContext context) {
  final colors = AppColors.of(context);
  return [
    BoxShadow(
      color: colors.shadowDock,
      blurRadius: DesignTokens.componentDockShadowShadowBlur,
      offset: const Offset(0, DesignTokens.componentDockShadowShadowOffset),
    ),
    // 贴边的第二层：同色一半强度。
    BoxShadow(
      color: colors.shadowDock.withValues(alpha: colors.shadowDock.a / 2),
      blurRadius: _contactShadowBlur,
      offset: const Offset(0, DesignTokens.spacingHairline),
    ),
  ];
}

const _contactShadowBlur = 3.0;

/// 标准档 `overlay` 的模糊与深色机身，取自库的确认框底板。
const _overlayBlur = 18.0;
const _overlayDarkAmbient = 0.75;
const _overlayDarkTintOpacity = 0x22 / 0xFF;

/// 共享单次 SDF 与折射的光学平面。
/// 同变体组加入外层平面，不同变体分离；作用域限于当前页面，不能跨 Navigator 或保留标签页。
class GlassSurfaceGroup extends StatefulWidget {
  const GlassSurfaceGroup({
    super.key,
    required this.child,
    this.variant = GlassVariant.regular,
    this.clipExpansion = const EdgeInsets.all(glassRefractionWidth),
  }) : _isolated = false;

  /// 即使 OverlayPortal 保留来源工具栏的继承组，覆盖层仍拥有新采样平面，不加入来源平面。
  const GlassSurfaceGroup.isolated({
    super.key,
    required this.child,
    this.variant = GlassVariant.regular,
    this.clipExpansion = const EdgeInsets.all(glassRefractionWidth),
  }) : _isolated = true;
  final Widget child;
  final GlassVariant variant;
  final EdgeInsets clipExpansion;
  final bool _isolated;

  @override
  State<GlassSurfaceGroup> createState() => _GlassSurfaceGroupState();

  Widget _build(BuildContext context, Widget child) {
    if (opaqueGlass(context)) {
      return child;
    }
    final enclosing = context.dependOnInheritedWidgetOfExactType<_GlassGroup>();
    if (!_isolated && enclosing?.variant == variant) return child;
    return boundGlassSampling(
      liquid.GlassBackdropGroup(
        child: liquid.AdaptiveLiquidGlassLayer(
          settings: GlassMaterial.settings(context, variant: variant),
          quality: GlassMaterial.quality(context),
          clipBehavior: Clip.none,
          clipExpansion: clipExpansion,
          child: _GlassGroup(variant: variant, child: child),
        ),
      ),
      expansion: clipExpansion,
    );
  }
}

class _GlassSurfaceGroupState extends State<GlassSurfaceGroup> {
  // 材料切换会改变包装层级；内容只重挂载，保留焦点、滚动与业务状态。
  final _contentKey = GlobalKey();

  @override
  Widget build(BuildContext context) => widget._build(
    context,
    KeyedSubtree(key: _contentKey, child: widget.child),
  );
}

class _GlassGroup extends InheritedWidget {
  const _GlassGroup({required this.variant, required super.child});
  final GlassVariant variant;
  @override
  bool updateShouldNotify(_GlassGroup oldWidget) =>
      variant != oldWidget.variant;
}

/// 浮在内容上的玻璃面。材质、高光、边缘光与投影全部来自库的 iOS 27 预设。
class Glass extends StatefulWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = DesignTokens.roundedLg,
    this.padding = EdgeInsets.zero,
    this.solid = false,
    this.showShadow = true,
    this.variant = GlassVariant.regular,
    this.circular = false,
    this.clipExpansion = const EdgeInsets.all(glassRefractionWidth),
  });
  final Widget child;
  final EdgeInsets clipExpansion;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool solid;
  final bool circular;

  /// Toolbars turn this off when their parent has a sampling edge, so the
  /// edge never crops a button shadow.
  final bool showShadow;
  final GlassVariant variant;

  @override
  State<Glass> createState() => _GlassState();

  /// 库的 iOS 27 明暗预设。`regular` 原样使用；`clear` 只把机身换成 Apple `Glass.clear` 的
  /// 直接透明合成；`overlay` 用库给弹窗底板的磨砂。标准档的着色器不画磨砂层，库只给自带的
  /// 确认框补了模糊，菜单、面板和抽屉仍会透出背景文字，所以这里统一补上同一组数值。
  static liquid.LiquidGlassSettings optics({
    required Brightness brightness,
    required liquid.GlassQuality quality,
    GlassVariant variant = GlassVariant.regular,
  }) {
    final base = brightness == Brightness.dark
        ? liquid.LiquidGlassSettings.ios27Dark
        : liquid.LiquidGlassSettings.ios27Light;
    return switch (variant) {
      GlassVariant.regular => base,
      GlassVariant.overlay when quality == liquid.GlassQuality.premium =>
        base.copyWith(frostOpacity: 1),
      GlassVariant.overlay when brightness == Brightness.dark => base.copyWith(
        frostOpacity: 1,
        blur: _overlayBlur,
        ambientStrength: _overlayDarkAmbient,
        glassColor: base.glassColor.withValues(alpha: _overlayDarkTintOpacity),
      ),
      GlassVariant.overlay => base.copyWith(
        frostOpacity: 1,
        blur: _overlayBlur,
      ),
      GlassVariant.clear => base.copyWith(
        glassColor: DesignTokens.colorGlassClear,
        bodyMode: liquid.GlassBodyMode.clear,
        bodyShade: 0,
      ),
    };
  }

  Widget _build(BuildContext context, GlobalKey contentKey) {
    final colors = AppColors.of(context);
    final opaque = opaqueGlass(context, solid: solid);
    final OutlinedBorder shape = circular
        ? const CircleBorder()
        : RoundedSuperellipseBorder(
            borderRadius: BorderRadius.all(Radius.circular(radius)),
          );
    final content = KeyedSubtree(
      key: contentKey,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
    Widget surface;
    if (opaque) {
      final filled = DecoratedBox(
        decoration: ShapeDecoration(
          color: glassSolidColor(context),
          shape: MediaQuery.highContrastOf(context)
              ? shape.copyWith(side: BorderSide(color: colors.outline))
              : shape,
        ),
        child: content,
      );
      surface = circular
          ? ClipOval(child: filled)
          : ClipRSuperellipse(
              borderRadius: BorderRadius.all(Radius.circular(radius)),
              child: filled,
            );
    } else {
      if (ImageFilter.isShaderFilterSupported && !GlassMaterial.isInitialized) {
        throw StateError(
          'Await GlassMaterial.initialize() before mounting glass controls.',
        );
      }
      final liquidShape = circular
          ? const liquid.LiquidOval()
          : liquid.LiquidRoundedSuperellipse(borderRadius: radius);
      final group = context.dependOnInheritedWidgetOfExactType<_GlassGroup>();
      surface = group?.variant == variant
          ? liquid.AdaptiveGlass.grouped(
              shape: liquidShape,
              quality: GlassMaterial.quality(context),
              child: content,
            )
          : liquid.AdaptiveGlass(
              shape: liquidShape,
              settings: GlassMaterial.settings(context, variant: variant),
              quality: GlassMaterial.quality(context),
              allowElevation: false,
              clipExpansion: clipExpansion,
              child: content,
            );
      surface = boundGlassSampling(surface, expansion: clipExpansion);
    }
    return DecoratedBox(
      decoration: ShapeDecoration(
        shape: shape,
        shadows: showShadow && opaque ? glassShadows(context) : const [],
      ),
      child: surface,
    );
  }
}

class _GlassState extends State<Glass> {
  final _contentKey = GlobalKey();

  @override
  Widget build(BuildContext context) => widget._build(context, _contentKey);
}

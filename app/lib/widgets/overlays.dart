import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/motion.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/glass/glass_material.dart';
import 'package:scrcpy_connect/widgets/glass/glass_preferences.dart';
import 'package:scrcpy_connect/widgets/glass/glass_menu.dart';
import 'package:scrcpy_connect/widgets/adaptive_window.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:scrcpy_connect/styles/locale.dart';

/// 确认框进入：1.2 倍缩到 1 并淡入约 400 毫秒；关闭只淡出
/// （interaction-motion「导航与覆盖层」）。
const alertEnterDuration = Duration(milliseconds: 400);
const alertExitDuration = shortTransitionDuration;
const _alertEnterScale = 1.2;

/// Ardot 确认框 37:752：标题区上内距 21、正文区下内距 20、标题与正文间距 6。
const _alertTitleTop = 21.0;
const _alertMessageBottom = 20.0;
const _alertTitleGap = 6.0;

/// 抽屉停靠在 9/16 与 0.9 屏高（interaction-motion「导航与覆盖层」）。
const _sheetCompactHeightFactor = 9 / 16;
const _sheetMaxHeightFactor = .9;

/// 承载正文和反馈的实体内容面；玻璃仅用于独立操作控件。
class ContentSurface extends StatelessWidget {
  const ContentSurface({
    super.key,
    required this.child,
    this.radius = DesignTokens.roundedXl,
    this.padding = EdgeInsets.zero,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.of(context).card,
    shape: RoundedSuperellipseBorder(
      borderRadius: BorderRadius.circular(radius),
    ),
    clipBehavior: Clip.antiAlias,
    child: Padding(padding: padding, child: child),
  );
}

/// 确认框 `alert`：宽 348、圆角 34；标题 `headline`，正文 `subheadline` 次要色；
/// 两个动作横排放得下时并排（主动作在右），放不下时纵排、取消在最下。
///
/// 默认是库的玻璃材质；[glass] 为假或系统要求降低透明度时为实体浮层面。
/// 动作区内的 [TextButton] / [OutlinedButton] 呈现为次要胶囊，[FilledButton] 为主要胶囊，
/// 高 48，标签 17 点 600。
class AppAlertDialog extends StatelessWidget {
  const AppAlertDialog({
    super.key,
    this.title,
    required this.content,
    this.actions = const [],
    this.glass = true,
  });

  final Widget? title;
  final Widget content;
  final List<Widget> actions;
  final bool glass;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final translucent = glass && !opaqueGlass(context);
    final secondary = translucent ? colors.glassFill : colors.block;
    final body = SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.only(
          top: _alertTitleTop,
          bottom: DesignTokens.componentAlertActionsPadding,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                DesignTokens.componentAlertPadding,
                0,
                DesignTokens.componentAlertPadding,
                _alertMessageBottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (title != null) ...[
                    DefaultTextStyle(style: type.headline, child: title!),
                    const SizedBox(height: _alertTitleGap),
                  ],
                  DefaultTextStyle(
                    style: type.subheadline.copyWith(
                      color: colors.textSecondary,
                    ),
                    child: content,
                  ),
                ],
              ),
            ),
            if (actions.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: DesignTokens.componentAlertActionsPadding,
                ),
                child: _AlertActions(secondary: secondary, actions: actions),
              ),
          ],
        ),
      ),
    );
    const shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(
        Radius.circular(DesignTokens.componentAlertRounded),
      ),
    );
    return Dialog(
      backgroundColor: colors.card.withAlpha(0),
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: DesignTokens.spacingLg,
        vertical: DesignTokens.spacingXxl,
      ),
      constraints: const BoxConstraints.tightFor(
        width: DesignTokens.componentAlertWidth,
      ),
      shape: shape,
      clipBehavior: Clip.none,
      child: Glass(
        solid: !glass,
        radius: DesignTokens.componentAlertRounded,
        child: body,
      ),
    );
  }
}

class _AlertActions extends StatelessWidget {
  const _AlertActions({required this.secondary, required this.actions});

  final Color secondary;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    const size = Size(
      DesignTokens.componentAlertActionsHeight,
      DesignTokens.componentAlertActionsHeight,
    );
    const padding = EdgeInsets.symmetric(horizontal: DesignTokens.spacingLg);
    final theme = Theme.of(context);
    // 确认框按钮标签 17 点 600（Ardot 37:757），中禁用动作保留原填充（design.md「按钮」）。
    final label = type.headline;
    final secondaryStyle = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(size),
      padding: const WidgetStatePropertyAll(padding),
      backgroundColor: WidgetStatePropertyAll(secondary),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.disabled)
            ? colors.disabled
            : colors.text,
      ),
      side: const WidgetStatePropertyAll(BorderSide.none),
      textStyle: WidgetStatePropertyAll(label),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
    );
    final scoped = theme.copyWith(
      textButtonTheme: TextButtonThemeData(
        style: secondaryStyle.merge(theme.textButtonTheme.style),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: secondaryStyle.merge(theme.outlinedButtonTheme.style),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          minimumSize: const WidgetStatePropertyAll(size),
          padding: const WidgetStatePropertyAll(padding),
          textStyle: WidgetStatePropertyAll(label),
          shape: const WidgetStatePropertyAll(StadiumBorder()),
        ).merge(theme.filledButtonTheme.style),
      ),
    );
    return Theme(
      data: scoped,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = DesignTokens.componentAlertActionsGap;
          // 两个按钮各需容纳约 4 个 17 点字与内距；大字时改为纵排。
          final scale = MediaQuery.textScalerOf(context);
          final minimum =
              2 * (scale.scale(4 * label.fontSize!) + padding.horizontal) + gap;
          final row = actions.length == 2 && constraints.maxWidth >= minimum;
          if (row) {
            return Row(
              spacing: gap,
              children: [for (final button in actions) Expanded(child: button)],
            );
          }
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: gap,
            children: actions.reversed.toList(),
          );
        },
      ),
    );
  }
}

/// 确认框与弹出层的路由：遮罩同时淡入，内容从 1.2 倍缩到 1 并淡入，关闭只淡出。
Future<T?> showAppDialog<T>({
  required BuildContext context,
  WidgetBuilder? builder,
  Widget? title,
  Widget? content,
  List<Widget> actions = const [],
  bool barrierDismissible = true,
  RouteSettings? routeSettings,
  Offset? anchorPoint,
}) {
  assert(builder != null || content != null);
  final reduced = reduceMotionOf(context);
  return showDialog<T>(
    context: context,
    barrierColor: AppColors.of(context).scrim,
    barrierDismissible: barrierDismissible,
    routeSettings: routeSettings,
    anchorPoint: anchorPoint,
    animationStyle: reduced
        ? AnimationStyle.noAnimation
        : const AnimationStyle(
            duration: alertEnterDuration,
            reverseDuration: alertExitDuration,
            curve: enterCurve,
          ),
    builder: (context) {
      final dialog =
          builder?.call(context) ??
          AppAlertDialog(title: title, content: content!, actions: actions);
      final animation = ModalRoute.of(context)?.animation;
      if (reduced || animation == null) return dialog;
      return AnimatedBuilder(
        animation: animation,
        child: dialog,
        builder: (context, child) {
          final exiting = animation.status == AnimationStatus.reverse;
          final scale = exiting
              ? 1.0
              : _alertEnterScale +
                    (1 - _alertEnterScale) *
                        enterCurve.transform(animation.value);
          return Transform.scale(scale: scale, child: child);
        },
      );
    },
  );
}

/// 抽屉：窄窗为库的 `GlassModalSheet`（玻璃底、液态拖动、停在中档与 0.9 屏高），
/// 宽窗与桌面为居中的玻璃表单面板（宽 440、圆角 34）。内容顶部用 [SheetHeader]。
///
/// 中档停在内容高度（不超过 9/16 屏高），内容短的抽屉不会留出大片空白。[fittedHeight]
/// 是调用方已知的内容高度（逻辑像素）；不给时打开前在根浮层里不可见地排版一次量出来。
/// 抽屉推到根导航器，内容拿到的继承数据与量高时相同。
Future<T?> showAppModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  double? fittedHeight,
  bool isDismissible = true,
  bool enableDrag = true,
  RouteSettings? routeSettings,
}) async {
  final colors = AppColors.of(context);
  final window = MediaQuery.sizeOf(context);
  final environment = windowEnvironmentOf(context);
  final centered =
      environment.isDesktopWindow ||
      WindowEnvironment.sizeClassFor(
            environment.width -
                environment.insets.left -
                environment.insets.right,
          ) !=
          WindowSizeClass.compact;
  Widget content(BuildContext context) =>
      Material(type: MaterialType.transparency, child: builder(context));
  if (centered) {
    return showAppDialog<T>(
      context: context,
      barrierDismissible: isDismissible,
      routeSettings: routeSettings,
      builder: (context) => Dialog(
        backgroundColor: colors.page.withAlpha(0),
        elevation: 0,
        insetPadding: const EdgeInsets.all(DesignTokens.spacingXxl),
        constraints: const BoxConstraints(
          maxWidth: DesignTokens.componentFormSheetWidth,
        ),
        clipBehavior: Clip.none,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: window.height * _sheetMaxHeightFactor,
          ),
          child: Glass(
            radius: DesignTokens.componentFormSheetRounded,
            child: content(context),
          ),
        ),
      ),
    );
  }
  final height = window.height;
  final compact = height * _sheetCompactHeightFactor;
  final bottomInset = MediaQuery.paddingOf(context).bottom;
  final quality = opaqueGlass(context) ? liquid.GlassQuality.minimal : null;
  final animationStyle = reduceMotionOf(context)
      ? AnimationStyle.noAnimation
      : null;
  final contentHeight = fittedHeight == null
      ? await _measureSheetContent(
          context,
          content,
          width: window.width - 2 * _sheetHorizontalMargin,
          maxHeight: height * _sheetMaxHeightFactor,
        )
      : fittedHeight + bottomInset;
  if (!context.mounted) return null;
  final fits = contentHeight != null && contentHeight <= compact;
  final fitted = contentHeight == null
      ? compact
      : math.min(compact, contentHeight + _sheetBottomMargin);
  return liquid.GlassModalSheet.show<T>(
    context: context,
    // 抽屉盖住底部导航与侧栏：推到根导航器，不推到分支导航器。
    useRootNavigator: true,
    builder: content,
    halfSize: fitted,
    fullSize: _sheetMaxHeightFactor,
    detents: fits
        ? const {liquid.GlassSheetDetent.medium}
        : const {liquid.GlassSheetDetent.medium, liquid.GlassSheetDetent.large},
    dismissible: isDismissible && enableDrag,
    isDismissible: isDismissible,
    barrierColor: colors.scrim,
    routeSettings: routeSettings,
    expandedColor: AppColors.light.page,
    expandedDarkColor: AppColors.dark.page,
    quality: quality,
    sheetAnimationStyle: animationStyle,
  );
}

/// 库抽屉两侧与底部的外边距（`GlassModalSheet` 默认值）。
const _sheetHorizontalMargin = 8.0;
const _sheetBottomMargin = 8.0;

/// 在根浮层里以抽屉宽度不可见地排版一次内容，返回其高度；浮层不可用时返回 null，
/// 调用方退回 9/16 屏高。内容不接收输入、焦点与读屏，动画停住。
Future<double?> _measureSheetContent(
  BuildContext context,
  WidgetBuilder content, {
  required double width,
  required double maxHeight,
}) async {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return null;
  final key = GlobalKey();
  final entry = OverlayEntry(
    builder: (context) => Positioned(
      left: 0,
      top: 0,
      width: width,
      child: IgnorePointer(
        child: ExcludeSemantics(
          child: ExcludeFocus(
            child: TickerMode(
              enabled: false,
              child: Opacity(
                opacity: 0,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxHeight),
                  child: KeyedSubtree(key: key, child: content(context)),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  overlay.insert(entry);
  try {
    await WidgetsBinding.instance.endOfFrame;
    final box = key.currentContext?.findRenderObject();
    return box is RenderBox && box.hasSize ? box.size.height : null;
  } finally {
    entry.remove();
  }
}

/// 抽屉与居中弹层的标题栏：标题居中（`headline`）；起始侧固定为玻璃圆形关闭键（✕），
/// 需要确认时尾侧为主色玻璃圆形确认键（✓）。两键 44 点，距边 12。
class SheetHeader extends StatelessWidget {
  const SheetHeader({
    super.key,
    required this.title,
    this.onClose,
    this.onConfirm,
    this.confirmLabel,
    this.closeLabel,
  });

  final String title;

  /// 默认关闭当前弹层且不返回结果。
  final VoidCallback? onClose;

  /// 为空时不显示确认键。
  final VoidCallback? onConfirm;
  final String? confirmLabel;
  final String? closeLabel;

  /// 标题栏高度：44 点按钮加上下各 12。
  static const height =
      DesignTokens.componentBarButtonSize + 2 * DesignTokens.spacingMd;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: height),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: DesignTokens.spacingMd),
      child: Row(
        children: [
          GlassToolbarIconButton(
            icon: const Icon(AppIcons.close),
            semanticLabel: closeLabel ?? context.l10n.commonClose,
            onPressed: onClose ?? () => Navigator.maybePop(context),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DesignTokens.spacingSm,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.of(context).headline,
                ),
              ),
            ),
          ),
          if (onConfirm != null)
            GlassToolbarIconButton(
              icon: const Icon(AppIcons.confirm),
              semanticLabel: confirmLabel ?? context.l10n.commonDone,
              tintColor: AppColors.of(context).primary,
              onPressed: onConfirm,
            )
          else
            const SizedBox.square(
              dimension: DesignTokens.componentBarButtonSize,
            ),
        ],
      ),
    ),
  );
}

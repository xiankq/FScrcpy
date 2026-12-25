import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/adaptive_button_row.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/motion.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/widgets/adaptive_window.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:fscrcpy/styles/locale.dart';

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

/// 居中弹窗的外壳：透明的 [Dialog] 加一块 `overlay` 玻璃。确认框、宽窗表单面板和
/// 自定布局的弹窗都从这里取得材质、圆角和实体回退，页面不自己拼 [Dialog]。
class AppDialogSurface extends StatelessWidget {
  const AppDialogSurface({
    super.key,
    required this.constraints,
    required this.insetPadding,
    required this.child,
    this.radius = DesignTokens.componentAlertRounded,
    this.padding = EdgeInsets.zero,
    this.glass = true,
  });

  final BoxConstraints constraints;
  final EdgeInsets insetPadding;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool glass;
  final Widget child;

  @override
  Widget build(BuildContext context) => Dialog(
    backgroundColor: AppColors.of(context).card.withAlpha(0),
    elevation: 0,
    insetPadding: insetPadding,
    constraints: constraints,
    shape: RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(radius)),
    ),
    clipBehavior: Clip.none,
    child: Glass(
      solid: !glass,
      variant: GlassVariant.overlay,
      radius: radius,
      padding: padding,
      child: child,
    ),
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
    return AppDialogSurface(
      glass: glass,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: DesignTokens.spacingLg,
        vertical: DesignTokens.spacingXxl,
      ),
      constraints: const BoxConstraints.tightFor(
        width: DesignTokens.componentAlertWidth,
      ),
      child: body,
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
      // 每个按钮的标签都能在等分宽度里排一行时并排，主动作在右；否则纵排，取消在最下。
      child: AdaptiveButtonRow(
        spacing: DesignTokens.componentAlertActionsGap,
        reverseWhenStacked: true,
        children: actions,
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
  return _showOverlay<T>(
    context,
    kind: _OverlayKind.alert,
    dismissible: barrierDismissible,
    settings: routeSettings,
    anchorPoint: anchorPoint,
    builder:
        builder ??
        (_) =>
            AppAlertDialog(title: title, content: content!, actions: actions),
  );
}

enum _OverlayKind { alert, panel, sheet }

Future<T?> _showOverlay<T>(
  BuildContext context, {
  required _OverlayKind kind,
  required WidgetBuilder builder,
  required bool dismissible,
  RouteBarrierBuilder? barrierBuilder,
  RouteSettings? settings,
  Offset? anchorPoint,
}) {
  final navigator = Navigator.of(context, rootNavigator: true);
  final themes = InheritedTheme.capture(from: context, to: navigator.context);
  return navigator.push(
    _OverlayRoute<T>(
      kind: kind,
      reduced: reduceMotionOf(context),
      barrierColor: AppColors.of(context).scrim,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      barrierDismissible: dismissible,
      barrierBuilder: barrierBuilder,
      settings: settings,
      anchorPoint: anchorPoint,
      pageBuilder: (context, _, _) {
        final page = themes.wrap(Builder(builder: builder));
        return kind == _OverlayKind.sheet ? page : SafeArea(child: page);
      },
    ),
  );
}

/// 路由统一驱动遮罩和内容。关闭时保留最后的布局，避免键盘收起或入场中断造成跳动。
class _OverlayRoute<T> extends RawDialogRoute<T> {
  _OverlayRoute({
    required this.kind,
    required bool reduced,
    required super.pageBuilder,
    required super.barrierLabel,
    required super.barrierColor,
    required super.barrierDismissible,
    super.barrierBuilder,
    super.settings,
    super.anchorPoint,
  }) : super(
         traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
         transitionDuration: reduced
             ? Duration.zero
             : switch (kind) {
                 _OverlayKind.alert => alertEnterDuration,
                 _OverlayKind.panel => shortTransitionDuration,
                 _OverlayKind.sheet => panelOpenDuration,
               },
       );

  final _OverlayKind kind;
  double? _exitStart;
  EdgeInsets _insets = EdgeInsets.zero;

  @override
  Duration get reverseTransitionDuration =>
      transitionDuration == Duration.zero ? Duration.zero : alertExitDuration;

  @override
  Curve get barrierCurve => Curves.linear;

  @override
  bool didPop(T? result) {
    final popped = super.didPop(result);
    if (popped) _exitStart = animation!.value;
    return popped;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final media = MediaQuery.of(context);
    if (_exitStart == null) _insets = media.viewInsets;
    final progress = enterCurve.transform(_exitStart ?? animation.value);
    final content = switch (kind) {
      _OverlayKind.alert => Transform.scale(
        scale: 1 + (_alertEnterScale - 1) * (1 - progress),
        child: child,
      ),
      _OverlayKind.panel => child,
      _OverlayKind.sheet => FractionalTranslation(
        translation: Offset(0, 1 - progress),
        child: child,
      ),
    };
    return MediaQuery(
      data: media.copyWith(viewInsets: _insets),
      child: FadeTransition(opacity: animation, child: content),
    );
  }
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
    // 宽窗固定玻璃采样区域，只淡入整个面板。缩放玻璃会同时缩放其背后的采样区域。
    return _showOverlay<T>(
      context,
      kind: _OverlayKind.panel,
      dismissible: isDismissible,
      settings: routeSettings,
      builder: (context) => AppDialogSurface(
        radius: DesignTokens.componentFormSheetRounded,
        insetPadding: const EdgeInsets.all(DesignTokens.spacingXxl),
        constraints: BoxConstraints(
          maxWidth: DesignTokens.componentFormSheetWidth,
          maxHeight: window.height * _sheetMaxHeightFactor,
        ),
        child: content(context),
      ),
    );
  }
  final height = window.height;
  final compact = height * _sheetCompactHeightFactor;
  final bottomInset = MediaQuery.paddingOf(context).bottom;
  final quality = opaqueGlass(context) ? liquid.GlassQuality.minimal : null;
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
  final controller = liquid.GlassModalSheetController();
  // 点遮罩、关闭按钮和返回键都由路由处理。只有实际下拉才启动抽屉自己的弹簧。
  return _showOverlay<T>(
    context,
    kind: _OverlayKind.sheet,
    // 等抽屉挂载后订阅拖动位置。下拉到屏幕外时，遮罩也应完全消失。
    barrierBuilder: (context, _, barrier) => LayoutBuilder(
      builder: (context, constraints) => ListenableBuilder(
        listenable: controller.progressListenable!,
        child: barrier,
        builder: (context, child) => Opacity(
          opacity: (controller.value * constraints.maxHeight / fitted).clamp(
            0.0,
            1.0,
          ),
          child: child,
        ),
      ),
    ),
    dismissible: isDismissible,
    settings: routeSettings,
    builder: (context) => Stack(
      fit: StackFit.expand,
      children: [
        liquid.GlassModalSheet(
          controller: controller,
          halfSize: fitted,
          fullSize: _sheetMaxHeightFactor,
          detents: fits
              ? const {liquid.GlassSheetDetent.medium}
              : const {
                  liquid.GlassSheetDetent.medium,
                  liquid.GlassSheetDetent.large,
                },
          dismissible: isDismissible && enableDrag,
          expandedColor: AppColors.light.page,
          expandedDarkColor: AppColors.dark.page,
          settings: GlassMaterial.overlaySettings(context),
          quality: quality,
          onStateChanged: (state) {
            if (state == liquid.GlassSheetState.hidden) Navigator.pop(context);
          },
          child: Builder(builder: content),
        ),
      ],
    ),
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

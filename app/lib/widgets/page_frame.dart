import 'dart:math' as math;

import 'package:scrcpy_connect/router/navigation.dart';
import 'package:scrcpy_connect/widgets/page_chrome.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/gestures.dart' show Drag;
import 'package:flutter/physics.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scrcpy_connect/widgets/glass/glass_preferences.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:go_router/go_router.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/glass/glass_menu.dart';
import 'package:scrcpy_connect/widgets/glass/glass_material.dart';
import 'package:scrcpy_connect/widgets/glass/glass_overlays.dart';
import 'package:scrcpy_connect/widgets/adaptive_window.dart';
import 'package:scrcpy_connect/widgets/desktop_window_frame.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;

typedef PageSearch = ({TextEditingController controller, String hint});

/// 页头（Ardot 页头 37:795）：安全区下高 72，背景透明，身后是顶部渐隐。
///
/// - 根页：`page-title` 标题起始距边 16，尾部玻璃按钮或按钮组距边 8。
/// - 子页：起始为 44 点玻璃返回键，距边 8；`title3` 标题紧跟其后，间距 8。
/// - 选择：起始为关闭（[leading]），所选数量居中，尾部为全选或取消全选。

class PageFrame extends StatefulWidget {
  const PageFrame({
    super.key,
    required this.title,
    required this.child,
    this.root = false,
    this.pane = false,
    this.titleContent,
    this.search,
    this.primaryScrollController,
    this.titleStyle,
    this.headerHeight = DesignTokens.componentPageBarHeight,
    this.actions,
    this.groupHorizontalActions = true,
    this.trailingAction,
    this.bottom,
    this.onBack,
    this.leading,
    this.backgroundColor,
  });
  final String title;
  final Widget child;
  final bool root;
  final bool pane;
  final Widget? titleContent;
  final PageSearch? search;
  final ScrollController? primaryScrollController;
  final TextStyle? titleStyle;
  final double headerHeight;
  final List<Widget>? actions;

  /// 页头相邻的两个及以上图标按钮（含搜索）合成一个玻璃胶囊（design.md「按钮」）。
  /// 为假时逐个摆放。竖栏始终逐个摆放。
  final bool groupHorizontalActions;
  final Widget? trailingAction;

  /// Material is owned by the footer widget. PageFrame provides its layout.
  final Widget? bottom;
  final VoidCallback? onBack;
  final Widget? leading;
  final Color? backgroundColor;

  @override
  State<PageFrame> createState() => _PageFrameState();
}

class _PageFrameState extends State<PageFrame>
    with SingleTickerProviderStateMixin {
  bool _searchOpen = false;

  /// 搜索展开进度：0 为页头，1 为搜索框。弹簧驱动，可在途中反向。
  late final AnimationController _searchMotion = AnimationController.unbounded(
    vsync: this,
  )..addListener(() => setState(() {}));
  final _searchButtonKey = GlobalKey(debugLabel: '页头搜索按钮');
  final _toolbarKey = GlobalKey(debugLabel: '页头');
  Rect? _searchOrigin;
  final _searchFocus = FocusNode(debugLabel: '页头搜索');
  final _searchButtonFocus = FocusNode(debugLabel: '打开搜索');
  ScrollableState? _contentScrollable;
  ScrollPosition? get _contentPosition {
    final controller = widget.primaryScrollController;
    if (controller != null) {
      return controller.hasClients ? controller.position : null;
    }
    return _contentScrollable?.mounted == true
        ? _contentScrollable!.position
        : null;
  }

  Drag? _headerDrag;

  @override
  void didUpdateWidget(PageFrame oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.primaryScrollController != widget.primaryScrollController) {
      _headerDrag?.cancel();
    }
  }

  ScrollPosition? _rememberPosition(BuildContext? context) {
    final scrollable = context == null ? null : Scrollable.maybeOf(context);
    _contentScrollable = scrollable ?? _contentScrollable;
    return scrollable?.position;
  }

  @override
  void dispose() {
    _headerDrag?.cancel();
    _searchMotion.dispose();
    _searchFocus.dispose();
    _searchButtonFocus.dispose();
    super.dispose();
  }

  void _animateSearch(double target) {
    if (GlassMaterial.reduceMotion(context)) {
      _searchMotion.value = target;
      return;
    }
    _searchMotion.animateWith(
      SpringSimulation(
        _searchSpring,
        _searchMotion.value,
        target,
        _searchMotion.velocity,
        // 弹簧在容差内就停；不贴到终点时收起后残留一层玻璃盖住搜索按钮。
        snapToEnd: true,
      ),
    );
  }

  void _openSearch() {
    if (widget.search == null || _searchOpen) return;
    final button = _searchButtonKey.currentContext?.findRenderObject();
    final host = _toolbarKey.currentContext?.findRenderObject();
    _searchOrigin =
        button is RenderBox &&
            host is RenderBox &&
            button.hasSize &&
            button.attached &&
            host.attached
        ? button.localToGlobal(Offset.zero, ancestor: host) & button.size
        : null;
    setState(() => _searchOpen = true);
    _animateSearch(1);
    _searchFocus.requestFocus();
  }

  void _closeSearch() {
    _searchFocus.unfocus();
    widget.search?.controller.clear();
    setState(() => _searchOpen = false);
    _animateSearch(0);
    // 页头在本帧重建后才重新可聚焦。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_searchOpen) _searchButtonFocus.requestFocus();
    });
  }

  int _headerLines(BuildContext context, BoxConstraints constraints) =>
      constraints.maxHeight - MediaQuery.viewInsetsOf(context).bottom < 400
      ? 1
      : 2;

  TextStyle _titleStyle(BuildContext context) {
    if (widget.titleStyle case final style?) return style;
    final type = AppTypography.of(context);
    final compact =
        MediaQuery.sizeOf(context).height -
            MediaQuery.viewInsetsOf(context).bottom <
        400;
    return widget.root && !compact ? type.pageTitle : type.title3;
  }

  double _toolbarHeight(
    BuildContext context,
    BoxConstraints constraints, {
    bool includeActions = true,
  }) {
    final width =
        (constraints.maxWidth.clamp(0, DesignTokens.componentPageMaxWidth) -
                DesignTokens.componentBarButtonSize *
                    ((includeActions ? (widget.actions?.length ?? 0) : 0) +
                        (widget.trailingAction == null ? 0 : 1) +
                        2))
            .clamp(1.0, double.infinity);
    final painter = TextPainter(
      text: TextSpan(text: widget.title, style: _titleStyle(context)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      maxLines: _headerLines(context, constraints),
    )..layout(maxWidth: width);
    final height = painter.height;
    painter.dispose();
    return (height + DesignTokens.spacingMd).clamp(
      widget.headerHeight,
      double.infinity,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final router = GoRouter.maybeOf(context);
      final hasBack =
          widget.leading != null ||
          (widget.onBack != null ||
              !widget.root &&
                  !widget.pane &&
                  router != null &&
                  (router.canPop() ||
                      !['/devices', '/transfers', '/settings'].contains(
                        router.routeInformationProvider.value.uri.path,
                      )));
      final hasWindowChrome = DesktopWindowInsets.of(context) != null;
      final platformBar = liquid.GlassVerticalBar.maybeOf(context);
      final workspaceToolbar =
          widget.pane ||
          hasWindowChrome ||
          (platformBar == null &&
              windowEnvironmentOf(context).usesWorkspaceToolbar);
      final verticalBar = workspaceToolbar ? null : platformBar;
      final search = widget.search;
      final searching = search != null && _searchOpen;
      final searchProgress = search == null
          ? 0.0
          : _searchMotion.value.clamp(0.0, 1.0).toDouble();
      final searchVisible = search != null && (searching || searchProgress > 0);
      final bodyStyle = AppTypography.of(context).body;
      final searchHeight = math.max(
        DesignTokens.componentSearchFieldHeight,
        MediaQuery.textScalerOf(context).scale(bodyStyle.fontSize!) *
                (bodyStyle.height ?? 1) +
            2 * DesignTokens.spacingSm,
      );
      final toolbarHeight = math.max(
        _toolbarHeight(
          context,
          constraints,
          includeActions: verticalBar == null,
        ),
        search == null ? 0.0 : searchHeight + DesignTokens.spacingXs,
      );
      final titleStyle = _titleStyle(context);
      final headerTitle =
          widget.titleContent ??
          Text(
            widget.title,
            maxLines: _headerLines(context, constraints),
            overflow: TextOverflow.ellipsis,
            style: titleStyle,
          );
      // 页头与搜索层始终是同一结构，开合搜索不重建页头按钮，焦点与快捷键保持有效。
      // AppBar 自己让出状态栏，搜索层要扣掉同一段，胶囊才落在页头那一行。
      Widget withSearch(Widget toolbar, {double inset = 0}) {
        final hide = (searchProgress * 2.5).clamp(0.0, 1.0).toDouble();
        final hidden = searching;
        return Stack(
          key: _toolbarKey,
          children: [
            IgnorePointer(
              ignoring: hidden,
              child: ExcludeSemantics(
                excluding: hidden,
                child: ExcludeFocus(
                  excluding: hidden,
                  child: Opacity(opacity: 1 - hide, child: toolbar),
                ),
              ),
            ),
            if (searchVisible)
              Positioned.fill(
                child: _SearchMorph(
                  progress: searchProgress,
                  origin: _searchOrigin,
                  search: search,
                  focus: _searchFocus,
                  onClose: _closeSearch,
                  height: searchHeight,
                  inset: inset,
                  interactive: searching,
                ),
              ),
          ],
        );
      }

      final safe = MediaQuery.paddingOf(context);
      final extraTop = verticalBar == null
          ? 0.0
          : math.max(0.0, verticalBar.rowTop - safe.top);
      final extraSide = verticalBar == null
          ? 0.0
          : math.max(
              0.0,
              verticalBar.width -
                  (verticalBar.edge == liquid.GlassVerticalBarEdge.leading
                      ? safe.left
                      : safe.right) +
                  DesignTokens.spacingSm,
            );
      final top = workspaceToolbar ? 0.0 : safe.top + toolbarHeight + extraTop;
      final sideInsets = EdgeInsets.only(
        left: verticalBar?.edge == liquid.GlassVerticalBarEdge.leading
            ? safe.left + extraSide
            : 0,
        right: verticalBar?.edge == liquid.GlassVerticalBarEdge.trailing
            ? safe.right + extraSide
            : 0,
      );
      final backLabel = MaterialLocalizations.of(context).backButtonTooltip;
      final onBack = widget.onBack ?? () => closePage<void>(context);
      final actions = widget.actions ?? const <Widget>[];
      final groupSearch =
          widget.groupHorizontalActions &&
          actions.isNotEmpty &&
          verticalBar == null;
      final searchButton = search == null
          ? null
          : groupSearch
          ? GlassActionIcon(
              key: const ValueKey('page-search-open'),
              focusNode: _searchButtonFocus,
              tooltip: search.hint,
              onPressed: _openSearch,
              icon: const Icon(AppIcons.search),
            )
          : Tooltip(
              message: search.hint,
              excludeFromSemantics: true,
              child: GlassToolbarIconButton(
                key: const ValueKey('page-search-open'),
                focusNode: _searchButtonFocus,
                semanticLabel: search.hint,
                onPressed: _openSearch,
                icon: const Icon(AppIcons.search),
              ),
            );
      final keyedSearchButton = searchButton == null
          ? null
          : KeyedSubtree(key: _searchButtonKey, child: searchButton);
      final trailingAction = widget.trailingAction;
      final actionGroups = [
        if (groupSearch)
          GlassToolbarGroup(children: [?keyedSearchButton, ...actions])
        else ...[
          ?keyedSearchButton,
          if (widget.groupHorizontalActions && actions.length > 1)
            GlassToolbarGroup(children: actions)
          else
            for (final action in actions) GlassToolbarGroup(children: [action]),
        ],
      ];
      final horizontalActions = actionGroups.isEmpty
          ? null
          : Row(
              mainAxisSize: MainAxisSize.min,
              spacing: DesignTokens.componentPageBarGap,
              children: actionGroups,
            );
      // 尾部按钮距边 8（Ardot 页头 37:784/37:787 右内距）。
      const actionMargin = DesignTokens.spacingSm;
      final clear = AppColors.of(context).page.withAlpha(0);
      final selection = widget.leading != null && !searching;
      final appBar = AppBar(
        toolbarHeight: toolbarHeight,
        backgroundColor: clear,
        surfaceTintColor: clear,
        elevation: 0,
        scrolledUnderElevation: 0,
        forceMaterialTransparency: true,
        automaticallyImplyLeading: false,
        centerTitle: selection,
        leadingWidth:
            DesignTokens.spacingSm + DesignTokens.componentBarButtonSize,
        titleSpacing: hasBack && !searching
            ? DesignTokens.spacingSm
            : DesignTokens.spacingLg,
        leading: searching || verticalBar != null || !hasBack
            ? null
            : Padding(
                padding: const EdgeInsetsDirectional.only(
                  start: DesignTokens.spacingSm,
                ),
                child: Center(
                  child:
                      widget.leading ??
                      Tooltip(
                        message: backLabel,
                        excludeFromSemantics: true,
                        child: GlassToolbarIconButton(
                          semanticLabel: backLabel,
                          onPressed: onBack,
                          icon: const Icon(AppIcons.back),
                        ),
                      ),
                ),
              ),
        title: headerTitle,
        actions: [
          if (verticalBar == null && horizontalActions != null)
            Padding(
              padding: EdgeInsets.only(
                right: trailingAction == null
                    ? 0
                    : DesignTokens.componentPageBarGap,
              ),
              child: Center(child: horizontalActions),
            ),
          if (trailingAction != null) Center(child: trailingAction),
          if (trailingAction != null ||
              (verticalBar == null && horizontalActions != null))
            SizedBox(width: actionMargin),
        ],
      );
      final scaffold = Scaffold(
        backgroundColor: widget.backgroundColor,
        extendBodyBehindAppBar: true,
        extendBody: true,
        appBar: workspaceToolbar
            ? null
            : PreferredSize(
                preferredSize: Size.fromHeight(toolbarHeight + extraTop),
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  excludeFromSemantics: true,
                  onTap: () {},
                  onVerticalDragStart: (details) {
                    _headerDrag = _contentPosition?.drag(
                      details,
                      () => _headerDrag = null,
                    );
                  },
                  onVerticalDragUpdate: (details) =>
                      _headerDrag?.update(details),
                  onVerticalDragEnd: (details) => _headerDrag?.end(details),
                  onVerticalDragCancel: () => _headerDrag?.cancel(),
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: DesignTokens.componentPageMaxWidth,
                      ),
                      // The title plane is ordinary chrome. Only its
                      // independently interactive buttons own glass surfaces;
                      // a glass parent would clip their optical overshoot and
                      // turn the whole navigation strip into a frosted panel.
                      child: Padding(
                        padding: EdgeInsets.only(
                          top: extraTop,
                          left:
                              verticalBar?.edge ==
                                  liquid.GlassVerticalBarEdge.leading
                              ? extraSide
                              : 0,
                          right:
                              verticalBar?.edge ==
                                  liquid.GlassVerticalBarEdge.trailing
                              ? extraSide
                              : 0,
                        ),
                        child: withSearch(
                          appBar,
                          inset: MediaQuery.paddingOf(context).top,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
        body: Builder(
          builder: (context) => PageChromePadding(
            padding: EdgeInsets.only(
              top: top,
              bottom:
                  (MediaQuery.paddingOf(context).bottom -
                          (widget.bottom == null
                              ? 0
                              : MediaQuery.viewInsetsOf(context).bottom))
                      .clamp(0, double.infinity),
            ),
            child: SafeArea(
              top: false,
              bottom: false,
              minimum: sideInsets,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (workspaceToolbar)
                    withSearch(
                      _WorkspaceToolbar(
                        title: widget.title,
                        titleContent: widget.titleContent,
                        titleStyle: _titleStyle(context),
                        leading: searching ? null : widget.leading,
                        actions: horizontalActions,
                        actionMargin: actionMargin,
                        trailingAction: trailingAction,
                        onBack: onBack,
                        hasBack: hasBack && !searching,
                        draggableTitle: !searching,
                      ),
                    ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: DesignTokens.componentPageMaxWidth,
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            NotificationListener<ScrollMetricsNotification>(
                              onNotification: (notification) {
                                _rememberPosition(notification.context);
                                return false;
                              },
                              child: NotificationListener<ScrollNotification>(
                                onNotification: (notification) {
                                  final position = _rememberPosition(
                                    notification.context,
                                  );
                                  if (notification.metrics.axis ==
                                          Axis.vertical &&
                                      notification.depth <= 1 &&
                                      (widget.primaryScrollController == null ||
                                          position == _contentPosition)) {}
                                  return false;
                                },
                                child: widget.child,
                              ),
                            ),
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: PageChromeProtection(
                                height: top,
                                backgroundColor:
                                    widget.backgroundColor ??
                                    AppColors.of(context).page,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: widget.bottom == null
            ? null
            : Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(context).bottom,
                ),
                child: SafeArea(
                  minimum: sideInsets,
                  child: Align(
                    alignment: Alignment.topCenter,
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: DesignTokens.componentPageMaxWidth,
                      ),
                      child: Padding(
                        // 底部固定动作左右 16，底边留出安全区和 8。
                        padding: const EdgeInsets.fromLTRB(
                          DesignTokens.spacingLg,
                          DesignTokens.spacingSm,
                          DesignTokens.spacingLg,
                          DesignTokens.spacingSm,
                        ),
                        child: SizedBox(
                          width: double.infinity,
                          child: widget.bottom,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
      );
      final verticalActions = <Widget>[
        if (!searching && widget.leading != null)
          widget.leading!
        else if (!searching && hasBack)
          GlassToolbarIconButton(
            semanticLabel: backLabel,
            onPressed: onBack,
            icon: const Icon(AppIcons.back),
          ),
        ?searchButton,
        for (final action in actions) GlassToolbarGroup(children: [action]),
      ];
      final page = verticalBar == null || verticalActions.isEmpty
          ? scaffold
          : Stack(
              fit: StackFit.expand,
              children: [
                scaffold,
                GlassSideToolbar(bar: verticalBar, children: verticalActions),
              ],
            );
      if (search == null) return page;
      return PopScope(
        canPop: !searching,
        onPopInvokedWithResult: (popped, _) {
          if (!popped && searching) _closeSearch();
        },
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.keyF, meta: true):
                _openSearch,
            const SingleActivator(LogicalKeyboardKey.keyF, control: true):
                _openSearch,
            if (searching)
              const SingleActivator(LogicalKeyboardKey.escape): _closeSearch,
          },
          child: Focus(autofocus: true, child: page),
        ),
      );
    },
  );
}

/// 页头搜索的液态展开（库的搜索型标签栏同款弹簧）：搜索按钮的玻璃圆变成搜索胶囊，
/// 关闭键从胶囊尾端分离成独立玻璃圆；两者在同一玻璃层里融合，静止时各自独立。
class _SearchMorph extends StatelessWidget {
  const _SearchMorph({
    required this.progress,
    required this.origin,
    required this.search,
    required this.focus,
    required this.onClose,
    required this.height,
    required this.inset,
    required this.interactive,
  });

  final double progress;
  final Rect? origin;
  final PageSearch search;
  final FocusNode focus;
  final VoidCallback onClose;
  final double height;

  /// 层顶部被状态栏占去的高度；目标位置在其下方的页头行里居中。
  final double inset;
  final bool interactive;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final colors = AppColors.of(context);
      final type = AppTypography.of(context);
      final size = constraints.biggest;
      const button = DesignTokens.componentBarButtonSize;
      const margin = DesignTokens.spacingSm;
      final top = inset + (size.height - inset - math.max(height, button)) / 2;
      final rtl = Directionality.of(context) == TextDirection.rtl;
      final closeTarget = Rect.fromLTWH(
        rtl ? margin : size.width - margin - button,
        top + (math.max(height, button) - button) / 2,
        button,
        button,
      );
      final fieldTarget = Rect.fromLTRB(
        rtl ? closeTarget.right + margin : DesignTokens.spacingLg,
        top + (math.max(height, button) - height) / 2,
        rtl ? size.width - DesignTokens.spacingLg : closeTarget.left - margin,
        top + (math.max(height, button) + height) / 2,
      );
      final start = origin ?? closeTarget;
      final t = progress;
      final field = Rect.lerp(start, fieldTarget, t)!;
      final close = Rect.lerp(start, closeTarget, t)!;
      // 内容在形状基本成形后出现。
      final contentOpacity = ((t - .45) / .55).clamp(0.0, 1.0).toDouble();
      final opaque = opaqueGlass(context);
      Widget surface(Rect rect, {required bool circle, required Widget child}) {
        final shape = circle
            ? const liquid.LiquidOval()
            : liquid.LiquidRoundedSuperellipse(borderRadius: rect.height / 2);
        return Positioned.fromRect(
          rect: rect,
          child: opaque
              ? DecoratedBox(
                  decoration: ShapeDecoration(
                    color: glassSolidColor(context),
                    shape: circle
                        ? const CircleBorder()
                        : const StadiumBorder(),
                    shadows: glassShadows(context),
                  ),
                  child: child,
                )
              : liquid.AdaptiveGlass.grouped(
                  shape: shape,
                  quality: GlassMaterial.quality(context),
                  child: child,
                ),
        );
      }

      final stack = Stack(
        clipBehavior: Clip.none,
        children: [
          surface(
            field,
            circle: false,
            child: Opacity(
              opacity: contentOpacity,
              child: IgnorePointer(
                ignoring: !interactive,
                child: Row(
                  children: [
                    const SizedBox(
                      width: DesignTokens.componentSearchFieldPadding,
                    ),
                    Icon(
                      AppIcons.search,
                      size: DesignTokens.componentSectionGlyphSize,
                      color: colors.textSecondary,
                    ),
                    const SizedBox(width: DesignTokens.spacingSm),
                    Expanded(
                      child: TextField(
                        key: const ValueKey('page-search-field'),
                        controller: search.controller,
                        focusNode: focus,
                        style: type.body,
                        textInputAction: TextInputAction.search,
                        textAlignVertical: TextAlignVertical.center,
                        cursorColor: colors.primary,
                        decoration: InputDecoration(
                          hintText: search.hint,
                          hintStyle: type.body.copyWith(
                            color: colors.textSecondary,
                          ),
                          isDense: true,
                          border: InputBorder.none,
                          // 主题的聚焦描边会补到未设置的字段上；玻璃胶囊本身就是输入框外形。
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          constraints: const BoxConstraints(),
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                    ),
                    ValueListenableBuilder(
                      valueListenable: search.controller,
                      builder: (context, value, _) => value.text.isEmpty
                          ? const SizedBox(width: DesignTokens.spacingSm)
                          : IconButton(
                              tooltip: '清除搜索',
                              onPressed: search.controller.clear,
                              icon: const Icon(LucideIcons.circleX),
                              iconSize: DesignTokens.componentSectionGlyphSize,
                              color: colors.textSecondary,
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          surface(
            close,
            circle: true,
            child: Opacity(
              opacity: contentOpacity,
              child: IgnorePointer(
                ignoring: !interactive,
                child: Semantics(
                  button: true,
                  label: '关闭搜索',
                  onTap: interactive ? onClose : null,
                  excludeSemantics: true,
                  child: IconButton(
                    tooltip: '关闭搜索',
                    onPressed: onClose,
                    icon: const Icon(AppIcons.close),
                    iconSize: DesignTokens.componentBarGlyphSize,
                    color: colors.text,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
      return opaque
          ? stack
          : liquid.AdaptiveLiquidGlassLayer(
              settings: Glass.optics(brightness: Theme.of(context).brightness),
              quality: GlassMaterial.quality(context),
              blendAmount: _searchBlend * (1 - t) + _searchRestBlend * t,
              clipBehavior: Clip.none,
              child: stack,
            );
    },
  );
}

/// 搜索展开弹簧：与库的搜索型标签栏一致（质量 1、刚度 350、阻尼 30）。
const _searchSpring = SpringDescription(mass: 1, stiffness: 350, damping: 30);

/// 展开途中胶囊与关闭键的融合半径；静止时保留少量融合，两形状相邻处仍有液态衔接。
const _searchBlend = 18.0;
const _searchRestBlend = 4.0;

/// Carries page identity and actions within the workspace.
class _WorkspaceToolbar extends StatelessWidget {
  const _WorkspaceToolbar({
    required this.title,
    required this.titleContent,
    required this.titleStyle,
    required this.leading,
    required this.actions,
    required this.actionMargin,
    required this.trailingAction,
    required this.onBack,
    required this.hasBack,
    required this.draggableTitle,
  });

  final String title;
  final Widget? titleContent;
  final TextStyle? titleStyle;
  final Widget? leading;
  final Widget? actions;
  final double actionMargin;
  final Widget? trailingAction;
  final VoidCallback onBack;
  final bool hasBack;
  final bool draggableTitle;

  @override
  Widget build(BuildContext context) {
    final backLabel = MaterialLocalizations.of(context).backButtonTooltip;
    final window = DesktopWindowInsets.of(context);
    final trailing = <Widget>[?actions, ?trailingAction];
    final heading = ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: DesignTokens.componentBarButtonSize,
      ),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        heightFactor: 1,
        child:
            titleContent ??
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: titleStyle,
            ),
      ),
    );
    final leadingSlot = leading != null || hasBack;
    // 页头行高 72，位于安全区或桌面沉浸标题栏之下；起始距边根页 16、有返回时 8。
    return Padding(
      padding: EdgeInsets.fromLTRB(
        leadingSlot ? DesignTokens.spacingSm : DesignTokens.spacingLg,
        math.max(MediaQuery.paddingOf(context).top, window?.top ?? 0),
        actionMargin,
        0,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: DesignTokens.componentPageMaxWidth,
          minHeight: DesignTokens.componentPageBarHeight,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (leading != null)
              leading!
            else if (hasBack)
              Tooltip(
                message: backLabel,
                excludeFromSemantics: true,
                child: GlassToolbarIconButton(
                  semanticLabel: backLabel,
                  onPressed: onBack,
                  icon: const Icon(AppIcons.back),
                ),
              ),
            if (leadingSlot) const SizedBox(width: DesignTokens.spacingSm),
            Expanded(
              child: DesktopWindowDragArea(
                enabled: draggableTitle,
                child: heading,
              ),
            ),
            if (trailing.isNotEmpty) ...[
              const SizedBox(width: DesignTokens.spacingSm),
              ...trailing,
            ],
          ],
        ),
      ),
    );
  }
}

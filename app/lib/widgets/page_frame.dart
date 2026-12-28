import 'dart:math' as math;

import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/gestures.dart' show Drag;
import 'package:flutter/rendering.dart' show ScrollDirection;
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:go_router/go_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/motion.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/styles/density.dart';
import 'package:fscrcpy/widgets/glass/glass_action_bar.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/desktop_window_frame.dart';
import 'package:fscrcpy/widgets/page_frame_metrics.dart';
import 'package:fscrcpy/widgets/page_search_morph.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/widgets/workspace_toolbar.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;

export 'package:fscrcpy/widgets/page_search_morph.dart' show PageSearch;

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
    this.subtitle,
    this.wide = false,
    this.contentMaxWidth = DesignTokens.componentPageMaxWidth,
    this.root = false,
    this.pane = false,
    this.titleContent,
    this.search,
    this.searchOnEntry = false,
    this.onSearchSubmitted,
    this.primaryScrollController,
    this.titleStyle,
    this.headerHeight = DesignTokens.componentPageBarHeight,
    this.actions,
    this.groupHorizontalActions = true,
    this.trailingAction,
    this.bottom,
    this.toolbar,
    this.extendBody = true,
    this.onBack,
    this.leading,
    this.backgroundColor,
  });
  final String title;
  final Widget child;

  /// 标题下的一行小字，说明这页在操作哪台设备；高度不够时省略。
  final String? subtitle;

  /// 正文铺满窗格，用于宫格和文件列表；读文字的页面保持最大宽度。
  final bool wide;
  final double contentMaxWidth;
  final bool root;
  final bool pane;
  final Widget? titleContent;
  final PageSearch? search;
  final bool searchOnEntry;
  final ValueChanged<String>? onSearchSubmitted;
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

  /// 对当前内容的几项操作（`GlassActionBar`）。手指操作时停在底边，往下看内容时收起，
  /// 往回滑或到底时出现；桌面窗口够宽时放进页头，不挡住列表靠下的几行。
  final Widget? toolbar;
  final bool extendBody;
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
  /// 只有页头与搜索层随它逐帧重建（见 `withSearch`），页面其余部分不重建。
  late final AnimationController _searchMotion = AnimationController.unbounded(
    vsync: this,
  );
  final _titleHeight = PageTitleHeight();
  final _subtitleHeight = PageTitleHeight();
  double get _maxWidth =>
      widget.wide ? double.infinity : widget.contentMaxWidth;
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
  final _toolbarAway = ValueNotifier(false);

  void _followScroll(ScrollNotification notification) {
    final metrics = notification.metrics;
    if (notification.depth > 1 || metrics.axis != Axis.vertical) return;
    if (metrics.extentAfter <= 0 || metrics.extentBefore <= 0) {
      _toolbarAway.value = false;
    } else if (notification is UserScrollNotification) {
      switch (notification.direction) {
        case ScrollDirection.reverse:
          _toolbarAway.value = true;
        case ScrollDirection.forward:
          _toolbarAway.value = false;
        case ScrollDirection.idle:
      }
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.searchOnEntry) {
      _searchOpen = true;
      _searchMotion.value = 1;
      _searchFocus.requestFocus();
    }
  }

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
    _toolbarAway.dispose();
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
        pageSearchSpring,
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

  TextStyle _titleStyle(BuildContext context, PageFrameMetrics metrics) {
    if (widget.titleStyle case final style?) return style;
    final type = AppTypography.of(context);
    return widget.root && !metrics.compactView ? type.pageTitle : type.title3;
  }

  double _toolbarHeight(
    BuildContext context,
    BoxConstraints constraints,
    PageFrameMetrics metrics, {
    bool includeActions = true,
  }) {
    final width =
        (constraints.maxWidth.clamp(0, _maxWidth) -
                DesignTokens.componentBarButtonSize *
                    ((includeActions ? (widget.actions?.length ?? 0) : 0) +
                        (widget.trailingAction == null ? 0 : 1) +
                        2))
            .clamp(1.0, double.infinity)
            .toDouble();
    final height = _titleHeight.measure(
      text: widget.title,
      style: _titleStyle(context, metrics),
      direction: Directionality.of(context),
      scaler: MediaQuery.textScalerOf(context),
      // 页头标题始终单行（design.md「页面结构」）。
      maxLines: 1,
      maxWidth: width,
    );
    final subtitle = widget.subtitle;
    final secondary = subtitle == null || metrics.compactBox
        ? 0.0
        : _subtitleHeight.measure(
            text: subtitle,
            style: AppTypography.of(context).footnote,
            direction: Directionality.of(context),
            scaler: MediaQuery.textScalerOf(context),
            maxLines: 1,
            maxWidth: width,
          );
    return (height + secondary + DesignTokens.spacingMd).clamp(
      widget.headerHeight,
      double.infinity,
    );
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => PageFrameMetricsScope(
      boxHeight: constraints.maxHeight,
      child: Builder(builder: (context) => _buildFrame(context, constraints)),
    ),
  );

  Widget _buildFrame(BuildContext context, BoxConstraints constraints) {
    final metrics = PageFrameMetrics.of(context);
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
        (platformBar == null && metrics.workspaceWindow);
    final toolbar = widget.toolbar;
    final inlineToolbar =
        toolbar != null &&
        workspaceToolbar &&
        pointerDensity &&
        constraints.maxWidth >= DesignTokens.componentPageMaxWidth;
    final bottom = widget.bottom ?? (inlineToolbar ? null : toolbar);
    final verticalBar = workspaceToolbar ? null : platformBar;
    final onBack = widget.onBack ?? () => closePage<void>(context);
    final search = widget.search;
    final searching = search != null && _searchOpen;
    final searchHeight = pageSearchFieldHeight(context);
    final toolbarHeight = math.max(
      _toolbarHeight(
        context,
        constraints,
        metrics,
        includeActions: verticalBar == null,
      ),
      search == null ? 0.0 : searchHeight + DesignTokens.spacingXs,
    );
    final titleStyle = _titleStyle(context, metrics);
    final subtitle = metrics.compactBox ? null : widget.subtitle;
    final titleContent =
        widget.titleContent ??
        (subtitle == null
            ? null
            : Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SingleLineText(widget.title, style: titleStyle),
                  SingleLineText(
                    subtitle,
                    style: AppTypography.of(context).footnote
                        .copyWith(color: AppColors.of(context).textSecondary),
                  ),
                ],
              ));
    final headerTitle =
        titleContent ?? SingleLineText(widget.title, style: titleStyle);
    // 页头与搜索层始终是同一结构，开合搜索不重建页头按钮，焦点与快捷键保持有效。
    // AppBar 自己让出状态栏，搜索层要扣掉同一段，胶囊才落在页头那一行。
    // 搜索开合逐帧只重建这一层；页头本身作为 child 传入，不随动画重建。
    // 页头的玻璃按钮共用一次背景采样（库的 GlassBackdropGroup），外观与各自成层时相同。
    // 采样组放在淡出层里面，淡出时组内按钮仍在同一渲染通道。
    Widget withSearch(Widget toolbar, {double inset = 0}) => AnimatedBuilder(
      animation: _searchMotion,
      child: liquid.GlassBackdropGroup(child: toolbar),
      builder: (context, toolbar) {
        final searchProgress = search == null
            ? 0.0
            : _searchMotion.value.clamp(0.0, 1.0).toDouble();
        final searchVisible =
            search != null && (searching || searchProgress > 0);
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
                child: PageSearchMorph(
                  progress: searchProgress,
                  origin: _searchOrigin,
                  search: search,
                  focus: _searchFocus,
                  onClose: widget.searchOnEntry ? onBack : _closeSearch,
                  onSubmitted: widget.onSearchSubmitted,
                  height: searchHeight,
                  inset: inset,
                  interactive: searching,
                ),
              ),
          ],
        );
      },
    );

    final extraTop = verticalBar == null
        ? 0.0
        : math.max(0.0, verticalBar.rowTop - metrics.safeTop);
    final extraSide = verticalBar == null
        ? 0.0
        : math.max(
            0.0,
            verticalBar.width -
                (verticalBar.edge == liquid.GlassVerticalBarEdge.leading
                    ? metrics.safeLeft
                    : metrics.safeRight) +
                DesignTokens.spacingSm,
          );
    final top = workspaceToolbar
        ? 0.0
        : metrics.safeTop + toolbarHeight + extraTop;
    final sideInsets = EdgeInsets.only(
      left: verticalBar?.edge == liquid.GlassVerticalBarEdge.leading
          ? metrics.safeLeft + extraSide
          : 0,
      right: verticalBar?.edge == liquid.GlassVerticalBarEdge.trailing
          ? metrics.safeRight + extraSide
          : 0,
    );
    final backLabel = MaterialLocalizations.of(context).backButtonTooltip;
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
    final horizontalActions = actionGroups.isEmpty && !inlineToolbar
        ? null
        : Row(
            mainAxisSize: MainAxisSize.min,
            spacing: DesignTokens.componentPageBarGap,
            children: [
              if (inlineToolbar) InlineActionBar(child: toolbar),
              ...actionGroups,
            ],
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
      extendBody: widget.extendBody,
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
                onVerticalDragUpdate: (details) => _headerDrag?.update(details),
                onVerticalDragEnd: (details) => _headerDrag?.end(details),
                onVerticalDragCancel: () => _headerDrag?.cancel(),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: _maxWidth),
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
                      child: withSearch(appBar, inset: metrics.safeTop),
                    ),
                  ),
                ),
              ),
            ),
      body: _BodyChromePadding(
        top: top,
        hasBottom: bottom != null,
        child: SafeArea(
          top: false,
          bottom: false,
          minimum: sideInsets,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (workspaceToolbar)
                Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: _maxWidth),
                    child: withSearch(
                      WorkspaceToolbar(
                        title: widget.title,
                        titleContent: titleContent,
                        titleStyle: titleStyle,
                        leading: searching ? null : widget.leading,
                        actions: horizontalActions,
                        height: toolbarHeight,
                        trailingAction: trailingAction,
                        onBack: onBack,
                        hasBack: hasBack && !searching,
                        draggableTitle: !searching,
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: _maxWidth),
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
                              _rememberPosition(notification.context);
                              _followScroll(notification);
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
      bottomNavigationBar: bottom == null
          ? null
          : _KeyboardPadding(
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
                        // 选择中的操作栏一直留着；读屏时也不收起。
                        child:
                            widget.bottom != null ||
                                widget.leading != null ||
                                MediaQuery.accessibleNavigationOf(context)
                            ? bottom
                            : _ScrollAwayBar(away: _toolbarAway, child: bottom),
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
    if (widget.searchOnEntry) {
      return CallbackShortcuts(
        bindings: {const SingleActivator(LogicalKeyboardKey.escape): onBack},
        child: page,
      );
    }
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
  }
}

/// 页面正文的顶部留给页头，底部留出安全区；有底部固定动作时键盘高度由动作栏让出。
/// 键盘开合时逐帧只重建这一层。
class _BodyChromePadding extends StatelessWidget {
  const _BodyChromePadding({
    required this.top,
    required this.hasBottom,
    required this.child,
  });

  final double top;
  final bool hasBottom;
  final Widget child;

  @override
  Widget build(BuildContext context) => PageChromePadding(
    padding: EdgeInsets.only(
      top: top,
      bottom:
          (MediaQuery.paddingOf(context).bottom -
                  (hasBottom ? MediaQuery.viewInsetsOf(context).bottom : 0))
              .clamp(0, double.infinity),
    ),
    child: child,
  );
}

/// 往下看内容时滑出屏幕的操作栏。位置一直留着，正文长度不变。
class _ScrollAwayBar extends StatelessWidget {
  const _ScrollAwayBar({required this.away, required this.child});

  final ValueListenable<bool> away;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: away,
    child: child,
    builder: (context, away, child) => IgnorePointer(
      ignoring: away,
      child: AnimatedSlide(
        duration: reduceMotionOf(context) ? Duration.zero : panelOpenDuration,
        curve: panelCurve,
        // 自身高度之外再让出底部安全区。
        offset: away ? const Offset(0, 2) : Offset.zero,
        child: child,
      ),
    ),
  );
}

/// 底部固定动作随键盘上移；键盘开合时逐帧只重建这一层。
class _KeyboardPadding extends StatelessWidget {
  const _KeyboardPadding({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
    child: child,
  );
}

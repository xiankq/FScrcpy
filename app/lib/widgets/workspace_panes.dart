import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:foldable/foldable.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/tab_transition.dart';
import 'package:fscrcpy/styles/motion.dart';
import 'package:fscrcpy/widgets/adaptive_window.dart';
import 'package:fscrcpy/widgets/desktop_window_frame.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';

/// Lists and details share the same mounted panes across window changes.
final class WorkspacePanes extends StatelessWidget {
  const WorkspacePanes({
    super.key,
    required this.builder,
    this.onCloseDetail,
    this.hasContent = true,
  });

  final ({Widget list, Widget detail, List<Widget> sideActions}) Function(
    BuildContext,
    bool split,
    bool useSideToolbar,
  )
  builder;
  final VoidCallback? onCloseDetail;
  final bool hasContent;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final window = windowEnvironmentOf(context);
      final fold = DuoMediaQuery.maybeOf(context);
      final verticalBar = liquid.GlassVerticalBar.maybeOf(context);
      final width = constraints.maxWidth;
      final left = verticalBar?.edge == liquid.GlassVerticalBarEdge.leading
          ? verticalBar!.width + DesignTokens.spacingSm
          : window.insets.left;
      final right = verticalBar?.edge == liquid.GlassVerticalBarEdge.trailing
          ? verticalBar!.width + DesignTokens.spacingSm
          : window.insets.right;
      final divider = window.verticalPaneDivider;
      final available = (width - left - right).clamp(0.0, width);
      final duo =
          fold?.isFoldable == true &&
          fold?.horizontalSizeClass == SizeClass.regular &&
          (constraints.maxWidth > constraints.maxHeight || divider != null);
      final minimum = duo
          ? AdaptiveWindowMetrics.duoPaneWidth
          : AdaptiveWindowMetrics.paneWidth;
      final gap = DesignTokens.spacingSm;
      final hasDivider = divider != null && (width - window.width).abs() < 1;
      final dividerOffset = hasDivider ? divider.left - left : null;
      final dividerWidth = hasDivider ? divider.width : gap;
      final split =
          hasContent &&
          (duo ||
              window.width - window.insets.left - window.insets.right >=
                  AdaptiveWindowMetrics.splitWidth) &&
          available >= minimum * 2 + dividerWidth &&
          (dividerOffset == null ||
              dividerOffset >= minimum &&
                  available - dividerOffset - dividerWidth >= minimum);
      final singleWidth = hasDivider
          ? width - divider.left - divider.width
          : width;
      final listWidth = split
          ? dividerOffset ?? (duo ? (available - gap) / 2 : minimum)
          : singleWidth;
      final detailWidth = split
          ? available - listWidth - dividerWidth
          : singleWidth;
      final sideToolbar = split ? verticalBar : null;
      final panes = builder(context, split, sideToolbar != null);

      // MediaQuery still describes the host view. The lateral bar/padding is
      // already reserved by this split, so each PageFrame receives pane insets.
      final media = MediaQuery.of(context);
      final paneMedia = split
          ? media.removePadding(removeLeft: true, removeRight: true)
          : media;
      final desktop = DesktopWindowInsets.of(context);
      Widget inPane(Widget child, {required bool detail}) => MediaQuery(
        data: paneMedia,
        child: split && desktop != null
            ? DesktopWindowInsets(
                left: detail ? 0 : desktop.left,
                right: detail ? desktop.right : 0,
                top: desktop.top,
                child: child,
              )
            : child,
      );

      final closeDetail = split ? null : onCloseDetail;
      final showDetail = closeDetail != null;
      // 详情进出共用同一过渡。列表在详情完全盖住后才隐藏，返回时先恢复为底层。
      final layout = AnimatedSwitcher(
        duration: reduceMotionOf(context)
            ? Duration.zero
            : contentArrivalDuration,
        layoutBuilder: (current, previous) => Stack(
          fit: StackFit.expand,
          children: [
            Positioned(
              top: 0,
              bottom: 0,
              left: split ? left : width - singleWidth,
              width: listWidth,
              child: Offstage(
                offstage: showDetail && previous.isEmpty,
                child: PaneActivity(
                  active: !showDetail,
                  child: inPane(panes.list, detail: false),
                ),
              ),
            ),
            if (split && !hasDivider)
              Positioned(
                top: 0,
                bottom: 0,
                left: left + listWidth + gap / 2,
                child: ColoredBox(
                  color: AppColors.of(context).separator,
                  child: const SizedBox(width: DesignTokens.spacingHairline),
                ),
              ),
            Positioned(
              // 分隔线消失时，淡出的右栏仍由原来的路由所有者持有。
              key: const ValueKey('workspace-detail'),
              top: 0,
              bottom: 0,
              right: split ? right : 0,
              width: detailWidth,
              child: crossFadeLayout(current, previous, fill: true),
            ),
            if (sideToolbar != null && panes.sideActions.isNotEmpty)
              GlassSideToolbar(
                bar: sideToolbar,
                children: [
                  for (final action in panes.sideActions)
                    GlassToolbarGroup(children: [action]),
                ],
              ),
          ],
        ),
        child: split || showDetail
            ? KeyedSubtree(
                key: ValueKey(panes.detail.key ?? panes.detail.runtimeType),
                child: inPane(panes.detail, detail: true),
              )
            : const SizedBox.expand(),
      );
      return PopScope(
        canPop: !showDetail,
        onPopInvokedWithResult: (popped, _) {
          if (!popped) closeDetail?.call();
        },
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.escape): ?closeDetail,
          },
          child: layout,
        ),
      );
    },
  );
}

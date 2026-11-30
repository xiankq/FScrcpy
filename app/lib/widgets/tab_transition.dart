import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/motion.dart';

/// 根页在原位交叉淡化 220 毫秒（designs/interaction-motion.md「导航与覆盖层」）。
const _tabPaneFadeDuration = Duration(milliseconds: 220);

/// Crossfades full-size tab panes while retaining their scroll and route state.
///
/// 标签页都是不透明的整页：两页中在上面的那一页做淡入或淡出，下面那页保持不透明，
/// 画面与两页同时交叉淡化一致（新页 t + 旧页 1 - t），但只有一页进离屏图层，
/// 页内玻璃的背景采样减半。静止时不保留任何淡化图层。
class TabPaneStack extends StatefulWidget {
  const TabPaneStack({super.key, required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<TabPaneStack> createState() => _TabPaneStackState();
}

class _TabPaneStackState extends State<TabPaneStack>
    with SingleTickerProviderStateMixin {
  late final _fade = AnimationController(
    vsync: this,
    duration: _tabPaneFadeDuration,
    value: 1,
  );
  late final _progress = CurvedAnimation(
    parent: _fade,
    curve: Curves.easeInOut,
  );

  /// 正在淡出的标签页；淡化结束后为 null。
  int? _previous;

  @override
  void didUpdateWidget(TabPaneStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    if (reduceMotionOf(context)) {
      _previous = null;
      _fade.value = 1;
      return;
    }
    // 淡化途中再切换：画面上占多数的那页作为离开的一页，避免跳变。
    final dominant = _fade.isAnimating && _fade.value < .5
        ? _previous ?? oldWidget.index
        : oldWidget.index;
    _previous = dominant == widget.index ? oldWidget.index : dominant;
    _fade.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted && !_fade.isAnimating) setState(() => _previous = null);
    });
  }

  @override
  void dispose() {
    _progress.dispose();
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final index = widget.index;
    final previous = _previous;
    final top = previous == null ? null : math.max(index, previous);
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          for (final (position, child) in widget.children.indexed)
            Offstage(
              key: ValueKey(position),
              offstage: position != index && position != previous,
              child: Opacity(
                opacity: position != top
                    ? 1
                    : position == index
                    ? _progress.value
                    : 1 - _progress.value,
                child: _ActiveTab(
                  active: position == index,
                  child: TickerMode(enabled: position == index, child: child),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Crossfades a variable-height tab body in a shared scroll view.
class TabContent extends StatelessWidget {
  const TabContent({super.key, required this.child});

  /// Give each tab body a distinct key.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final duration = reduceMotionOf(context)
        ? Duration.zero
        : shortTransitionDuration;
    return ClipRect(
      child: AnimatedSize(
        duration: duration,
        curve: shortTransitionCurve,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: shortTransitionCurve,
          switchOutCurve: shortTransitionCurve,
          layoutBuilder: (current, previous) => Stack(
            fit: StackFit.passthrough,
            clipBehavior: Clip.none,
            children: [
              for (final child in [
                if (duration != Duration.zero) ...previous,
                ?current,
              ])
                Positioned(
                  key: child.key,
                  top: child == current ? null : 0,
                  left: child == current ? null : 0,
                  right: child == current ? null : 0,
                  child: _ActiveTab(
                    active: child == current,
                    child: TickerMode(enabled: child == current, child: child),
                  ),
                ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _ActiveTab extends StatelessWidget {
  const _ActiveTab({required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    excluding: !active,
    child: ExcludeSemantics(
      excluding: !active,
      child: IgnorePointer(ignoring: !active, child: child),
    ),
  );
}

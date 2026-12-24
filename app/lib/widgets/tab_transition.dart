import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/motion.dart';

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

  // 切换被打断时保留当帧各层的透明度，包括连续切到第三页的情况。
  Map<int, double> _start = const {};

  double _opacity(int position, int target) {
    if (_start.isEmpty) return position == target ? 1 : 0;
    final from = _start[position] ?? 0;
    if (position < target) return from;
    if (position > target) return from * (1 - _progress.value);
    return from + (1 - from) * _progress.value;
  }

  @override
  void didUpdateWidget(TabPaneStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index == widget.index) return;
    if (reduceMotionOf(context)) {
      _start = const {};
      _fade.value = 1;
      return;
    }
    final visible = <int, double>{};
    for (var i = 0; i < widget.children.length; i++) {
      final opacity = _opacity(i, oldWidget.index);
      if (opacity > 0) visible[i] = opacity;
    }
    // 新页位于所有可见页下方时直接铺满底层，只淡出上方的旧页。
    if (visible.isEmpty || visible.keys.first > widget.index) {
      visible[widget.index] = 1;
    }
    _start = visible;
    _fade.forward(from: 0).whenCompleteOrCancel(() {
      if (mounted && !_fade.isAnimating) setState(() => _start = const {});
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
    return AnimatedBuilder(
      animation: _progress,
      builder: (context, _) => Stack(
        fit: StackFit.expand,
        children: [
          for (final (position, child) in widget.children.indexed)
            Offstage(
              key: ValueKey(position),
              offstage: position != index && !_start.containsKey(position),
              child: Opacity(
                opacity: _opacity(position, index),
                child: PaneActivity(active: position == index, child: child),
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
    // 减少动态时直接换内容：零时长的 AnimatedSize 会在自己的排版中再次标脏。
    if (reduceMotionOf(context)) return child;
    const duration = shortTransitionDuration;
    return ClipRect(
      child: AnimatedSize(
        duration: duration,
        curve: shortTransitionCurve,
        alignment: Alignment.topCenter,
        child: AnimatedSwitcher(
          duration: duration,
          switchInCurve: shortTransitionCurve,
          switchOutCurve: Curves.easeInOut,
          layoutBuilder: crossFadeLayout,
          child: child,
        ),
      ),
    );
  }
}

/// 新内容决定布局，退出中的旧内容保留原来的元素，停止输入和内部动画。
Widget crossFadeLayout(
  Widget? current,
  List<Widget> previous, {
  bool fill = false,
}) => Stack(
  fit: StackFit.passthrough,
  clipBehavior: Clip.none,
  children: [
    for (final child in [...previous, ?current])
      Positioned(
        key: child.key,
        top: child == current ? null : 0,
        bottom: child == current || !fill ? null : 0,
        left: child == current ? null : 0,
        right: child == current ? null : 0,
        child: PaneActivity(active: child == current, child: child),
      ),
  ],
);

class PaneActivity extends StatelessWidget {
  const PaneActivity({super.key, required this.active, required this.child});

  final bool active;
  final Widget child;

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    excluding: !active,
    child: ExcludeSemantics(
      excluding: !active,
      child: IgnorePointer(
        ignoring: !active,
        child: TickerMode(enabled: active, child: child),
      ),
    ),
  );
}

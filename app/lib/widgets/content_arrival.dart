import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/motion.dart';
import 'package:fscrcpy/widgets/tab_transition.dart';

/// Fades a newly arrived state in place, preserving the viewport and its input.
class ContentArrival extends HookWidget {
  const ContentArrival({
    super.key,
    required this.state,
    required this.child,
    this.waiting,
    this.sliver = false,
  });

  final Object state;
  final Widget child;

  /// 指定加载状态时保留同一棵内容树；独立的详情和状态标签可以交叉淡化。
  final bool? waiting;
  final bool sliver;

  @override
  Widget build(BuildContext context) {
    final reduced = reduceMotionOf(context);
    final previous = usePrevious(state);

    final animation = useAnimationController(
      initialValue: 1,
      duration: contentArrivalDuration,
    );
    useEffect(() {
      if (reduced || waiting != false) {
        animation.value = 1;
      } else if (previous != null && previous != state) {
        animation.forward(from: 0);
      }
      return null;
    }, [state, waiting, reduced]);
    if (waiting == null && !sliver) {
      return AnimatedSwitcher(
        duration: reduced ? Duration.zero : contentArrivalDuration,
        layoutBuilder: (current, previous) =>
            crossFadeLayout(current, previous, fill: true),
        child: KeyedSubtree(key: ValueKey(state), child: child),
      );
    }
    return sliver
        ? SliverFadeTransition(opacity: animation, sliver: child)
        : FadeTransition(opacity: animation, child: child);
  }
}

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/motion.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';

/// 刷新期间保留按钮的位置和图标，让完成与失败状态决定何时停止转动。
class AppRefreshIcon extends StatelessWidget {
  const AppRefreshIcon({super.key, required this.refreshing});

  final bool refreshing;

  @override
  Widget build(BuildContext context) {
    const icon = Icon(AppIcons.refresh);
    if (!refreshing || reduceMotionOf(context)) return icon;
    return HookBuilder(
      builder: (context) {
        final animation = useAnimationController(duration: skeletonCycle);
        useEffect(() {
          animation.repeat();
          return null;
        }, [animation]);
        return RotationTransition(turns: animation, child: icon);
      },
    );
  }
}

/// 玻璃操作组中的图标动作；表面、命中几何、焦点和手势识别器仍由 Material 图标按钮负责。
class GlassActionIcon extends StatelessWidget {
  const GlassActionIcon({
    super.key,
    required this.icon,
    required this.onPressed,
    this.tooltip,
    this.iconSize,
    this.color,
    this.padding,
    this.constraints,
    this.style,
    this.focusNode,
  });
  final Widget icon;
  final VoidCallback? onPressed;
  final String? tooltip;
  final double? iconSize;
  final Color? color;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;
  final ButtonStyle? style;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final button = IconButton(
      icon: icon,
      onPressed: onPressed,
      iconSize: iconSize,
      color: color ?? AppColors.of(context).text,
      padding: padding,
      constraints: constraints,
      style: style,
      focusNode: focusNode,
    );
    final label = tooltip;
    return label == null
        ? button
        : AppTooltip(
            message: label,
            excludeFromSemantics: true,
            child: MergeSemantics(
              child: Semantics(label: label, child: button),
            ),
          );
  }
}

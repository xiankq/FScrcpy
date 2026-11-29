import 'package:material_ui/material_ui.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/glass/glass_material.dart';
import 'package:scrcpy_connect/widgets/glass/glass_preferences.dart';

/// 提示气泡：库的玻璃胶囊（降低透明度时为实体浮层面），以库的「去雾」过渡出现。
/// 触发方式与 Material [Tooltip] 相同：悬停或长按。
class AppTooltip extends StatelessWidget {
  const AppTooltip({
    super.key,
    required this.message,
    required this.child,
    this.excludeFromSemantics = false,
    this.preferBelow = true,
  });

  final String message;
  final Widget child;

  /// 子控件已经提供同名读屏标签时为真，避免读两遍。
  final bool excludeFromSemantics;
  final bool preferBelow;

  @override
  Widget build(BuildContext context) {
    if (!TooltipVisibility.of(context)) return child;
    return RawTooltip(
      semanticsTooltip: excludeFromSemantics ? null : message,
      hoverDelay: _hoverDelay,
      ignorePointer: true,
      positionDelegate: (position) => positionDependentBox(
        size: position.overlaySize,
        childSize: position.tooltipSize,
        target: position.target,
        verticalOffset: position.targetSize.height / 2 + DesignTokens.spacingXs,
        preferBelow: preferBelow,
      ),
      tooltipBuilder: (context, animation) =>
          _GlassTooltipBubble(message: message, animation: animation),
      child: child,
    );
  }
}

const _hoverDelay = Duration(milliseconds: 500);

class _GlassTooltipBubble extends StatelessWidget {
  const _GlassTooltipBubble({required this.message, required this.animation});

  final String message;
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final type = AppTypography.of(context);
    final colors = AppColors.of(context);
    final label = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: DesignTokens.spacingMd,
        vertical: DesignTokens.spacingSm,
      ),
      child: Text(
        message,
        style: type.footnote.copyWith(color: colors.text),
        textAlign: TextAlign.center,
      ),
    );
    final opaque = opaqueGlass(context);
    final bubble = ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: _maxWidth),
      child: opaque
          ? DecoratedBox(
              decoration: ShapeDecoration(
                color: glassSolidColor(context),
                shape: const StadiumBorder(),
                shadows: glassShadows(context),
              ),
              child: label,
            )
          : liquid.GlassContainer(
              useOwnLayer: true,
              shape: const liquid.LiquidRoundedSuperellipse(
                borderRadius: DesignTokens.roundedLg,
              ),
              settings: Glass.optics(brightness: Theme.of(context).brightness),
              quality: GlassMaterial.quality(context),
              child: label,
            ),
    );
    return Padding(
      padding: const EdgeInsets.all(DesignTokens.spacingSm),
      child: liquid.GlassMaterializeTransition(
        animation: animation,
        child: bubble,
      ),
    );
  }
}

const _maxWidth = 280.0;

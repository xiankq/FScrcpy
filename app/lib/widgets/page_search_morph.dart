import 'dart:math' as math;

import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';
import 'package:fscrcpy/styles/locale.dart';

typedef PageSearch = ({TextEditingController controller, String hint});

/// 搜索胶囊高 44；大字号时随正文行高增高。
double pageSearchFieldHeight(BuildContext context) {
  final body = AppTypography.of(context).body;
  return math.max(
    DesignTokens.componentSearchFieldHeight,
    MediaQuery.textScalerOf(context).scale(body.fontSize!) *
            (body.height ?? 1) +
        2 * DesignTokens.spacingSm,
  );
}

/// 页头搜索的液态展开（库的搜索型标签栏同款弹簧）：搜索按钮的玻璃圆变成搜索胶囊，
/// 关闭键从胶囊尾端分离成独立玻璃圆；两者在同一玻璃层里融合，静止时各自独立。
class PageSearchMorph extends StatelessWidget {
  const PageSearchMorph({
    super.key,
    required this.progress,
    required this.origin,
    required this.search,
    required this.focus,
    required this.onClose,
    this.onSubmitted,
    required this.height,
    required this.inset,
    required this.interactive,
  });

  final double progress;
  final Rect? origin;
  final PageSearch search;
  final FocusNode focus;
  final VoidCallback onClose;
  final ValueChanged<String>? onSubmitted;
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
                        onSubmitted: onSubmitted,
                        textAlignVertical: TextAlignVertical.center,
                        cursorColor: colors.primary,
                        decoration: InputDecoration(
                          hint: SingleLineText(search.hint),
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
                              tooltip: context.l10n.commonClearSearch,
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
                  label: context.l10n.commonCloseSearch,
                  onTap: interactive ? onClose : null,
                  excludeSemantics: true,
                  child: IconButton(
                    tooltip: context.l10n.commonCloseSearch,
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
const pageSearchSpring = SpringDescription(
  mass: 1,
  stiffness: 350,
  damping: 30,
);

/// 展开途中胶囊与关闭键的融合半径；静止时保留少量融合，两形状相邻处仍有液态衔接。
const _searchBlend = 18.0;
const _searchRestBlend = 4.0;

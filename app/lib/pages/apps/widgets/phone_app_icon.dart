import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';

/// 应用原图标默认边长：沿用既有调用方（远控窗口占位）的 52；页面内宫格与行按设计稿传入 48 或 36。
const _defaultSize = 52.0;

/// 小于此边长时占位图形用区块档（20），否则用页头档（24）。
const _largeIconSize = 48.0;

/// 圆角档位，取不超过短边三分之一的最大档（design.md「形状与间距」：36 → 8，48/52 → 16；
/// Ardot 应用行 37:915、通知卡 37:1111 的 36 点图标圆角 8）。
const _radii = [
  DesignTokens.roundedXxl,
  DesignTokens.roundedXl,
  DesignTokens.roundedLg,
  DesignTokens.roundedMd,
  DesignTokens.roundedSm,
  DesignTokens.roundedXs,
];

/// 图标属于目标设备与包名，不使用主控设备的图标集合。原图按尺寸档位裁成连续圆角。
class PhoneAppIcon extends ConsumerWidget {
  const PhoneAppIcon({
    super.key,
    required this.deviceId,
    required this.packageName,
    this.refreshKey,
    this.appName,
    this.userId,
    this.size = _defaultSize,
  });
  final String deviceId;
  final String packageName;
  final Object? refreshKey;
  final String? appName;
  final int? userId;
  final double size;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final result = ref.watch(
      deviceAppIconProvider((
        deviceId: deviceId,
        packageName: packageName,
        userId: userId,
      ), revision: refreshKey),
    );
    final icon = result.value;
    Widget placeholder() {
      final name = appName?.trim();
      if (name != null && name.isNotEmpty) {
        final colors = AppColors.of(context);
        return Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: ShapeDecoration(
            color: colors.primaryContainer,
            shape: RoundedSuperellipseBorder(
              borderRadius: BorderRadius.circular(DesignTokens.roundedMd),
            ),
          ),
          child: ExcludeSemantics(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name.characters.first.toUpperCase(),
                style: AppTypography.of(context).title3
                    .copyWith(color: colors.onPrimaryContainer),
              ),
            ),
          ),
        );
      }
      return Icon(
        !result.isLoading ? LucideIcons.imageOff : LucideIcons.image,
        color: AppColors.of(context).textSecondary,
        size: size < _largeIconSize
            ? DesignTokens.componentSectionGlyphSize
            : DesignTokens.componentBarGlyphSize,
        semanticLabel: !result.isLoading
            ? context.l10n.pagesAppIconUnavailable
            : context.l10n.pagesAppIconLoading,
      );
    }

    return SizedBox.square(
      dimension: size,
      child: icon == null
          ? Center(child: placeholder())
          : ClipRSuperellipse(
              borderRadius: BorderRadius.all(
                Radius.circular(
                  _radii.firstWhere(
                    (radius) => radius <= size / 3,
                    orElse: () => DesignTokens.roundedXs,
                  ),
                ),
              ),
              // 原图最大 512 点；按显示边长解码，宫格里几十个图标不各占一张原尺寸位图。
              child: Image.memory(
                icon.bytes,
                cacheWidth: math.min(
                  icon.width,
                  (size * MediaQuery.devicePixelRatioOf(context)).ceil(),
                ),
                fit: BoxFit.contain,
                gaplessPlayback: false,
                errorBuilder: (_, _, _) => Center(child: placeholder()),
              ),
            ),
    );
  }
}

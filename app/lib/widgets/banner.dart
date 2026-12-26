import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';

/// 横幅语气：信息用浮层面，成功、警告、错误用对应容器色（design.md「菜单、确认框与抽屉」）。
enum BannerTone {
  info,
  success,
  warning,
  error;

  /// 停留时长，见 interaction-motion「导航与覆盖层」。
  Duration get duration => switch (this) {
    info || success => const Duration(seconds: 3),
    warning => const Duration(seconds: 5),
    error => const Duration(seconds: 6),
  };
}

/// 横幅退出淡出时长（interaction-motion「导航与覆盖层」）。
const bannerAnimationStyle = AnimationStyle(
  duration: Duration(milliseconds: 250),
  reverseDuration: Duration(milliseconds: 170),
);

/// Ardot 横幅 37:796 上下内距与图形尺寸。
const _bannerVerticalPadding = 14.0;
const _bannerGlyphSize = DesignTokens.componentSectionGlyphSize;
const _bannerMaxLines = 3;

/// 横幅：最小高 52、圆角 24 的卡片，起始图形 + `label` 文字，最多 3 行。
class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.message,
    this.tone = BannerTone.info,
    this.icon,
    this.leading,
    this.action,
    this.maxLines = _bannerMaxLines,
  });

  final String message;
  final int? maxLines;
  final BannerTone tone;
  final IconData? icon;

  /// 代替图形的内容，例如截图的缩略图。
  final Widget? leading;

  /// 行尾文字按钮（例如「查看电话」）。
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final (background, foreground, glyphColor, glyph) = switch (tone) {
      BannerTone.info => (
        colors.card,
        colors.text,
        colors.primary,
        LucideIcons.info,
      ),
      BannerTone.success => (
        colors.successContainer,
        colors.onSuccessContainer,
        colors.success,
        LucideIcons.circleCheck,
      ),
      BannerTone.warning => (
        colors.warningContainer,
        colors.onWarningContainer,
        colors.warning,
        LucideIcons.triangleAlert,
      ),
      BannerTone.error => (
        colors.errorContainer,
        colors.onErrorContainer,
        colors.error,
        LucideIcons.circleAlert,
      ),
    };
    return Container(
      constraints: const BoxConstraints(
        minHeight: DesignTokens.componentBannerHeight,
      ),
      padding: EdgeInsetsDirectional.fromSTEB(
        DesignTokens.componentBannerPadding,
        _bannerVerticalPadding,
        action == null
            ? DesignTokens.componentBannerPadding
            : DesignTokens.spacingSm,
        _bannerVerticalPadding,
      ),
      decoration: ShapeDecoration(
        color: background,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(DesignTokens.componentBannerRounded),
          ),
        ),
        // 容器色横幅在 Ardot 中不带阴影；信息横幅使用 floating-shadow。
        shadows: tone == BannerTone.info
            ? [
                BoxShadow(
                  color: colors.shadow,
                  blurRadius: DesignTokens.componentFloatingShadowShadowBlur,
                  offset: const Offset(
                    0,
                    DesignTokens.componentFloatingShadowShadowOffset,
                  ),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          ExcludeSemantics(
            child:
                leading ??
                Icon(icon ?? glyph, size: _bannerGlyphSize, color: glyphColor),
          ),
          const SizedBox(width: DesignTokens.spacingMd),
          Expanded(
            child: Text(
              message,
              maxLines: maxLines,
              overflow: maxLines == null
                  ? TextOverflow.clip
                  : TextOverflow.ellipsis,
              style: AppTypography.of(context).label
                  .copyWith(color: foreground),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: DesignTokens.spacingSm),
            action!,
          ],
        ],
      ),
    );
  }
}

/// ScaffoldMessenger 负责排队和手势，横幅直接使用完整的动画进度。
/// Material 3 浮动 SnackBar 默认只在进度 0.4 到 0.6 之间改变透明度。
class BannerSnackBar extends SnackBar {
  const BannerSnackBar({
    required super.content,
    required super.duration,
    super.key,
  });

  @override
  SnackBar withAnimation(Animation<double> newAnimation, {Key? fallbackKey}) {
    return SnackBar(
      key: key ?? fallbackKey,
      duration: duration,
      behavior: SnackBarBehavior.floating,
      elevation: 0,
      backgroundColor: DesignTokens.colorOnMedia.withAlpha(0),
      padding: EdgeInsets.zero,
      // 裁剪会把横幅的阴影切成矩形，四角露出一层灰底。
      clipBehavior: Clip.none,
      animation: kAlwaysCompleteAnimation,
      content: FadeTransition(
        opacity: newAnimation,
        child: SlideTransition(
          position: newAnimation
              .drive(CurveTween(curve: Curves.easeOutBack))
              .drive(Tween(begin: const Offset(0, -.2), end: Offset.zero)),
          child: content,
        ),
      ),
    );
  }
}

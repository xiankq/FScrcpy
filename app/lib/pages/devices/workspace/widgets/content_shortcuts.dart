import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';

/// 快捷入口色块边长（Ardot 快捷入口 37:1761「色块」52，圆角 16）。
const _tileSize = DesignTokens.componentDeviceTileSize;

/// 每列至少保留的宽度：色块加两侧各 12 点标签余量，按文字缩放放大。
const _minColumnWidth = _tileSize + 2 * DesignTokens.spacingMd;

/// 未连接时整项降到 38%（design.md「快捷入口」）。
const _unavailableOpacity = .38;

/// 工作台快捷入口（Ardot 37:1761）：一张 `card`，圆角 24、内距 16，三个 52 点功能色块
/// 加下方 `footnote` 标签等宽排列。未连接时降到 38%，点按给出无法打开的原因。
class ContentShortcuts extends ConsumerWidget {
  const ContentShortcuts({
    super.key,
    required this.deviceId,
    required this.enabled,
    required this.onUnavailable,
  });
  final String deviceId;
  final bool enabled;
  final VoidCallback onUnavailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = enabled
        ? ref.watch(
            deviceNotificationsSnapshotProvider(deviceId).select(
              (result) => switch (result.value) {
                final snapshot? when snapshot.live =>
                  snapshot.notifications
                      .where((item) => !item.groupSummary)
                      .length,
                _ => 0,
              },
            ),
          )
        : 0;
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final items = [
      (
        context.l10n.devicesFeatureFiles,
        AppIcons.files,
        FunctionTone.file,
        () =>
            FilesRoute(deviceId: deviceId, path: '/sdcard').push<void>(context),
      ),
      (
        context.l10n.devicesShortcutGallery,
        AppIcons.gallery,
        FunctionTone.media,
        () => GalleryRoute(deviceId: deviceId).push<void>(context),
      ),
      (
        context.l10n.devicesShortcutNotifications,
        AppIcons.notifications,
        FunctionTone.notification,
        () => NotificationsRoute(deviceId: deviceId).push<void>(context),
      ),
    ];
    return Material(
      color: colors.card,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(DesignTokens.componentListGroupRounded),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(DesignTokens.spacingLg),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context).scale(1);
            final columns =
                (constraints.maxWidth / (_minColumnWidth * scale.clamp(1, 2)))
                    .floor()
                    .clamp(1, items.length);
            // 三项排不下一行时改成每行一项，不留一个落单。
            final balancedColumns = columns == 2 ? 1 : columns;
            return Wrap(
              runSpacing: DesignTokens.spacingMd,
              children: [
                for (final (label, icon, tone, open) in items)
                  SizedBox(
                    width: constraints.maxWidth / balancedColumns,
                    child: Semantics(
                      button: true,
                      label: label,
                      value: notices > 0 && icon == AppIcons.notifications
                          ? '$notices'
                          : null,
                      child: AppTooltip(
                        excludeFromSemantics: true,
                        message: label,
                        child: InkWell(
                          onTap: enabled ? open : onUnavailable,
                          customBorder: const RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.all(
                              Radius.circular(DesignTokens.roundedMd),
                            ),
                          ),
                          splashFactory: NoSplash.splashFactory,
                          highlightColor: colors.pressed,
                          child: Opacity(
                            opacity: enabled ? 1 : _unavailableOpacity,
                            child: ExcludeSemantics(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Badge.count(
                                    count: notices,
                                    isLabelVisible:
                                        notices > 0 &&
                                        icon == AppIcons.notifications,
                                    child: FeatureIcon(
                                      icon,
                                      color: tone,
                                      size: _tileSize,
                                    ),
                                  ),
                                  const SizedBox(
                                    height: DesignTokens.spacingSm,
                                  ),
                                  WordFitText(
                                    Text(
                                      label,
                                      style: type.footnote,
                                      textAlign: TextAlign.center,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

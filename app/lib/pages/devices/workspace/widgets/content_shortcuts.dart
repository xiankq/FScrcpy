import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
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

/// 四个入口按实际标签宽度排列，放不下时用紧凑图文行。
class ContentShortcuts extends ConsumerWidget {
  const ContentShortcuts({
    super.key,
    required this.device,
    required this.enabled,
  });
  final DeviceSnapshot device;
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deviceId = device.id;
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
      (
        context.l10n.devicesFeatureCalls,
        AppIcons.calls,
        FunctionTone.connection,
        () => CallsRoute(deviceId: deviceId).push<void>(context),
      ),
    ];
    String description(IconData icon, String label) => icon == AppIcons.gallery
        ? context.l10n.devicesBrowsePhotos(deviceName(device))
        : label;
    return Material(
      color: colors.card,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(DesignTokens.componentListGroupRounded),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DesignTokens.spacingLg),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final columns =
                items.every((item) {
                  final painter = TextPainter(
                    text: TextSpan(text: item.$1, style: type.footnote),
                    maxLines: 1,
                    textDirection: Directionality.of(context),
                    textScaler: MediaQuery.textScalerOf(context),
                  );
                  try {
                    painter.layout();
                    final slot = constraints.maxWidth / items.length;
                    return slot >= _tileSize &&
                        painter.width + DesignTokens.spacingSm <= slot;
                  } finally {
                    painter.dispose();
                  }
                })
                ? items.length
                : 1;
            return Wrap(
              runSpacing: DesignTokens.spacingMd,
              children: [
                for (final (label, icon, tone, open) in items)
                  SizedBox(
                    width: constraints.maxWidth / columns,
                    child: Semantics(
                      button: true,
                      enabled: enabled,
                      label: description(icon, label),
                      value: notices > 0 && icon == AppIcons.notifications
                          ? '$notices'
                          : null,
                      child: AppTooltip(
                        excludeFromSemantics: true,
                        message: description(icon, label),
                        child: InkWell(
                          onTap: enabled ? open : null,
                          customBorder: const RoundedSuperellipseBorder(
                            borderRadius: BorderRadius.all(
                              Radius.circular(DesignTokens.roundedMd),
                            ),
                          ),
                          splashFactory: NoSplash.splashFactory,
                          highlightColor: colors.pressed,
                          child: Opacity(
                            opacity: enabled ? 1 : .38,
                            child: ExcludeSemantics(
                              child: Flex(
                                direction: columns == 1
                                    ? Axis.horizontal
                                    : Axis.vertical,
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
                                    width: DesignTokens.spacingSm,
                                  ),
                                  if (columns == 1)
                                    Expanded(
                                      child: Text(label, style: type.body),
                                    )
                                  else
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

import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/pages/apps/widgets/phone_app_icon.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';

/// 应用原图标边长与圆角（Ardot 应用卡 37:2963「应用图标」48，圆角 16）。
const appCardIconSize = 48.0;
const appCardIconRounded = DesignTokens.roundedMd;

/// 宫格每列至少保留的宽度（图标加两侧标签余量）；最多四列（Ardot 应用卡 37:1829）。
const _minColumnWidth = appCardIconSize + 2 * DesignTokens.spacingLg;
const _maxColumns = 4;

/// 工作台应用卡（Ardot 应用卡 37:2963）：`card` 圆角 24，上 12、下 16；标题行为 `headline`
/// 加尾部文字按钮（左 16、右 4），下方 12 为应用宫格或说明，左右 16。
class WorkspaceAppGrid extends StatelessWidget {
  const WorkspaceAppGrid({
    super.key,
    required this.title,
    required this.deviceId,
    required this.apps,
    required this.onOpen,
    required this.onMenu,
    required this.empty,
    this.actionLabel,
    this.onAction,
    this.loading = false,
  });

  final String title;
  final String deviceId;
  final List<DeviceApp> apps;
  final void Function(DeviceApp app) onOpen;

  /// 右键或长按：选打开方式、固定到常用。
  final void Function(BuildContext source, DeviceApp app) onMenu;
  final Widget empty;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    return Material(
      color: colors.card,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(DesignTokens.componentListGroupRounded),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.only(
          top: DesignTokens.spacingMd,
          bottom: DesignTokens.spacingLg,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(
                start: DesignTokens.spacingLg,
                end: DesignTokens.spacingXs,
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: DesignTokens.componentSectionButtonSize,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  heightFactor: 1,
                  child: SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(title, style: type.sectionTitle),
                        ),
                        if (actionLabel case final label?)
                          AppButton(
                            role: AppButtonRole.text,
                            size: AppButtonSize.section,
                            onPressed: onAction,
                            label: label,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: DesignTokens.spacingMd),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: DesignTokens.spacingLg,
              ),
              child: ContentArrival(
                state: loading,
                waiting: loading,
                child: apps.isEmpty && !loading
                    ? Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: empty,
                      )
                    : LayoutBuilder(
                        builder: (context, constraints) {
                          final scale = MediaQuery.textScalerOf(context)
                              .scale(1)
                              .clamp(1.0, 2.0);
                          final fit =
                              (constraints.maxWidth / (_minColumnWidth * scale))
                                  .floor()
                                  .clamp(1, _maxColumns);
                          if (loading) {
                            return LoadingSkeleton(
                              child: Row(
                                children: [
                                  for (var index = 0; index < fit; index++)
                                    Expanded(
                                      child: Column(
                                        children: [
                                          const SkeletonBlock(
                                            width: appCardIconSize,
                                            height: appCardIconSize,
                                            radius: appCardIconRounded,
                                          ),
                                          const SizedBox(
                                            height: DesignTokens.spacingSm,
                                          ),
                                          SkeletonBlock(
                                            width: appCardIconSize - 8,
                                            height: MediaQuery.textScalerOf(
                                              context,
                                            ).scale(type.caption.fontSize!),
                                          ),
                                        ],
                                      ),
                                    ),
                                ],
                              ),
                            );
                          }
                          // 列宽固定按可容纳列数算，应用少时从左排起，不拉开间距。
                          return Wrap(
                            runSpacing: DesignTokens.spacingMd,
                            children: [
                              for (final app in apps)
                                SizedBox(
                                  key: ValueKey((app.userId, app.packageName)),
                                  width: constraints.maxWidth / fit,
                                  child: Builder(
                                    builder: (source) => Tooltip(
                                      message: app.name,
                                      excludeFromSemantics: true,
                                      child: InkWell(
                                        customBorder:
                                            const RoundedSuperellipseBorder(
                                              borderRadius: BorderRadius.all(
                                                Radius.circular(
                                                  DesignTokens.roundedMd,
                                                ),
                                              ),
                                            ),
                                        splashFactory: NoSplash.splashFactory,
                                        highlightColor: colors.pressed,
                                        onTap: () => onOpen(app),
                                        onLongPress: () => onMenu(source, app),
                                        onSecondaryTap: () =>
                                            onMenu(source, app),
                                        child: Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Badge(
                                              isLabelVisible:
                                                  RemoteWindows.hasTarget(
                                                    context,
                                                    deviceId,
                                                    app.packageName,
                                                  ),
                                              label: Text(
                                                context.l10n.devicesSwitchBack,
                                              ),
                                              backgroundColor: AppColors.of(
                                                context,
                                              ).primary,
                                              textColor: AppColors.of(context)
                                                  .onPrimary,
                                              alignment: Alignment.topCenter,
                                              child: PhoneAppIcon(
                                                deviceId: deviceId,
                                                packageName: app.packageName,
                                                userId: app.userId,
                                                size: appCardIconSize,
                                              ),
                                            ),
                                            const SizedBox(
                                              height: DesignTokens.spacingSm,
                                            ),
                                            Text(
                                              app.name,
                                              style: type.caption,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              textAlign: TextAlign.center,
                                            ),
                                          ],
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
            ),
          ],
        ),
      ),
    );
  }
}

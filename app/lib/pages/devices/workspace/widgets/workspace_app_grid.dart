import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/pages/apps/widgets/phone_app_icon.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';

/// 应用原图标边长与圆角（Ardot 应用卡 37:2963「应用图标」48，圆角 16）。
const _appCardIconSize = 48.0;
const _appCardIconRounded = DesignTokens.roundedMd;

/// 宫格每列至少保留的宽度（图标加两侧标签余量）；最多四列（Ardot 应用卡 37:1829）。
const _minColumnWidth = _appCardIconSize + 2 * DesignTokens.spacingLg;
const _maxColumns = 4;

/// 常用应用按列排列。运行中的应用每行一个，留出窗口切换提示的位置。
class WorkspaceAppGrid extends StatelessWidget {
  const WorkspaceAppGrid({
    super.key,
    required this.title,
    required this.device,
    required this.apps,
    required this.onOpen,
    required this.onMenu,
    required this.empty,
    this.actionLabel,
    this.onAction,
    this.loading = false,
    this.running = false,
  });

  final String title;
  final DeviceSnapshot device;
  final List<DeviceApp> apps;
  final void Function(DeviceApp app) onOpen;

  /// 右键或长按：选打开方式、固定到常用。
  final Future<void> Function(BuildContext source, DeviceApp app) onMenu;
  final Widget empty;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool loading;
  final bool running;

  @override
  Widget build(BuildContext context) {
    final type = AppTypography.of(context);
    return Padding(
      padding: EdgeInsets.only(
        top: running ? DesignTokens.spacingXs : DesignTokens.spacingMd,
        bottom: running ? DesignTokens.spacingSm : DesignTokens.spacingLg,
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
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (running)
                            IconButton(
                              tooltip: context.l10n.pagesAppsSearchHint,
                              onPressed: () => AppsRoute(
                                deviceId: device.id,
                                search: true,
                              ).push<void>(context),
                              icon: const Icon(AppIcons.search),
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
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: running ? DesignTokens.spacingXs : DesignTokens.spacingMd,
          ),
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
                  : LayoutBuilder(builder: _items),
            ),
          ),
        ],
      ),
    );
  }

  Widget _items(BuildContext context, BoxConstraints constraints) {
    final type = AppTypography.of(context);
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final fit = running
        ? 1
        : (constraints.maxWidth / (_minColumnWidth * scale)).floor().clamp(
            1,
            _maxColumns,
          );
    if (loading && running) {
      return const LoadingSkeleton(
        child: SkeletonBlock(
          width: double.infinity,
          height: DesignTokens.componentListRowDesktopHeight,
        ),
      );
    }
    if (loading) {
      return LoadingSkeleton(
        child: Row(
          children: [
            for (var index = 0; index < fit; index++)
              Expanded(
                child: Column(
                  children: [
                    const SkeletonBlock(
                      width: _appCardIconSize,
                      height: _appCardIconSize,
                      radius: _appCardIconRounded,
                    ),
                    const SizedBox(height: DesignTokens.spacingSm),
                    SkeletonBlock(
                      width: _appCardIconSize - 8,
                      height: MediaQuery.textScalerOf(context)
                          .scale(type.caption.fontSize!),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
    }

    return Wrap(
      runSpacing: running ? 0 : DesignTokens.spacingMd,
      children: [
        for (final app in apps)
          SizedBox(
            key: ValueKey((device.id, app.userId, app.packageName)),
            width: constraints.maxWidth / fit,
            child: _WorkspaceApp(app: app, section: this),
          ),
      ],
    );
  }
}

class _WorkspaceApp extends HookWidget {
  const _WorkspaceApp({required this.app, required this.section});
  final DeviceApp app;
  final WorkspaceAppGrid section;

  @override
  Widget build(BuildContext context) {
    final menuOpen = useState(false);
    final device = section.device;
    final type = AppTypography.of(context);
    final colors = AppColors.of(context);
    final active = RemoteWindows.hasTarget(context, device.id, app.packageName);
    final label = context.l10n.devicesOpenNamedApp(
      deviceName(device),
      app.name,
    );
    final icon = PhoneAppIcon(
      appName: app.name,
      deviceId: device.id,
      packageName: app.packageName,
      userId: app.userId,
      size: section.running ? _runningIconSize : _appCardIconSize,
    );
    Future<void> choose() async {
      if (menuOpen.value) return;
      menuOpen.value = true;
      try {
        await section.onMenu(context, app);
      } finally {
        if (context.mounted) menuOpen.value = false;
      }
    }

    final content = section.running
        ? ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: DesignTokens.componentListRowDesktopHeight,
            ),
            child: Row(
              children: [
                icon,
                const SizedBox(width: DesignTokens.spacingMd),
                Expanded(child: WordSafeText(app.name, style: type.body)),
                if (active) ...[
                  const SizedBox(width: DesignTokens.spacingSm),
                  Flexible(
                    child: WordSafeText(
                      context.l10n.devicesSwitchBack,
                      style: type.subheadline.copyWith(color: colors.primary),
                    ),
                  ),
                ],
              ],
            ),
          )
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Badge(
                isLabelVisible: active,
                label: Text(context.l10n.devicesSwitchBack),
                backgroundColor: colors.primary,
                textColor: colors.onPrimary,
                alignment: Alignment.topCenter,
                child: icon,
              ),
              const SizedBox(height: DesignTokens.spacingSm),
              Text(
                app.name,
                style: type.caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          );
    const shape = RoundedSuperellipseBorder(
      borderRadius: BorderRadius.all(Radius.circular(DesignTokens.roundedMd)),
    );
    return Tooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: active ? '$label · ${context.l10n.devicesSwitchBack}' : label,
        child: Ink(
          decoration: ShapeDecoration(
            shape: shape,
            color: menuOpen.value ? colors.pressed : null,
          ),
          child: InkWell(
            customBorder: shape,
            splashFactory: NoSplash.splashFactory,
            highlightColor: colors.pressed,
            onTap: () => section.onOpen(app),
            onLongPress: choose,
            onSecondaryTap: choose,
            child: ExcludeSemantics(child: content),
          ),
        ),
      ),
    );
  }
}

// 与应用列表的图标尺寸一致。
const _runningIconSize = 36.0;

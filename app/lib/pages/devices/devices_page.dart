import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/content_arrival.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/pages/devices/widgets/device_card.dart';
import 'package:fscrcpy/pages/devices/widgets/first_device_illustration.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/device_pane.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/widgets/workspace_panes.dart';
import 'package:fscrcpy/pages/devices/workspace/device_workspace_page.dart';

class DevicesPage extends HookConsumerWidget {
  const DevicesPage({super.key, this.initialDevice});

  final DeviceSnapshot? initialDevice;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appDevices = ref.watch(
      deviceListProvider.select((state) => state.devices),
    );
    final appLoading = ref.watch(
      deviceListProvider.select((state) => state.loading),
    );
    final appDeviceError = ref.watch(
      deviceListProvider.select((state) => state.error),
    );
    final selection = useState(initialDevice?.id);
    final initialLoad = appDevices.isEmpty && appLoading;
    final showSearch = appDevices.isNotEmpty || initialLoad;
    final showWelcome =
        appDevices.isEmpty && !appLoading && appDeviceError == null;
    // 只有列表随输入重建；页头、工作区详情不监听搜索词。
    final query = useTextEditingController();
    final addButton = GlassActionIcon(
      onPressed: () => AddDeviceRoute().push<void>(context),
      tooltip: context.l10n.devicesAddDevice,
      icon: const Icon(AppIcons.add),
    );
    Widget buildList(
      BuildContext context,
      bool split,
      String? currentId,
      bool useSideToolbar,
    ) {
      const contentPadding = EdgeInsets.symmetric(
        horizontal: DesignTokens.componentPagePadding,
      );
      return PageFrame(
        root: initialDevice == null,
        pane: split,
        title: context.l10n.devicesTitle,
        search: showSearch
            ? (controller: query, hint: context.l10n.devicesSearchHint)
            : null,
        actions: useSideToolbar
            ? null
            : [
                if (RemoteWindows.hasWindows(context))
                  const RemoteWindowsButton(),
                if (!showWelcome) addButton,
              ],
        child: RefreshIndicator(
          onRefresh: ref.read(deviceListProvider.notifier).refresh,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              const PageChromeSliver(),
              ContentArrival(
                sliver: true,
                state: (initialLoad, showWelcome),
                waiting: initialLoad,
                child: ValueListenableBuilder(
                  valueListenable: query,
                  builder: (context, value, _) {
                    final needle = value.text.toLowerCase();
                    final devices = appDevices
                        .where(
                          (d) => '${deviceName(d)} ${(d.model ?? '')}'
                              .toLowerCase()
                              .contains(needle),
                        )
                        .toList();
                    // 正在用的各占一张卡片；没连接的合成一张，排在最后。
                    final groups = [
                      for (final device in devices)
                        if (!deviceAtRest(device)) [device],
                      if (devices.any(deviceAtRest))
                        devices.where(deviceAtRest).toList(),
                    ];
                    final positions = {
                      for (final (index, group) in groups.indexed)
                        group.first.id: index,
                    };
                    return SliverMainAxisGroup(
                      slivers: [
                        if (showWelcome)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: _FirstDevice(),
                          ),
                        if (!showWelcome) ...[
                          if (appDeviceError != null)
                            SliverPadding(
                              padding: contentPadding,
                              sliver: SliverToBoxAdapter(
                                child: StateNote(
                                  context.text(appDeviceError),
                                  icon: LucideIcons.circleAlert,
                                ),
                              ),
                            ),
                          if (devices.isEmpty &&
                              !initialLoad &&
                              appDeviceError == null)
                            SliverFillRemaining(
                              hasScrollBody: false,
                              child: EmptyContent(
                                icon: AppIcons.search,

                                scene: EmptyScene.pulse,
                                title: context.l10n.devicesSearchEmptyTitle,
                                message: context.l10n.devicesSearchEmptyMessage,
                                action: AppButton(
                                  label: context.l10n.devicesClearSearch,
                                  role: AppButtonRole.secondaryOnPage,
                                  size: AppButtonSize.section,
                                  onPressed: query.clear,
                                ),
                              ),
                            ),
                          if (initialLoad)
                            const SliverPadding(
                              padding: contentPadding,
                              sliver: SliverToBoxAdapter(
                                child: SkeletonRows(
                                  height:
                                      DesignTokens.componentDeviceTileSize +
                                      2 * DesignTokens.spacingMd,
                                  leadingSize:
                                      DesignTokens.componentDeviceTileSize,
                                  trailing: true,
                                  cardRadius:
                                      DesignTokens.componentListGroupRounded,
                                  gap: DesignTokens.spacingMd,
                                ),
                              ),
                            )
                          else if (devices.isNotEmpty)
                            // 卡片间距 12。
                            SliverPadding(
                              padding: contentPadding,
                              sliver: SliverList.separated(
                                itemCount: groups.length,
                                findItemIndexCallback: (key) =>
                                    positions[(key as ValueKey<String>).value],
                                separatorBuilder: (_, _) => const SizedBox(
                                  height: DesignTokens.spacingMd,
                                ),
                                itemBuilder: (context, index) {
                                  final group = groups[index];
                                  return SettingsGroup(
                                    key: ValueKey(group.first.id),
                                    children: [
                                      for (final device in group)
                                        DeviceCard(
                                          key: ValueKey(device.id),
                                          device: device,
                                          selected:
                                              split && device.id == currentId,
                                          onOpen: split
                                              ? () =>
                                                    selection.value = device.id
                                              : null,
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: DesignTokens.spacingLg),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
              const PageChromeBottomSliver(),
            ],
          ),
        ),
      );
    }

    final selected =
        appDevices.where((d) => d.id == selection.value).firstOrNull ??
        initialDevice;
    final pane = useRef<({String deviceId, GoRouter router})?>(null);
    GoRouter paneRouter(String deviceId) {
      if (pane.value case final current? when current.deviceId == deviceId) {
        return current.router;
      }
      final router = createDevicePaneRouter(deviceId);
      pane.value = (deviceId: deviceId, router: router);
      return router;
    }

    /// 窗口变窄放不下两栏时，把右侧正开着的页面接到整个窗口。
    void leavePane() {
      final current = pane.value;
      if (current == null) return;
      if (current.router.canPop()) {
        final location = current.router.state.uri.toString();
        final outer = GoRouter.of(context);
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!context.mounted) return;
          // 双栏默认展示的首台设备也要留在返回栈中。
          selection.value = current.deviceId;
          unawaited(outer.push<void>(location));
        });
      }
      pane.value = null;
    }

    void closeDetail() {
      if (initialDevice != null) {
        closePage<void>(context);
      } else {
        selection.value = null;
      }
    }

    return WorkspacePanes(
      onCloseDetail: selected == null ? null : closeDetail,
      hasContent: appDevices.isNotEmpty || selected != null,
      builder: (context, split, useSideToolbar) {
        final detail = selected ?? (split ? appDevices.firstOrNull : null);
        if (!split) leavePane();
        final router = split && detail != null ? paneRouter(detail.id) : null;
        final manageButton = detail == null
            ? null
            : _ManageButton(deviceId: detail.id, router: router);
        return (
          list: buildList(context, split, detail?.id, useSideToolbar),
          detail: detail == null
              ? const SizedBox.shrink()
              : router != null
              ? DevicePane(
                  key: ValueKey(detail.id),
                  router: router,
                  showManagement: !useSideToolbar,
                )
              : DeviceWorkspacePage(
                  key: ValueKey(detail.id),
                  device: detail,
                  onBack: closeDetail,
                  manageButton: manageButton,
                ),
          sideActions: [
            if (useSideToolbar) ...[
              if (RemoteWindows.hasWindows(context))
                const RemoteWindowsButton(),
              if (!showWelcome) addButton,
              ?manageButton,
            ],
          ],
        );
      },
    );
  }
}

/// 双栏右侧的起始页：所选设备的工作台。
class DevicePaneHome extends StatelessWidget {
  const DevicePaneHome({super.key, required this.device});
  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context) => DeviceWorkspacePage(
    device: device,
    pane: true,
    manageButton: DevicePane.maybeOf(context)!.showManagement
        ? _ManageButton(deviceId: device.id)
        : null,
  );
}

class _ManageButton extends StatelessWidget {
  const _ManageButton({required this.deviceId, this.router});
  final String deviceId;

  /// 按钮在右侧窗格之外（系统竖栏）时，指明在哪个窗格里打开。
  final GoRouter? router;

  @override
  Widget build(BuildContext context) => GlassActionIcon(
    tooltip: context.l10n.devicesManagement,
    icon: const Icon(AppIcons.deviceManagement),
    onPressed: () {
      final route = DeviceManagementRoute(deviceId: deviceId);
      if (router case final router?) {
        unawaited(router.push<void>(route.location));
      } else {
        unawaited(route.push<void>(context));
      }
    },
  );
}

/// 首次添加（Ardot「首次添加」37:2797）：纵向 40% 处，最宽 320、左右 24；
/// 160 插图下 16 为 `headline` 标题，8 为 `subheadline` 说明，24 为主按钮。
/// 第一次打开时说清三件事：能做什么、手机要准备什么、第一次要做哪一步。
class _FirstDevice extends StatelessWidget {
  const _FirstDevice();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    return Align(
      // 纵向 40%：与共用空态同一落点（design.md「空态」）。
      alignment: const Alignment(0, -.2),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: DesignTokens.spacingXxl,
          vertical: DesignTokens.componentEmptyStatePadding,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: DesignTokens.componentEmptyStateWidth,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FirstDeviceIllustration(),
              const SizedBox(height: DesignTokens.spacingLg),
              Text(
                context.l10n.devicesWelcomeTitle,
                style: type.headline,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: DesignTokens.spacingLg),
              for (final (icon, text) in [
                (LucideIcons.monitorSmartphone, context.l10n.devicesWelcomeCan),
                (LucideIcons.circleCheck, context.l10n.devicesWelcomeNoInstall),
                (AppIcons.connectionScan, context.l10n.devicesWelcomeSteps),
              ])
                Padding(
                  padding: const EdgeInsets.only(
                    bottom: DesignTokens.spacingMd,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: DesignTokens.spacingMd,
                    children: [
                      Icon(
                        icon,
                        size: DesignTokens.componentChevronSize,
                        color: colors.primary,
                      ),
                      Expanded(
                        child: Text(
                          text,
                          style: type.subheadline.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: DesignTokens.spacingMd),
              AppButton(
                label: context.l10n.devicesAddDevice,
                icon: AppIcons.add,
                role: AppButtonRole.primary,
                onPressed: () => const AddDeviceRoute().push<void>(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

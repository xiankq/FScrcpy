import 'dart:math' as math;

import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/apps/phone_app_launcher.dart';
import 'package:fscrcpy/pages/apps/widgets/phone_app_icon.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/action_row.dart';
import 'package:fscrcpy/widgets/async_content.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';

import 'workspace_app_grid.dart';

/// 应用行的原图标（Ardot「应用行 / 排序」37:915、「应用行 / 选择」37:920：36 点、圆角 8）。
const _rowIconSize = 36.0;

class FavoriteApps extends ConsumerWidget {
  const FavoriteApps({super.key, required this.device});

  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (saved, recent) = ref.watch(
      preferencesProvider.select((state) {
        final settings = state.values.deviceSettings[device.id];
        return (settings?.favoriteApps, settings?.recentApps);
      }),
    );
    final favorites = saved ?? const <FavoriteDeviceApp>[];
    // 没固定几个时用最近打开过的补上，第一次用就有内容，不用先去添加。
    final shown = [
      ...favorites,
      for (final app in recent ?? const <FavoriteDeviceApp>[])
        if (!favorites.any(
          (item) =>
              item.packageName == app.packageName && item.userId == app.userId,
        ))
          app,
    ].take(math.max(favorites.length, recentAppLimit)).toList();
    final online = device.status == .connected;
    Future<void> edit() async {
      if (favorites.isEmpty && !online) {
        feedback(context, context.l10n.devicesFavoritesNeedConnection);
        return;
      }
      final next = await Navigator.of(context).push<List<FavoriteDeviceApp>>(
        MaterialPageRoute(
          builder: (_) => favorites.isEmpty
              ? _ChooseApps(deviceId: device.id, initial: favorites)
              : _EditFavorites(device: device, initial: favorites),
        ),
      );
      if (next == null || !context.mounted) return;
      await performAction(
        context,
        () => ref
            .read(preferencesProvider.notifier)
            .updateDevice(device.id, DevicePreferences(favoriteApps: next)),
      );
    }

    if (shown.isEmpty) {
      return AppButton(
        role: AppButtonRole.secondaryOnPage,
        expand: true,
        icon: AppIcons.add,
        label: context.l10n.devicesAddFavoriteApps,
        onPressed: edit,
      );
    }
    return WorkspaceAppGrid(
      title: context.l10n.devicesFavoriteApps,
      deviceId: device.id,
      apps: [
        for (final app in shown)
          DeviceApp(
            packageName: app.packageName,
            name: app.name,
            userId: app.userId,
          ),
      ],
      onOpen: (app) {
        if (online) {
          openPhoneApp(context, ref, device, app);
        } else {
          feedback(context, context.l10n.devicesOpenUnavailableOffline);
        }
      },
      onMenu: (source, app) {
        if (online) {
          openPhoneApp(context, ref, device, app, chooseAt: source);
        } else {
          feedback(context, context.l10n.devicesOpenUnavailableOffline);
        }
      },
      empty: const SizedBox.shrink(),
      actionLabel: context.l10n.devicesEdit,
      onAction: edit,
    );
  }
}

class _EditFavorites extends HookConsumerWidget {
  const _EditFavorites({required this.device, required this.initial});
  final DeviceSnapshot device;
  final List<FavoriteDeviceApp> initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final apps = useState(initial);
    final online = ref.watch(
      deviceListProvider.select(
        (state) =>
            state.devices
                .where((item) => item.id == device.id)
                .firstOrNull
                ?.status ==
            .connected,
      ),
    );
    void reorder(int from, int to) {
      final next = [...apps.value];
      next.insert(to, next.removeAt(from));
      apps.value = next;
    }

    final count = apps.value.length;
    return PageFrame(
      title: context.l10n.devicesManageFavoriteApps,
      subtitle: deviceName(device),
      onBack: () => Navigator.pop(context),
      bottom: AppButton(
        role: AppButtonRole.primary,
        expand: true,
        onPressed: () => Navigator.pop(context, apps.value),
        label: context.l10n.devicesDone,
      ),
      child: CustomScrollView(
        slivers: [
          const PageChromeSliver(),
          SliverPadding(
            padding: const EdgeInsets.symmetric(
              horizontal: DesignTokens.componentPagePadding,
            ),
            sliver: SliverReorderableList(
              itemCount: count,
              onReorderItem: reorder,
              itemBuilder: (context, index) {
                final app = apps.value[index];
                return Semantics(
                  key: ValueKey((app.packageName, app.userId)),
                  customSemanticsActions: {
                    if (index > 0)
                      CustomSemanticsAction(
                        label: context.l10n.devicesMoveUp,
                      ): () =>
                          reorder(index, index - 1),
                    if (index + 1 < count)
                      CustomSemanticsAction(
                        label: context.l10n.devicesMoveDown,
                      ): () =>
                          reorder(index, index + 1),
                  },
                  child: _GroupSlice(
                    first: index == 0,
                    last: index == count - 1,
                    child: AppListRow(
                      leading: _AppIcon(deviceId: device.id, app: app),
                      leadingWidth: _rowIconSize,
                      title: Text(app.name),
                      trailing: ReorderableDragStartListener(
                        index: index,
                        child: Icon(
                          LucideIcons.gripVertical,
                          size: DesignTokens.componentBarGlyphSize,
                          color: AppColors.of(context).text,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (count > 0)
            SliverPadding(
              padding: const EdgeInsets.symmetric(
                horizontal: DesignTokens.componentPagePadding,
              ),
              sliver: SliverToBoxAdapter(
                child: SectionFooter(context.l10n.devicesReorderHint),
              ),
            ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              DesignTokens.componentPagePadding,
              DesignTokens.componentListSectionGap,
              DesignTokens.componentPagePadding,
              0,
            ),
            sliver: SliverToBoxAdapter(
              child: SettingsGroup(
                children: [
                  ActionRow(
                    icon: AppIcons.add,
                    title: context.l10n.devicesChooseApps,
                    value: context.l10n.devicesSelectedCount(count),
                    enabled: online,
                    onTap: online
                        ? () async {
                            final result = await Navigator.of(context)
                                .push<List<FavoriteDeviceApp>>(
                                  MaterialPageRoute(
                                    builder: (_) => _ChooseApps(
                                      deviceId: device.id,
                                      initial: apps.value,
                                    ),
                                  ),
                                );
                            if (result != null && context.mounted) {
                              apps.value = result;
                            }
                          }
                        : null,
                  ),
                ],
              ),
            ),
          ),
          const PageChromeBottomSliver(),
        ],
      ),
    );
  }
}

class _ChooseApps extends HookConsumerWidget {
  const _ChooseApps({required this.deviceId, required this.initial});
  final String deviceId;
  final List<FavoriteDeviceApp> initial;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = useState(initial);
    final provider = installedDeviceAppsProvider(deviceId);
    final result = ref.watch(provider);
    return PageFrame(
      title: context.l10n.devicesChooseFavoriteApps,
      onBack: () => Navigator.pop(context),
      bottom: AppButton(
        role: AppButtonRole.primary,
        expand: true,
        onPressed: () => Navigator.pop(context, selected.value),
        label: context.l10n.devicesDone,
      ),
      child: AsyncContent<List<DeviceApp>>(
        loadingPlaceholder: const GroupedListView(
          padding: EdgeInsets.symmetric(
            horizontal: DesignTokens.componentPagePadding,
          ),
          children: [
            SettingsGroup(
              children: [
                SkeletonRows(
                  lines: 1,
                  leadingSize: _rowIconSize,
                  trailing: true,
                ),
              ],
            ),
          ],
        ),
        loading: result.isLoading,
        data: result.value,
        error: result.error,
        onRefresh: () => ref.invalidate(provider),
        emptyTitle: context.l10n.devicesAppsUnavailable,
        builder: (context, apps) => ListView.builder(
          padding:
              const EdgeInsets.symmetric(
                horizontal: DesignTokens.componentPagePadding,
              ) +
              PageChromePadding.of(context),
          itemCount: apps.length,
          itemBuilder: (context, index) {
            final app = apps[index];
            final entry = (
              packageName: app.packageName,
              name: app.name,
              userId: app.userId,
            );
            final old = selected.value
                .where(
                  (item) =>
                      item.packageName == app.packageName &&
                      item.userId == app.userId,
                )
                .firstOrNull;
            return _GroupSlice(
              first: index == 0,
              last: index == apps.length - 1,
              child: Semantics(
                checked: old != null,
                child: AppListRow(
                  selected: old != null,
                  leading: _AppIcon(
                    deviceId: deviceId,
                    app: (
                      packageName: app.packageName,
                      name: app.name,
                      userId: app.userId,
                    ),
                  ),
                  leadingWidth: _rowIconSize,
                  title: Text(app.name),
                  trailing: SelectionMark(selected: old != null),
                  onTap: () {
                    selected.value = old == null
                        ? [...selected.value, entry]
                        : selected.value.where((item) => item != old).toList();
                  },
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _AppIcon extends StatelessWidget {
  const _AppIcon({required this.deviceId, required this.app});
  final String deviceId;
  final FavoriteDeviceApp app;

  @override
  Widget build(BuildContext context) => PhoneAppIcon(
    deviceId: deviceId,
    packageName: app.packageName,
    userId: app.userId,
    size: _rowIconSize,
  );
}

/// 开放列表中的一行，按位置画出分组卡片的一段：首行带上圆角、末行带下圆角，
/// 非末行在标题起点下方画分隔线（与 [SettingsGroup] 同一外观，但每行由视口分别布局）。
class _GroupSlice extends StatelessWidget {
  const _GroupSlice({
    required this.first,
    required this.last,
    required this.child,
  });
  final bool first;
  final bool last;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    const radius = Radius.circular(DesignTokens.componentListGroupRounded);
    return Material(
      color: colors.card,
      shape: RoundedSuperellipseBorder(
        borderRadius: BorderRadius.vertical(
          top: first ? radius : Radius.zero,
          bottom: last ? radius : Radius.zero,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          child,
          if (!last)
            PositionedDirectional(
              start: listRowSeparatorIndent(_rowIconSize),
              end: DesignTokens.componentListRowPadding,
              bottom: 0,
              height: DesignTokens.componentSeparatorHeight,
              child: ColoredBox(color: colors.separator),
            ),
        ],
      ),
    );
  }
}

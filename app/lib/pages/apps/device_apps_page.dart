import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/pages/apps/phone_app_launcher.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/pages/apps/widgets/phone_app_icon.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/async_content.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';

/// 应用宫格项（Ardot 应用宫格项 37:2150）：宽 78，上下 8，图标 48 与 `caption` 标签间距 4。
const _cellWidth = 78.0;
const _iconSize = 48.0;
const _cellPadding = DesignTokens.spacingSm;
const _labelGap = DesignTokens.spacingXs;

/// 宫格卡片内距（Ardot R5 全部应用 2:1154：左右 8、上下 12，行间 12）。
const _gridPadding = EdgeInsets.symmetric(
  horizontal: DesignTokens.spacingSm,
  vertical: DesignTokens.spacingMd,
);
const _rowGap = DesignTokens.spacingMd;

class DeviceAppsPage extends HookConsumerWidget {
  const DeviceAppsPage({
    super.key,
    required this.device,
    this.searchOnEntry = false,
  });
  final bool searchOnEntry;
  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = useTextEditingController();
    useListenable(query);
    final provider = installedDeviceAppsProvider(device.id);
    final result = ref.watch(provider);
    void refresh() => ref.invalidate(provider);
    return PageFrame(
      wide: true,
      title: context.l10n.pagesAppsTitle,
      subtitle: deviceName(device),
      searchOnEntry: searchOnEntry,
      onSearchSubmitted: (_) {
        // 回车直接打开第一个结果，不用再把手移到鼠标上。
        final first = matchingApps(
          result.value ?? const [],
          query.text,
        ).firstOrNull;
        if (query.text.isNotEmpty && first != null) {
          openPhoneApp(context, ref, device, first);
        }
      },
      search: (controller: query, hint: context.l10n.pagesAppsSearchHint),
      actions: [
        GlassActionIcon(
          tooltip: context.l10n.devicesRefresh,
          onPressed: result.isLoading ? null : refresh,
          icon: AppRefreshIcon(refreshing: result.isLoading),
        ),
      ],
      child: AsyncContent(
        loading: result.isLoading,
        data: result.value,
        loadingPlaceholder: CustomScrollView(
          slivers: [
            const PageChromeSliver(),
            const SliverPadding(
              padding: EdgeInsets.symmetric(
                horizontal: DesignTokens.componentPagePadding,
              ),
              sliver: SliverToBoxAdapter(
                child: LoadingSkeleton(child: _SkeletonGrid()),
              ),
            ),
            const PageChromeBottomSliver(),
          ],
        ),
        error: result.error,
        onRefresh: refresh,
        emptyTitle: context.l10n.pagesAppsUnreadable,
        alternative: AppButton(
          role: AppButtonRole.text,
          size: AppButtonSize.section,
          onPressed: () => openRemoteRoute(context, deviceId: device.id),
          label: context.l10n.pagesContinueOnPhone,
        ),
        builder: (context, data) {
          final apps = matchingApps(data, query.text);
          final positions = {
            for (final (index, app) in apps.indexed) app.packageName: index,
          };
          return CustomScrollView(
            slivers: [
              const PageChromeSliver(),
              if (apps.isEmpty)
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: EmptyContent(
                    icon: LucideIcons.layoutGrid,
                    title: query.text.isEmpty
                        ? context.l10n.pagesAppsEmptyTitle
                        : context.l10n.pagesAppsNotFound,
                    message: query.text.isEmpty
                        ? context.l10n.pagesAppsEmptyMessage
                        : context.l10n.pagesAppsSearchTip,
                    action: AppButton(
                      role: AppButtonRole.secondaryOnPage,
                      size: AppButtonSize.section,
                      onPressed: query.text.isEmpty ? refresh : query.clear,
                      label: query.text.isEmpty
                          ? context.l10n.pagesRecheck
                          : context.l10n.pagesClearSearch,
                    ),
                  ),
                )
              else ...[
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DesignTokens.componentPagePadding,
                  ),
                  sliver: _GridCard(
                    itemCount: apps.length,
                    findChildIndexCallback: (key) =>
                        positions[(key as ValueKey<String>).value],
                    itemBuilder: (context, index) {
                      final app = apps[index];
                      return _AppCell(
                        key: ValueKey(app.packageName),
                        deviceId: device.id,
                        name: app.name,
                        packageName: app.packageName,
                        onTap: () => openPhoneApp(context, ref, device, app),
                        onMenu: (source) => openPhoneApp(
                          context,
                          ref,
                          device,
                          app,
                          chooseAt: source,
                        ),
                      );
                    },
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: DesignTokens.componentPagePadding,
                  ),
                  sliver: SliverToBoxAdapter(
                    child: SectionFooter(context.l10n.pagesAppsFooter),
                  ),
                ),
              ],
              const SliverToBoxAdapter(
                child: SizedBox(height: DesignTokens.spacingLg),
              ),
              const PageChromeBottomSliver(),
            ],
          );
        },
      ),
    );
  }
}

/// 宫格项高度：上下内距、图标、间距和一行随系统缩放的 `caption` 标签。
///
/// 标签高度按实际排版量出：缩放后的行高会取整到像素，直接相乘会差零点几点。
double _cellHeight(BuildContext context) {
  final painter = TextPainter(
    text: TextSpan(text: 'Ag', style: AppTypography.of(context).caption),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final label = painter.height;
  painter.dispose();
  return 2 * _cellPadding + _iconSize + _labelGap + label;
}

/// 全部应用的宫格卡片：`card` 圆角 24，按 78 点列宽等分列数，每行高随文字缩放。
class _GridCard extends StatelessWidget {
  const _GridCard({
    required this.itemCount,
    required this.itemBuilder,
    required this.findChildIndexCallback,
  });
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final ChildIndexGetter findChildIndexCallback;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    final cellHeight = _cellHeight(context);
    return DecoratedSliver(
      decoration: ShapeDecoration(
        color: AppColors.of(context).card,
        shape: const RoundedSuperellipseBorder(
          borderRadius: BorderRadius.all(
            Radius.circular(DesignTokens.componentListGroupRounded),
          ),
        ),
      ),
      sliver: SliverPadding(
        padding: _gridPadding,
        sliver: SliverLayoutBuilder(
          builder: (context, constraints) => SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount:
                  (constraints.crossAxisExtent / (_cellWidth * scale))
                      .floor()
                      .clamp(1, 12),
              mainAxisExtent: cellHeight,
              mainAxisSpacing: _rowGap,
            ),
            itemCount: itemCount,
            itemBuilder: itemBuilder,
            findChildIndexCallback: findChildIndexCallback,
          ),
        ),
      ),
    );
  }
}

/// 读取中的宫格占位：与真实宫格同列宽、同项高（图标加标签），铺满一屏，
/// 读取完成换成真实内容时卡片高度不跳变。
class _SkeletonGrid extends StatelessWidget {
  const _SkeletonGrid();

  @override
  Widget build(BuildContext context) {
    final cellHeight = _cellHeight(context);
    final caption = AppTypography.of(context).caption;
    final labelHeight = MediaQuery.textScalerOf(context)
        .scale(caption.fontSize!);
    final rows = (MediaQuery.sizeOf(context).height / (cellHeight + _rowGap))
        .ceil()
        .clamp(2, 12);
    return Material(
      color: AppColors.of(context).card,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(DesignTokens.componentListGroupRounded),
        ),
      ),
      child: Padding(
        padding: _gridPadding,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final scale = MediaQuery.textScalerOf(context)
                .scale(1)
                .clamp(1.0, 2.0);
            final columns = (constraints.maxWidth / (_cellWidth * scale))
                .floor()
                .clamp(1, 12);
            return Wrap(
              runSpacing: _rowGap,
              children: [
                for (var index = 0; index < columns * rows; index++)
                  SizedBox(
                    width: constraints.maxWidth / columns,
                    height: cellHeight,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SkeletonBlock(
                          width: _iconSize,
                          height: _iconSize,
                          radius: DesignTokens.roundedMd,
                        ),
                        const SizedBox(height: _labelGap),
                        SkeletonBlock(
                          width: _iconSize - 8,
                          height: labelHeight,
                        ),
                      ],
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

class _AppCell extends StatelessWidget {
  const _AppCell({
    super.key,
    required this.deviceId,
    required this.name,
    required this.packageName,
    required this.onTap,
    required this.onMenu,
  });
  final String deviceId;
  final String name;
  final String packageName;
  final VoidCallback onTap;
  final ValueChanged<BuildContext> onMenu;

  @override
  Widget build(BuildContext context) => AppTooltip(
    message: name,
    excludeFromSemantics: true,
    child: InkWell(
      customBorder: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(DesignTokens.roundedMd)),
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: AppColors.of(context).pressed,
      onTap: onTap,
      onLongPress: () => onMenu(context),
      onSecondaryTap: () => onMenu(context),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: _cellPadding),
        child: Column(
          children: [
            PhoneAppIcon(
              size: _iconSize,
              deviceId: deviceId,
              packageName: packageName,
            ),
            const SizedBox(height: _labelGap),
            Text(
              name,
              style: AppTypography.of(context).caption,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    ),
  );
}

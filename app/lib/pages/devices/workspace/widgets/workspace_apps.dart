import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/pages/apps/phone_app_launcher.dart';
import 'package:fscrcpy/pages/devices/workspace/widgets/favorite_apps.dart';
import 'package:fscrcpy/pages/devices/workspace/widgets/running_apps.dart';
import 'package:fscrcpy/pages/devices/workspace/widgets/workspace_app_grid.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/search_field.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// 结果卡一次最多列出的应用；更多的去「全部应用」。
const _resultLimit = 12;

/// 输入时搜索框下方留给结果的屏幕高度占比。
const _resultShare = .35;

/// 工作台的应用区：直接输入就能找应用，回车打开第一个；没在搜索时是常用和正在运行。
class WorkspaceApps extends HookConsumerWidget {
  const WorkspaceApps({super.key, required this.device});

  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final query = useTextEditingController();
    useListenable(query);
    final online = device.status == DeviceConnectionStatus.connected;
    final searching = online && query.text.trim().isNotEmpty;
    // 开始输入才读取应用列表，打开工作台不多等一次查询。
    final installed = searching
        ? ref.watch(installedDeviceAppsProvider(device.id))
        : null;
    final matches = searching
        ? matchingApps(installed?.value ?? const [], query.text)
        : const <DeviceApp>[];
    Future<void> open(DeviceApp app, {BuildContext? chooseAt}) {
      final result = openPhoneApp(
        context,
        ref,
        device,
        app,
        chooseAt: chooseAt,
      );
      // 找到并打开后这次搜索就结束了，回来时直接看到常用和正在运行。
      // 选择打开方式的菜单要贴着图标，此时先保留结果。
      if (chooseAt == null) query.clear();
      return result;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: DesignTokens.spacingMd,
      children: [
        if (online)
          CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): query.clear,
            },
            child: AppSearchField(
              controller: query,
              hintText: context.l10n.pagesAppsSearchHint,
              // 软键盘出来后把搜索框推到上面，下方留出看结果的位置。
              scrollPadding: EdgeInsets.only(
                bottom: MediaQuery.sizeOf(context).height * _resultShare,
              ),
              onSubmitted: (_) {
                if (matches.firstOrNull case final app?) open(app);
              },
            ),
          ),
        Material(
          color: AppColors.of(context).card,
          shape: const RoundedSuperellipseBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(DesignTokens.componentListGroupRounded),
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (searching)
                WorkspaceAppGrid(
                  title: context.l10n.pagesAppsSearchResults,
                  device: device,
                  apps: matches.take(_resultLimit).toList(),
                  loading: installed!.isLoading && !installed.hasValue,
                  onOpen: open,
                  onMenu: (source, app) => open(app, chooseAt: source),
                  empty: Text(
                    context.l10n.pagesAppsNotFound,
                    style: AppTypography.of(context).subheadline
                        .copyWith(color: AppColors.of(context).textSecondary),
                  ),
                )
              else ...[
                FavoriteApps(device: device),
                if (online)
                  const Divider(
                    height: 1,
                    indent: DesignTokens.spacingLg,
                    endIndent: DesignTokens.spacingLg,
                  ),
                if (online)
                  RunningApps(key: ValueKey(device.id), device: device),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

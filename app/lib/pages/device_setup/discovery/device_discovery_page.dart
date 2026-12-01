import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/connection_validation.dart';
import 'package:fscrcpy/core/devices/device_discovery_provider.dart';
import 'package:fscrcpy/core/devices/device_setup.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/async_content.dart';
import 'package:fscrcpy/widgets/loading_skeleton.dart';
import 'package:fscrcpy/widgets/connection_content.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/page_frame.dart';

class DeviceDiscoveryPage extends ConsumerWidget {
  const DeviceDiscoveryPage({super.key, this.returnSelection = false});
  final bool returnSelection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(deviceDiscoveryProvider);
    final settings = ref.watch(systemSettingsProvider);
    final denied = switch (state.error) {
      RequestFailure(code: 'permission_denied') => true,
      _ => false,
    };
    void refresh() => ref.invalidate(deviceDiscoveryProvider);
    return PageFrame(
      title: context.l10n.setupDiscoverTitle,
      actions: [
        GlassActionIcon(
          onPressed: state.isLoading ? null : refresh,
          tooltip: context.l10n.setupRefresh,
          icon: AppRefreshIcon(refreshing: state.isLoading),
        ),
      ],
      child: ConnectionContent(
        child: AsyncContent<List<DiscoveredDevice>>(
          loadingPlaceholder: GroupedListView(
            padding: _listPadding,
            children: [
              LoadingSkeleton(
                child: SettingsGroup(
                  separatorIndent: tileRowSeparatorIndent,
                  children: [
                    for (var index = 0; index < 3; index++)
                      const AppListRow(
                        leading: SkeletonBlock(
                          width: DesignTokens.componentIconTileSize,
                          height: DesignTokens.componentIconTileSize,
                        ),
                        title: SkeletonLine(fraction: 0.68),
                        subtitle: SkeletonLine(fraction: 0.5, secondary: true),
                        trailing: SkeletonBlock(
                          width: DesignTokens.spacingJumbo,
                          height: DesignTokens.spacingMd,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          loading: state.isLoading,
          data: state.value,
          error: state.error,
          onRefresh: refresh,
          emptyTitle: context.l10n.setupDiscoverUnavailable,
          failure: denied
              ? context.l10n.devicesCheckNetworkDeniedMessage
              : context.l10n.setupDiscoverFailure,
          alternative: denied && settings.canOpen(.localNetwork)
              ? AppButton(
                  label: context.l10n.devicesOpenLocalNetworkSettings,
                  onPressed: () => settings.open(.localNetwork),
                )
              : null,
          builder: (context, list) {
            if (list.isEmpty) {
              return GroupedListView(
                padding: _listPadding,
                children: [
                  EmptyContent(
                    icon: AppIcons.connectionDiscovery,

                    scene: EmptyScene.pulse,
                    title: context.l10n.setupDiscoverEmptyTitle,
                    message: context.l10n.setupDiscoverEmptyMessage,
                    action: AppButton(
                      role: AppButtonRole.primary,
                      onPressed: refresh,
                      label: context.l10n.setupSearchAgain,
                    ),
                  ),
                ],
              );
            }
            return GroupedListView(
              padding: _listPadding,
              children: [
                SettingsGroup(
                  children: [
                    for (final d in list)
                      _DiscoveredRow(
                        key: ValueKey(d.serviceName),
                        device: d,
                        onTap: () {
                          if (returnSelection) {
                            Navigator.of(context).pop(d);
                            return;
                          }
                          final endpoint = d.endpoints.firstOrNull;
                          final pairingService = d.kind == .pairing;
                          ConnectionFormRoute(
                            pairing: pairingService,
                            transport: pairingService
                                ? null
                                : d.kind == .tcp
                                ? ConnectionTransport.tcp
                                : ConnectionTransport.tls,
                            address: endpoint?.address ?? '',
                            port: endpoint?.port.toString() ?? '',
                            deviceId: d.deviceId,
                          ).push<void>(context);
                        },
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// 正文从页头下 12 开始，左右 16（design.md「页面结构」）。
const _listPadding = EdgeInsets.fromLTRB(
  DesignTokens.componentPagePadding,
  DesignTokens.spacingMd,
  DesignTokens.componentPagePadding,
  DesignTokens.componentPagePadding,
);

/// 附近设备行（Ardot A1 2:942）：设备色块、名称与端点，行尾为配对状态和箭头。
class _DiscoveredRow extends StatelessWidget implements GroupedRow {
  const _DiscoveredRow({super.key, required this.device, required this.onTap});

  final DiscoveredDevice device;
  final VoidCallback onTap;

  @override
  double get separatorIndent => tileRowSeparatorIndent;

  @override
  Widget build(BuildContext context) => AppListRow(
    leading: const ListIconBadge(
      icon: LucideIcons.smartphone,
      backgroundColor: FunctionTone.device,
    ),
    title: WordSafeText(
      device.instance.isEmpty
          ? context.l10n.setupNearbyAndroidDevice
          : device.instance,
    ),
    subtitle: SingleLineText(_endpointLabel(device.endpoints.firstOrNull)),
    value: device.kind == .pairing
        ? context.l10n.setupAwaitingPairing
        : device.trusted
        ? context.l10n.setupTrusted
        : context.l10n.setupNeedsAuthorization,
    chevron: true,
    onTap: onTap,
  );
}

String _endpointLabel(DiscoveredEndpoint? endpoint) {
  if (endpoint == null) return l10n.setupEndpointUnavailable;
  final (:address, :port) = endpoint;
  final host = address.contains(':') && !address.startsWith('[')
      ? '[$address]'
      : address;
  return '$host:$port';
}

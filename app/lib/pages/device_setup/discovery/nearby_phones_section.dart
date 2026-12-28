import 'dart:async';

import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/device_discovery_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/device_setup.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/devices/nearby_phones.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/section_title.dart';

/// 两轮搜索之间的停顿：手机刚打开无线调试时几秒内出现，又不一直占着网络。
const _rescanDelay = Duration(seconds: 4);

/// 添加设备页里的「附近设备」：停留期间持续搜索，手机打开无线调试后自己出现，不用手动刷新。
class NearbyPhonesSection extends HookConsumerWidget {
  const NearbyPhonesSection({
    super.key,
    required this.enabled,
    required this.onSelected,
  });

  final bool enabled;
  final ValueChanged<NearbyPhone> onSelected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(deviceDiscoveryProvider);
    final known = ref.watch(deviceListProvider.select((list) => list.devices));
    final settings = ref.watch(systemSettingsProvider);
    final denied = switch (state.error) {
      RequestFailure(code: 'permission_denied') => true,
      _ => false,
    };
    final searching = state.isLoading;
    final watching = enabled && TickerMode.valuesOf(context).enabled;
    useEffect(() {
      if (searching || denied || !watching) return null;
      final timer = Timer(
        _rescanDelay,
        () => ref.invalidate(deviceDiscoveryProvider),
      );
      return timer.cancel;
    }, [searching, denied, watching]);

    final phones = nearbyPhones(
      state.value ?? const <DiscoveredDevice>[],
      known,
    );
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          context.l10n.setupNearbyDevices,
          action: searching
              ? const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: DesignTokens.spacingMd,
                  ),
                  child: SizedBox.square(
                    dimension: DesignTokens.componentChevronSize,
                    child: ContentLoadingIndicator(),
                  ),
                )
              : null,
        ),
        if (phones.isEmpty)
          ContentPanel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  denied
                      ? context.l10n.devicesCheckNetworkDeniedMessage
                      : state.hasError && !searching
                      ? context.l10n.setupDiscoverFailure
                      : state.hasValue
                      ? context.l10n.setupNearbyEmpty
                      : context.l10n.setupNearbyScanning,
                  style: type.subheadline.copyWith(color: colors.textSecondary),
                ),
                if (denied) ...[
                  const SizedBox(height: DesignTokens.spacingMd),
                  AppButton(
                    role: AppButtonRole.secondary,
                    label: settings.canOpen(.localNetwork)
                        ? context.l10n.devicesOpenLocalNetworkSettings
                        : context.l10n.setupSearchAgain,
                    onPressed: () => settings.canOpen(.localNetwork)
                        ? settings.open(.localNetwork)
                        : ref.invalidate(deviceDiscoveryProvider),
                  ),
                ],
              ],
            ),
          )
        else
          SettingsGroup(
            children: [
              for (final phone in phones)
                AppListRow(
                  key: ValueKey(
                    phone.saved?.id ??
                        (phone.service.kind, phone.service.endpoint),
                  ),
                  leading: const ListIconBadge(icon: LucideIcons.smartphone),
                  title: Text(_name(context, phone)),
                  subtitleMaxLines: null,
                  subtitle: Text(_hint(context, phone)),
                  chevron: true,
                  onTap: enabled ? () => onSelected(phone) : null,
                ),
            ],
          ),
      ],
    );
  }

  static String _name(BuildContext context, NearbyPhone phone) =>
      switch (phone) {
        (service: _, saved: final saved?, tail: _) => deviceName(saved),
        (service: _, saved: _, tail: final tail?) =>
          context.l10n.setupNearbyNewPhone(tail),
        _ => context.l10n.setupNearbyNewPhoneUnnamed,
      };

  static String _hint(BuildContext context, NearbyPhone phone) {
    final saved = phone.saved;
    if (saved != null) {
      return saved.status == DeviceConnectionStatus.connected
          ? context.l10n.commonStatusConnected
          : context.l10n.setupNearbyTapConnect;
    }
    return switch (phone.service.kind) {
      .pairing => context.l10n.setupNearbyTapEnterCode,
      .tcp => context.l10n.setupNearbyTapApprove,
      .tls => context.l10n.setupNearbyNeedsPairing,
    };
  }
}

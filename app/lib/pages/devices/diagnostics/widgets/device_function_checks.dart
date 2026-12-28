import 'package:material_ui/material_ui.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/device_assessment.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/async_content.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/state_note.dart';

class DeviceFunctionChecks extends ConsumerWidget {
  const DeviceFunctionChecks({
    super.key,
    required this.device,
    this.refreshKey = 0,
  });
  final DeviceSnapshot device;
  final int refreshKey;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = deviceCapabilitiesProvider(
      device.id,
      revision: refreshKey,
    );
    final query = ref.watch(provider);
    return AsyncContent(
      loading: query.isLoading,
      data: query.value,
      error: query.error,
      onRefresh: () => ref.invalidate(provider),
      emptyTitle: context.l10n.devicesFeatureChecksEmpty,
      builder: (context, data) {
        final capabilities = data.capabilities;
        final colors = AppColors.of(context);
        if (capabilities.isEmpty) {
          return StateNote(context.l10n.devicesFeatureChecksNeedConnection);
        }
        // 功能检查行（Ardot 诊断行 37:925）：功能名、原因副标题，行尾状态文字加状态图形。
        return SettingsGroup(
          children: [
            for (final cap in [
              ...capabilities.where((c) => c.status != .available),
              ...capabilities.where((c) => c.status == .available),
            ])
              AppListRow(
                title: Text(_featureName(cap.feature)),
                subtitle: Text(context.text(cap.reason)),
                value: _statusText(cap.status),
                trailing: Icon(
                  switch (cap.status) {
                    .available => LucideIcons.circleCheck,
                    .unavailable => LucideIcons.circleX,
                    .limited || .needsSetup => LucideIcons.triangleAlert,
                    _ => LucideIcons.circleDashed,
                  },
                  size: DesignTokens.componentSectionGlyphSize,
                  color: switch (cap.status) {
                    .available => colors.success,
                    .unavailable => colors.error,
                    .limited || .needsSetup => colors.warning,
                    _ => colors.textSecondary,
                  },
                ),
              ),
          ],
        );
      },
    );
  }
}

String _statusText(DeviceFeatureStatus status) => switch (status) {
  .available => l10n.devicesFeatureAvailable,
  .limited => l10n.devicesFeatureLimited,
  .unavailable => l10n.devicesFeatureUnavailable,
  .needsSetup => l10n.devicesFeatureNeedsSetup,
  .unknown => l10n.devicesFeatureNotChecked,
  .stopped => l10n.devicesFeatureStopped,
  .unverified => l10n.devicesFeatureUnverified,
};

String _featureName(DeviceFeature feature) => switch (feature) {
  .shell => l10n.devicesFeatureShell,
  .files => l10n.devicesFeatureFiles,
  .wirelessPairing => l10n.devicesFeatureWirelessPairing,
  .screen => l10n.devicesFeatureScreen,
  .clipboard => l10n.devicesFeatureClipboard,
  .apps => l10n.devicesFeatureApps,
  .audio => l10n.devicesFeatureAudio,
  .notifications => l10n.devicesFeatureNotifications,
  .calls => l10n.devicesFeatureCalls,
  .background => l10n.devicesFeatureBackground,
};

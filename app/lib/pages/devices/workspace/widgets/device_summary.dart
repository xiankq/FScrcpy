import 'package:fscrcpy/widgets/devices/device_status.dart';
import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/devices/models/device_battery.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/devices/device_identity.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';

/// 设备名与手机轮廓形成一组。连接状态独立于配对记录，电量只展示实测值。
class DeviceSummary extends StatelessWidget {
  const DeviceSummary({
    super.key,
    required this.device,
    this.battery,
    this.onOpen,
    required this.openLabel,
    this.connecting = false,
  });
  final DeviceSnapshot device;
  final VoidCallback? onOpen;
  final String openLabel;
  final DeviceBattery? battery;
  final bool connecting;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final displayedDevice = connecting
        ? device.copyWith(status: .connecting)
        : device;
    final transport = device.transport;
    final level = battery?.level;
    final status = battery?.status ?? DeviceBatteryStatus.unknown;
    final charging = status == .charging;
    final statusLabel = deviceBatteryStatusLabel(status);
    final levelLabel = level == null
        ? context.l10n.devicesBatteryUnavailable
        : context.l10n.devicesBatteryLevel(level);
    final batteryIcon = charging
        ? LucideIcons.batteryCharging
        : level == null
        ? LucideIcons.battery
        : level <= 20
        ? LucideIcons.batteryLow
        : level < 70
        ? LucideIcons.batteryMedium
        : LucideIcons.batteryFull;
    Widget metric(
      IconData icon,
      String value, {
      String? accessibilityLabel,
      Color? iconColor,
      bool emphasized = false,
    }) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: DesignTokens.componentSectionGlyphSize,
          color: iconColor ?? colors.text,
        ),
        const SizedBox(width: DesignTokens.spacingSm),
        Flexible(
          child: Text(
            value,
            style: emphasized ? type.label : type.subheadline,
            semanticsLabel: accessibilityLabel ?? value,
          ),
        ),
      ],
    );

    final transportLabel = device.transport == null
        ? null
        : deviceTransportLabel(device);
    final identity = DeviceIdentity(device: displayedDevice, showcase: true);
    final statusText = device.status == .paired && !connecting
        ? context.l10n.commonStatusPaired
        : deviceStatusText(displayedDevice);
    final name = deviceName(device);
    final version = device.androidVersion;
    final statusColor = switch (displayedDevice.status) {
      .connected => colors.success,
      .failed => colors.error,
      .unauthorized => colors.warning,
      _ => colors.textSecondary,
    };
    // 大字下把空间留给名称和连接状态，打开画面仍可用下方的主按钮。
    final showPhone = MediaQuery.textScalerOf(context).scale(1) <= 1.5;
    final phone = onOpen == null
        ? identity
        : AppTooltip(
            message: openLabel,
            excludeFromSemantics: true,
            child: Semantics(
              button: true,
              label: '$name · $openLabel',
              child: InkWell(
                borderRadius: BorderRadius.circular(DesignTokens.roundedMd),
                onTap: onOpen,
                child: identity,
              ),
            ),
          );
    final hasMetrics = transportLabel != null || level != null;
    final metrics = Wrap(
      spacing: DesignTokens.spacingMd,
      runSpacing: DesignTokens.spacingSm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (transportLabel != null)
          metric(
            transport == .usb ? LucideIcons.usb : LucideIcons.wifi,
            transportLabel,
          ),
        if (level != null)
          metric(
            batteryIcon,
            percent(level),
            emphasized: true,
            accessibilityLabel: statusLabel == null
                ? levelLabel
                : context.l10n.devicesBatteryAccessibility(
                    levelLabel,
                    statusLabel,
                  ),
            iconColor: charging ? colors.success : null,
          ),
      ],
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final below =
            showPhone &&
            constraints.maxWidth < MediaQuery.textScalerOf(context).scale(260);
        final header = Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: AppTooltip(
                      message: name,
                      excludeFromSemantics: true,
                      child: Text(
                        name,
                        style: type.title1,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(height: DesignTokens.spacingXs),
                  Wrap(
                    spacing: DesignTokens.spacingSm,
                    runSpacing: DesignTokens.spacingXs,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          statusText,
                          style: type.subheadline.copyWith(
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (version != null)
                        Text(
                          'Android $version',
                          style: type.subheadline.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                    ],
                  ),
                  if (hasMetrics && !below) ...[
                    const SizedBox(height: DesignTokens.spacingLg),
                    metrics,
                  ],
                ],
              ),
            ),
            if (showPhone) ...[
              const SizedBox(width: DesignTokens.spacingLg),
              phone,
            ],
          ],
        );
        if (!below || !hasMetrics) return header;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            header,
            const SizedBox(height: DesignTokens.spacingMd),
            metrics,
          ],
        );
      },
    );
  }
}

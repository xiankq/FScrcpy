import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/devices/models/device_battery.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/device_labels.dart';

/// 页头已有设备名，摘要只显示状态和可核实的连接信息。
class DeviceSummary extends StatelessWidget {
  const DeviceSummary({
    super.key,
    required this.device,
    this.battery,
    this.connecting = false,
  });
  final DeviceSnapshot device;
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

    final transportLabel = switch (transport) {
      .usb => context.l10n.devicesUsbDebugging,
      .tcp => context.l10n.devicesTransportIp,
      .tls || .wireless => context.l10n.devicesTransportWirelessDebugging,
      null => null,
    };
    return Wrap(
      spacing: DesignTokens.spacingLg,
      runSpacing: DesignTokens.spacingSm,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            device.status == .paired && !connecting
                ? context.l10n.commonStatusPaired
                : deviceStatusText(displayedDevice),
            style: type.headline.copyWith(
              color: switch (displayedDevice.status) {
                .connected => colors.success,
                .failed => colors.error,
                _ => colors.text,
              },
            ),
          ),
        ),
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
  }
}

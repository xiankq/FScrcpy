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
import 'package:fscrcpy/widgets/devices/device_status.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';

/// 工作台概览的上半部（Ardot 37:1510「概览」）：左侧 `title1` 设备名、系统版本、
/// 电量与连接方式，右侧手机轮廓，间距 16。
class DeviceSummary extends StatelessWidget {
  const DeviceSummary({
    super.key,
    required this.device,
    this.battery,
    this.connecting = false,
    this.pane = false,
    this.onOpen,
  });
  final DeviceSnapshot device;
  final DeviceBattery? battery;
  final bool connecting;

  /// 双栏时设备名已在这一栏的页头和左侧列表里，这里改说连接状态。
  final bool pane;

  /// 点手机轮廓打开屏幕；没有连接时为空。
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final displayedDevice = connecting
        ? device.copyWith(status: .connecting)
        : device;
    final version = device.androidVersion;
    final model = device.model;
    final name = deviceName(device);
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
      String? token,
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
          // 地址作为整体换行，自身放不下一行时缩小或省略，不从中间断开。
          child: Text.rich(
            textKeepingToken(
              value,
              token,
              style: emphasized ? type.label : type.subheadline,
            ),
            semanticsLabel: accessibilityLabel ?? value,
          ),
        ),
      ],
    );

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                child: Text(
                  pane ? deviceStatusText(displayedDevice) : name,
                  style: type.title1,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (version != null || model != null && model != name) ...[
                const SizedBox(height: DesignTokens.spacingXs),
                Text(
                  version != null ? 'Android $version' : model!,
                  style: type.subheadline.copyWith(color: colors.textSecondary),
                ),
              ],
              const SizedBox(height: DesignTokens.spacingLg),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: DesignTokens.spacingSm,
                children: [
                  metric(
                    batteryIcon,
                    level == null ? '—' : percent(level),
                    emphasized: true,
                    accessibilityLabel: statusLabel == null
                        ? levelLabel
                        : context.l10n.devicesBatteryAccessibility(
                            levelLabel,
                            statusLabel,
                          ),
                    iconColor: charging ? colors.success : null,
                  ),
                  if (transport != null)
                    metric(
                      transport == .usb ? LucideIcons.usb : LucideIcons.wifi,
                      transport == .usb
                          ? context.l10n.devicesUsbDebugging
                          : deviceTransportLabel(device),
                      token: deviceEndpointLabel(device),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: DesignTokens.spacingLg),
        _PhoneOutline(
          device: displayedDevice,
          pane: pane,
          onOpen: connecting ? null : onOpen,
        ),
      ],
    );
  }
}

class _PhoneOutline extends StatelessWidget {
  const _PhoneOutline({
    required this.device,
    required this.pane,
    required this.onOpen,
  });

  final DeviceSnapshot device;
  final bool pane;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final outline = DeviceIdentity(device: device, showcase: true, pane: pane);
    if (onOpen == null) {
      return Semantics(label: deviceStatusText(device), child: outline);
    }
    final label = context.l10n.devicesOpenPhoneScreen;
    return AppTooltip(
      message: label,
      excludeFromSemantics: true,
      child: Semantics(
        button: true,
        label: label,
        child: InkWell(
          customBorder: const RoundedSuperellipseBorder(
            borderRadius: BorderRadius.all(
              Radius.circular(DesignTokens.roundedMd),
            ),
          ),
          onTap: onOpen,
          child: outline,
        ),
      ),
    );
  }
}

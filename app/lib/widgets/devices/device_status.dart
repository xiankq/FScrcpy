import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/locale.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/device_labels.dart';

/// 设备连接状态文字，`subheadline`（紧凑时 `footnote`）+ `text-secondary`。
class DeviceStatus extends StatelessWidget {
  const DeviceStatus({super.key, required this.device, this.compact = false});
  final DeviceSnapshot device;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final type = AppTypography.of(context);
    return Text(
      deviceStatusText(device),
      style: (compact ? type.footnote : type.subheadline).copyWith(
        color: AppColors.of(context).textSecondary,
      ),
    );
  }
}

/// 连接方式；网络连接带上地址和端口，方便区分同一台手机的不同连接。
String deviceTransportLabel(DeviceSnapshot device) {
  final endpoint = _endpoint(device);
  return switch (device.transport) {
    .usb => 'USB',
    .tls =>
      endpoint == null
          ? l10n.devicesTransportWirelessDebugging
          : l10n.devicesTransportWirelessDebuggingEndpoint(endpoint),
    .tcp || .wireless =>
      endpoint == null
          ? l10n.devicesTransportIp
          : l10n.devicesTransportIpEndpoint(endpoint),
    null => l10n.devicesTransportUnknown,
  };
}

String? _endpoint(DeviceSnapshot device) {
  final address = device.address;
  if (address == null || address.isEmpty) return null;
  final host = address.contains(':') ? '[$address]' : address;
  return device.port == null ? host : '$host:${device.port}';
}

import 'dart:io';

import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';

import 'models/connection_transport.dart';

import 'package:scrcpy_connect/core/settings/app_locale.dart';

export 'models/connection_transport.dart';

ConnectionTransport connectionTransportForRecord(DeviceSnapshot record) =>
    record.transport == DeviceTransport.tcp && record.guid == null
    ? ConnectionTransport.tcp
    : ConnectionTransport.tls;

String? validateAddress(String? input) {
  final text = input?.trim() ?? '';
  if (text.isEmpty) return l10n.sysDeviceAddressRequired;
  if (text.contains(RegExp(r'\s|://|/'))) return l10n.sysDeviceAddressNoScheme;
  if (text.contains(':')) {
    final unwrapped = text.startsWith('[') && text.endsWith(']')
        ? text.substring(1, text.length - 1)
        : text;
    final zone = unwrapped.split('%');
    if (zone.length > 2 ||
        (zone.length == 2 && zone[1].isEmpty) ||
        InternetAddress.tryParse(zone[0])?.type != InternetAddressType.IPv6) {
      return l10n.sysDeviceAddressInvalid;
    }
    return null;
  }
  if (RegExp(r'^\d+(\.\d+){3}$').hasMatch(text) &&
      text.split('.').any((part) => int.parse(part) > 255)) {
    return l10n.sysDeviceAddressOctetRange;
  }
  if (text.length > 253 ||
      !RegExp(r'^[a-zA-Z0-9][a-zA-Z0-9._-]*$').hasMatch(text) ||
      text
          .split('.')
          .any(
            (label) =>
                label.isEmpty ||
                label.startsWith('-') ||
                label.endsWith('-') ||
                label.length > 63,
          )) {
    return l10n.sysDeviceAddressInvalid;
  }
  return null;
}

String? validatePort(String? input) {
  final text = input?.trim() ?? '';
  if (text.isEmpty) return l10n.sysDevicePortRequired;
  final port = int.tryParse(text);
  return port == null || port < 1 || port > 65535
      ? l10n.sysDevicePortRange
      : null;
}

String? responseDeviceId(Json? response, [String? fallback]) {
  final nested = response?['device'];
  final id =
      response?['deviceId'] ??
      response?['id'] ??
      (nested is Map<Object?, Object?> ? nested['id'] : null) ??
      fallback;
  return id is String && id.isNotEmpty ? id : null;
}

import 'package:scrcpy_connect/core/devices/models/device_record.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

final class DeviceImportReceipt {
  DeviceImportReceipt({
    required Iterable<String> deviceIds,
    required this.importedAt,
    required this.importGlobalPreferences,
  }) : deviceIds = List.unmodifiable(deviceIds);
  final List<String> deviceIds;
  final int importedAt;
  final bool importGlobalPreferences;
  Map<String, Object?> toJson() => {
    'deviceIds': deviceIds,
    'importedAt': importedAt,
    'importGlobalPreferences': importGlobalPreferences,
  };
  factory DeviceImportReceipt.fromJson(Object? input) {
    final value = recordObject(input);
    final ids = value['deviceIds'];
    final stamp = value['importedAt'];
    if (ids is! List ||
        ids.length > 256 ||
        ids.any((id) => id is! String || !validDeviceId(id)) ||
        ids.toSet().length != ids.length ||
        stamp is! int ||
        stamp < 0 ||
        value['importGlobalPreferences'] is! bool) {
      throw DeviceRecordsFailure(
        'records_corrupt',
        l10n.sysLinkImportRecordCorrupt,
      );
    }
    return DeviceImportReceipt(
      deviceIds: ids.cast<String>(),
      importedAt: stamp,
      importGlobalPreferences: value['importGlobalPreferences']! as bool,
    );
  }
}

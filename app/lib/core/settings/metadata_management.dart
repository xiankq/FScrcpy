import 'package:fscrcpy/core/devices/models/device_metadata.dart';
import 'package:fscrcpy/core/settings/models/settings_import.dart';

export 'package:fscrcpy/core/settings/models/settings_import.dart';

abstract interface class MetadataManagement {
  Future<DeviceMetadata> exportMetadata();
  Future<SettingsImportPreview> previewImport(DeviceMetadata metadata);
  Future<SettingsImportResult> importMetadata(
    SettingsImportPreview preview, {
    bool importGlobalPreferences = false,
  });
}

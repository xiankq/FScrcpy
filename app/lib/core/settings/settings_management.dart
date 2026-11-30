import 'package:fscrcpy/core/settings/models/preferences.dart';

export 'package:fscrcpy/core/settings/models/preferences.dart';

abstract interface class SettingsManagement {
  Future<Preferences> read();
  Future<Preferences> update(
    PreferenceChanges changes, {
    int? expectedRevision,
  });
}

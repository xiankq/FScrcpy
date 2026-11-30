import 'package:fscrcpy/core/events/models/app_event.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';

final class SettingsChanged extends AppEvent {
  const SettingsChanged(this.preferences);
  final Preferences preferences;
  @override
  String get type => 'settings.changed';
}

import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

export 'package:scrcpy_connect/core/settings/app_locale.dart';

final appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

extension AppLocalizationsContext on BuildContext {
  /// 没有挂载本应用文案的子树（独立视图、测试里的简易外壳）退回当前界面语言。
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ?? _global;
}

AppLocalizations get _global => l10n;

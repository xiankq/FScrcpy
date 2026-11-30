import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/core/settings/app_text.dart';

export 'package:fscrcpy/core/settings/app_locale.dart';
export 'package:fscrcpy/core/settings/app_text.dart';

final appLocalizationsDelegates = <LocalizationsDelegate<Object?>>[
  AppLocalizations.delegate,
  ...GlobalMaterialLocalizations.delegates,
];

extension AppLocalizationsContext on BuildContext {
  /// 没有挂载本应用文案的子树（独立视图、测试里的简易外壳）退回当前界面语言。
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ?? _global;

  /// 能力层交来的文字按本控件所在的界面语言显示；切换语言时随控件重建。
  String text(AppText value) => value.of(l10n);
}

AppLocalizations get _global => l10n;

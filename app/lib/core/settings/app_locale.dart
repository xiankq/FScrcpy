import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/l10n/generated/app_localizations.dart';

export 'package:fscrcpy/l10n/generated/app_localizations.dart'
    show AppLocalizations;

/// 简体中文固定为中国大陆区域，繁体中文为台湾区域，日期、时间和系统控件按对应格式显示。
const appChineseLocale = Locale('zh', 'CN');
const appTraditionalChineseLocale = Locale.fromSubtags(
  languageCode: 'zh',
  scriptCode: 'Hant',
  countryCode: 'TW',
);
const appEnglishLocale = Locale('en');

const _locales = {
  AppLanguage.zh: appChineseLocale,
  AppLanguage.zhHant: appTraditionalChineseLocale,
  AppLanguage.en: appEnglishLocale,
  AppLanguage.ja: Locale('ja'),
  AppLanguage.ko: Locale('ko'),
  AppLanguage.es: Locale('es'),
  AppLanguage.fr: Locale('fr'),
  AppLanguage.de: Locale('de'),
  AppLanguage.pt: Locale('pt', 'BR'),
  AppLanguage.ru: Locale('ru'),
};

final List<Locale> appSupportedLocales = List.unmodifiable(_locales.values);

/// 语言选择里显示的名称：每种语言用它自己的写法，不随界面语言翻译。
String appLanguageName(AppLanguage language) => switch (language) {
  AppLanguage.system => throw ArgumentError.value(language, 'language'),
  AppLanguage.zh => '简体中文',
  AppLanguage.zhHant => '繁體中文',
  AppLanguage.en => 'English',
  AppLanguage.ja => '日本語',
  AppLanguage.ko => '한국어',
  AppLanguage.es => 'Español',
  AppLanguage.fr => 'Français',
  AppLanguage.de => 'Deutsch',
  AppLanguage.pt => 'Português (Brasil)',
  AppLanguage.ru => 'Русский',
};

/// 用户选择的语言；跟随系统时返回 null，由 [resolveAppLocale] 按系统语言挑选。
Locale? appLocaleFor(AppLanguage language) => _locales[language];

/// 按系统首选语言的先后挑第一个支持的语言；中文按字形或地区分简繁，都不支持时用英文。
Locale resolveAppLocale(List<Locale>? preferred, Iterable<Locale> _) {
  final locales = (preferred == null || preferred.isEmpty)
      ? PlatformDispatcher.instance.locales
      : preferred;
  for (final locale in locales) {
    if (_match(locale) case final match?) return match;
  }
  return appEnglishLocale;
}

Locale? _match(Locale locale) {
  if (locale.languageCode == 'zh') {
    final traditional =
        locale.scriptCode == 'Hant' ||
        (locale.scriptCode == null &&
            const {'TW', 'HK', 'MO'}.contains(locale.countryCode));
    return traditional ? appTraditionalChineseLocale : appChineseLocale;
  }
  for (final supported in _locales.values) {
    if (supported.languageCode == locale.languageCode) return supported;
  }
  return null;
}

/// 当前界面语言的文案，供没有 BuildContext 的地方（错误说明、系统通知等）使用。
/// 应用根部在每次确定语言后调用 [useAppLocale] 更新。
AppLocalizations get l10n => _current ??= lookupAppLocalizations(
  resolveAppLocale(PlatformDispatcher.instance.locales, appSupportedLocales),
);
AppLocalizations? _current;

void useAppLocale(Locale locale) {
  if (_current?.localeName == lookupAppLocalizations(locale).localeName) return;
  _current = lookupAppLocalizations(locale);
}

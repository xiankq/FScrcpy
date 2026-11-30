import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:scrcpy_connect/core/settings/models/preferences.dart';
import 'package:scrcpy_connect/l10n/generated/app_localizations.dart';

export 'package:scrcpy_connect/l10n/generated/app_localizations.dart'
    show AppLocalizations;

/// 界面语言只有简体中文和英文。中文区域固定为中国大陆，日期、时间和系统控件按中文格式、
/// 汉字取简体字形；其他系统语言一律用英文。
const appChineseLocale = Locale('zh', 'CN');
const appEnglishLocale = Locale('en');
const appSupportedLocales = [appChineseLocale, appEnglishLocale];

/// 用户选择的语言；跟随系统时返回 null，由 [resolveAppLocale] 按系统语言挑选。
Locale? appLocaleFor(AppLanguage language) => switch (language) {
  AppLanguage.system => null,
  AppLanguage.zh => appChineseLocale,
  AppLanguage.en => appEnglishLocale,
};

Locale resolveAppLocale(List<Locale>? preferred, Iterable<Locale> _) {
  final first = (preferred == null || preferred.isEmpty)
      ? PlatformDispatcher.instance.locale
      : preferred.first;
  return first.languageCode == 'zh' ? appChineseLocale : appEnglishLocale;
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

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/styles/locale.dart';

void main() {
  test('跟随系统：按首选语言挑第一个支持的语言，中文分简繁，都不支持时用英文', () {
    Locale resolve(List<Locale> locales) =>
        resolveAppLocale(locales, appSupportedLocales);
    expect(resolve(const [Locale('zh', 'TW')]), appTraditionalChineseLocale);
    expect(
      resolve(const [
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      ]),
      appTraditionalChineseLocale,
    );
    expect(resolve(const [Locale('zh', 'HK')]), appTraditionalChineseLocale);
    expect(resolve(const [Locale('zh', 'MO')]), appTraditionalChineseLocale);
    expect(resolve(const [Locale('zh', 'SG')]), const Locale('zh', 'CN'));
    expect(resolve(const [Locale('zh')]), const Locale('zh', 'CN'));
    expect(resolve(const [Locale('ja', 'JP')]), const Locale('ja'));
    expect(resolve(const [Locale('pt', 'PT')]), const Locale('pt'));
    expect(resolve(const [Locale('pt', 'BR')]), const Locale('pt'));
    expect(resolve(const [Locale('es', 'MX')]), const Locale('es'));
    // 首选语言不支持时按系统列表的下一个；都不支持才用英文。
    expect(
      resolve(const [Locale('sw'), Locale('de', 'AT')]),
      const Locale('de'),
    );
    expect(resolve(const [Locale('sw')]), const Locale('en'));
    expect(appLocaleFor(AppLanguage.system), isNull);
    expect(appLocaleFor(AppLanguage.en), const Locale('en'));
  });

  testWidgets('选择英文后界面文案切到英文', (tester) async {
    Widget app(AppLanguage language) => MaterialApp(
      locale: appLocaleFor(language),
      localeListResolutionCallback: resolveAppLocale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: Builder(
        builder: (context) => Column(
          children: [
            Text(context.l10n.appName),
            Text(context.l10n.languageTitle),
          ],
        ),
      ),
    );
    await tester.pumpWidget(app(AppLanguage.zh));
    expect(find.text('FScrcpy'), findsOneWidget);
    expect(find.text('语言'), findsOneWidget);
    await tester.pumpWidget(app(AppLanguage.en));
    await tester.pumpAndSettle();
    expect(find.text('FScrcpy'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/core/settings/models/preferences.dart';
import 'package:scrcpy_connect/styles/locale.dart';

void main() {
  test('跟随系统：中文系统用简体中文，其他语言用英文', () {
    Locale resolve(List<Locale> locales) =>
        resolveAppLocale(locales, appSupportedLocales);
    expect(resolve(const [Locale('zh', 'TW')]), const Locale('zh', 'CN'));
    expect(resolve(const [Locale('zh')]), const Locale('zh', 'CN'));
    expect(resolve(const [Locale('ja', 'JP')]), const Locale('en'));
    expect(appLocaleFor(AppLanguage.system), isNull);
    expect(appLocaleFor(AppLanguage.en), const Locale('en'));
  });

  testWidgets('选择英文后界面文案切到英文', (tester) async {
    Widget app(AppLanguage language) => MaterialApp(
      locale: appLocaleFor(language),
      localeListResolutionCallback: resolveAppLocale,
      supportedLocales: appSupportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      home: Builder(builder: (context) => Text(context.l10n.appName)),
    );
    await tester.pumpWidget(app(AppLanguage.system));
    expect(find.text('安卓互联'), findsOneWidget);
    await tester.pumpWidget(app(AppLanguage.en));
    await tester.pumpAndSettle();
    expect(find.text('Fscrcpy'), findsOneWidget);
  });
}

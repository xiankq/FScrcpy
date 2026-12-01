import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/choice_picker.dart';
import 'package:fscrcpy/widgets/dialogs.dart';

void main() {
  testWidgets('重复操作反馈只排一次，下一条不同反馈仍会出现', (tester) async {
    final messenger = GlobalKey<ScaffoldMessengerState>();
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        scaffoldMessengerKey: messenger,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () {
                feedback(context, '相同提示');
                feedback(context, '相同提示');
                feedback(context, '下一条提示');
              },
              child: const Text('显示反馈'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('显示反馈'));
    await tester.pumpAndSettle();
    expect(find.text('相同提示'), findsOneWidget);
    messenger.currentState!.hideCurrentSnackBar();
    await tester.pumpAndSettle();
    expect(find.text('相同提示'), findsNothing);
    expect(find.text('下一条提示'), findsOneWidget);
  });

  // 防回归：对话框和弹层的文字在打开时就固定下来，打开期间切换语言（跟随系统时系统换了语言，
  // 或桌面另一个窗口里改了语言）仍显示旧语言。
  testWidgets('打开着的确认框随界面语言切换', (tester) async {
    final locale = await _show(
      tester,
      (context) => confirm(
        context,
        (AppLocalizations l10n) => l10n.settingsLogsClearTitle,
        (AppLocalizations l10n) => l10n.settingsLogsClearMessage,
      ),
    );
    expect(find.text('清空运行日志？'), findsOneWidget);

    locale.value = appEnglishLocale;
    await tester.pumpAndSettle();

    expect(find.text('Clear logs?'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });

  testWidgets('打开着的单选弹层随界面语言切换标题和选项', (tester) async {
    final locale = await _show(
      tester,
      (context) => showChoicePicker<bool>(
        context: context,
        title: (AppLocalizations l10n) => l10n.languageTitle,
        options: const [true],
        label: (_) => context.l10n.commonCancel,
        isSelected: (_) => false,
      ),
    );
    expect(find.text('语言'), findsOneWidget);
    expect(find.text('取消'), findsOneWidget);

    locale.value = appEnglishLocale;
    await tester.pumpAndSettle();

    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
  });
}

Future<ValueNotifier<Locale>> _show(
  WidgetTester tester,
  Future<Object?> Function(BuildContext context) open,
) async {
  final locale = ValueNotifier(appChineseLocale);
  addTearDown(locale.dispose);
  addTearDown(() => useAppLocale(appChineseLocale));
  await tester.pumpWidget(
    ValueListenableBuilder(
      valueListenable: locale,
      builder: (context, current, _) => MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        locale: current,
        supportedLocales: appSupportedLocales,
        localizationsDelegates: appLocalizationsDelegates,
        builder: (context, child) {
          useAppLocale(Localizations.localeOf(context));
          return child!;
        },
        home: Builder(
          builder: (context) => Center(
            child: TextButton(
              onPressed: () => open(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return locale;
}

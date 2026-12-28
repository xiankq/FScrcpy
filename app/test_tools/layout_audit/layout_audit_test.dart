// Layout audit: pumps the real pages in every UI language that has an ARB
// file, at phone/tablet/desktop sizes, with real fonts, and reports text that
// is truncated, broken inside a word, wrapped inside single-line controls, or
// pushed onto its own line by an adaptive fallback.
//
// Run from app/:  flutter test --no-pub test_tools/layout_audit
// See test/README.md (「布局检查」) for options.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/desktop_window_frame.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'audit_fonts.dart';
import 'audit_inspector.dart';
import 'audit_report.dart';
import 'audit_scenarios.dart';

/// A window the audit renders at.
final class AuditSize {
  const AuditSize(this.name, this.width, this.height, {this.textScale = 1});
  final String name;
  final double width, height, textScale;

  bool get desktop => width >= 1000;
  String get label =>
      '$name ${width.toInt()}x${height.toInt()}'
      '${textScale == 1 ? '' : ' @${textScale}x'}';
}

const auditSizes = [
  AuditSize('phone', 360, 780),
  AuditSize('phone', 360, 780, textScale: 1.3),
  AuditSize('phone', 390, 844),
  AuditSize('phone', 390, 844, textScale: 1.3),
  AuditSize('tablet', 768, 1024),
  AuditSize('desktop-split', 1080, 720),
  AuditSize('desktop', 1280, 800),
];

// Extra cases where a title or a fixed action can crowd out the page body.
const stressSizes = [
  AuditSize('phone', 360, 780, textScale: 2),
  AuditSize('phone', 320, 568, textScale: 1.3),
  AuditSize('desktop', 1080, 480),
];

/// ARB tag (file suffix) -> locale the app uses for it.
Locale localeForTag(String tag) => switch (tag) {
  'zh' || 'zh_CN' => appChineseLocale,
  'zh_Hant' || 'zh_TW' => appTraditionalChineseLocale,
  'pt' || 'pt_BR' => const Locale('pt', 'BR'),
  _ => Locale(tag),
};

List<String> _filter(String name) => (Platform.environment[name] ?? '')
    .split(',')
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toList();

void main() {
  final l10nDir = Directory('lib/l10n');
  final available = l10nDir.existsSync()
      ? (l10nDir
            .listSync()
            .map((f) => f.uri.pathSegments.last)
            .where((n) => n.startsWith('app_') && n.endsWith('.arb'))
            .map((n) => n.substring(4, n.length - 4))
            .toList()
          ..sort())
      : <String>[];
  final requested = _filter('LAYOUT_AUDIT_LOCALES');
  final locales = requested.isEmpty ? available : requested;
  final pageFilter = _filter('LAYOUT_AUDIT_PAGES');
  final sizeFilter = _filter('LAYOUT_AUDIT_SIZES');
  final candidates = Platform.environment['LAYOUT_AUDIT_STRESS'] == '1'
      ? stressSizes
      : auditSizes;
  final sizes = [
    for (final size in candidates)
      if (sizeFilter.isEmpty || sizeFilter.any((f) => size.label.contains(f)))
        size,
  ];
  final scenarios = [
    for (final scenario in auditScenarios())
      if (pageFilter.isEmpty || pageFilter.any(scenario.name.contains))
        scenario,
  ];
  final outDir =
      Platform.environment['LAYOUT_AUDIT_OUT'] ?? 'build/layout_audit';

  late AuditFonts fonts;
  late AuditReport report;
  late LayoutInspector inspector;
  final indexes = <String, ArbIndex>{};
  var skip = false;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    fonts = await AuditFonts.load();
    if (!fonts.usable) {
      skip = true;
      // ignore: avoid_print
      print(
        'Layout audit skipped: no real UI font found '
        '(looked for ${fonts.missing.join(', ')}). '
        'Set LAYOUT_AUDIT_FONT=/path/to/font.ttf.',
      );
      return;
    }
    final loaded = fonts.loaded.entries
        .map(
          (e) => '${e.key}=${e.value.map((p) => p.split('/').last).join('+')}',
        )
        .join('; ');
    report = AuditReport(fontNote: '${fonts.primaryName}; $loaded');
    inspector = LayoutInspector(_appWidgetNames());
    for (final tag in locales) {
      indexes[tag] = ArbIndex.load('lib/l10n/app_$tag.arb');
    }
  });

  tearDownAll(() {
    if (!skip) report.write(outDir);
  });

  for (final tag in locales) {
    if (!available.contains(tag)) {
      test('locale $tag', () {}, skip: 'no lib/l10n/app_$tag.arb');
      continue;
    }
    for (final scenario in scenarios) {
      for (final size in sizes) {
        if (!scenario.runsAt(size)) continue;
        testWidgets('$tag · ${scenario.name} · ${size.label}', (tester) async {
          if (skip) {
            markTestSkipped('no real font');
            return;
          }
          final run = await _audit(
            tester,
            scenario: scenario,
            size: size,
            locale: localeForTag(tag),
            fonts: fonts,
            inspector: inspector,
          );
          report.add(
            AuditRun(
              locale: tag,
              page: scenario.name,
              size: size.label,
              findings: run.$1,
              error: run.$2,
              warnings: run.$3,
            ),
            indexes[tag]!,
          );
          if (scenario.name == 'settings') {
            expect(run.$2, isNull);
            expect(
              run.$1.where(
                (finding) =>
                    finding.keys.contains('settingsAppearanceTitle') &&
                    (finding.kind == IssueKind.stacked ||
                        finding.kind == IssueKind.wrapped ||
                        finding.ellipsized),
              ),
              isEmpty,
              reason: '外观选择器应与完整标题同排',
            );
          }
        });
      }
    }
  }
}

Future<(List<Finding>, String?, List<String>)> _audit(
  WidgetTester tester, {
  required AuditScenario scenario,
  required AuditSize size,
  required Locale locale,
  required AuditFonts fonts,
  required LayoutInspector inspector,
}) async {
  final view = tester.view;
  view
    ..physicalSize = Size(size.width, size.height)
    ..devicePixelRatio = 1
    ..padding = size.desktop
        ? FakeViewPadding.zero
        : const FakeViewPadding(top: 24, bottom: 16)
    ..viewPadding = size.desktop
        ? FakeViewPadding.zero
        : const FakeViewPadding(top: 24, bottom: 16);
  addTearDown(view.reset);
  final dispatcher = tester.platformDispatcher
    ..localesTestValue = [locale]
    ..localeTestValue = locale
    ..textScaleFactorTestValue = size.textScale
    ..accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
  addTearDown(dispatcher.clearAllTestValues);
  useAppLocale(locale);

  // 桌面尺寸按桌面平台的字号和行高检查。
  if (size.desktop) debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
  inspector.seenTexts.clear();
  final collector = ErrorCollector()..start();
  final findings = <Finding>[];
  String? error;
  try {
    final theme = ConnectTokens.theme(
      Brightness.light,
      fontFamily: AuditFonts.primaryFamily,
      fontFamilyFallback: fonts.fallbackFor(locale.languageCode),
    );
    final router = scenario.location == null
        ? null
        : createAppRouter(initialLocation: scenario.location!);
    if (router != null) addTearDown(router.dispose);
    Widget frame(BuildContext context, Widget? child) => size.desktop
        ? DesktopWindowInsets(left: 69, right: 0, top: 28, child: child!)
        : child!;
    await tester.pumpWidget(
      ProviderScope(
        overrides: scenario.overrides(),
        child: router != null
            ? MaterialApp.router(
                locale: locale,
                supportedLocales: appSupportedLocales,
                localizationsDelegates: appLocalizationsDelegates,
                theme: theme,
                debugShowCheckedModeBanner: false,
                routerConfig: router,
                builder: frame,
              )
            : MaterialApp(
                locale: locale,
                supportedLocales: appSupportedLocales,
                localizationsDelegates: appLocalizationsDelegates,
                theme: theme,
                debugShowCheckedModeBanner: false,
                builder: frame,
                home: scenario.page!(),
              ),
      ),
    );
    await settle(tester);
    if (scenario.act != null) {
      await scenario.act!(tester);
      await settle(tester);
    }
    if (scenario.expectText?.call() case final text?) {
      final target = find.text(text);
      // A long dialog can place the last action below the fold. It must
      // actually become reachable when scrolled, not just exist in the tree.
      if (target.hitTestable().evaluate().isEmpty && target.evaluate().isNotEmpty) {
        await Scrollable.ensureVisible(tester.element(target.last), alignment: .5);
        await settle(tester);
      }
      if (target.hitTestable().evaluate().isEmpty) {
        throw StateError(
          'expected "$text" to be visible after the interaction',
        );
      }
    }
    findings.addAll(inspector.inspect(tester));
    if (scenario.scroll) {
      findings.addAll(await _scrollThrough(tester, inspector));
    }
  } catch (e, stack) {
    error = '$e\n${stack.toString().split('\n').take(6).join('\n')}';
  } finally {
    collector.stop();
  }
  if (Platform.environment['LAYOUT_AUDIT_DUMP'] case final path?
      when path.isNotEmpty) {
    File(path).writeAsStringSync(
      '## ${locale.toLanguageTag()} · ${scenario.name} · ${size.label}\n'
      '${inspector.seenTexts.map((t) => '- ${t.replaceAll('\n', '⏎')}').join('\n')}\n\n',
      mode: FileMode.append,
    );
  }
  // Unmount inside the test so timers and providers are released.
  await tester.pumpWidget(const SizedBox.shrink());
  debugDefaultTargetPlatformOverride = null;
  final pending = tester.takeException();
  final errors = [?error, ...collector.errors, if (pending != null) '$pending'];
  findings.addAll(collector.findings);
  final unique = <String, Finding>{};
  for (final f in findings) {
    unique.putIfAbsent(f.identity, () => f);
  }
  return (
    unique.values.toList(),
    errors.isEmpty ? null : errors.join('\n'),
    collector.warnings.toSet().toList(),
  );
}

/// Pumps until idle, but never hangs on a looping animation.
Future<void> settle(WidgetTester tester) async {
  try {
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 3),
    );
  } on FlutterError catch (e) {
    if (!e.message.contains('pumpAndSettle timed out')) rethrow;
  }
}

/// Scrolls each primary vertical list to reveal the rows below the fold.
Future<List<Finding>> _scrollThrough(
  WidgetTester tester,
  LayoutInspector inspector,
) async {
  final found = <Finding>[];
  final states = tester
      .stateList<ScrollableState>(find.byType(Scrollable))
      .where((s) {
        final position = s.position;
        final box = s.context.findRenderObject();
        return s.axisDirection == AxisDirection.down &&
            position.hasContentDimensions &&
            position.maxScrollExtent > 0 &&
            box is RenderBox &&
            box.hasSize &&
            box.size.height > 200;
      })
      .take(3)
      .toList();
  for (final state in states) {
    final position = state.position;
    final step = position.viewportDimension * 0.8;
    for (var i = 1; i <= 8; i++) {
      if (!state.mounted) break;
      final target = (step * i).clamp(0.0, position.maxScrollExtent);
      position.jumpTo(target);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      found.addAll(inspector.inspect(tester));
      if (target >= position.maxScrollExtent) break;
    }
    if (state.mounted) position.jumpTo(0);
    await tester.pump();
  }
  return found;
}

Set<String> _appWidgetNames() {
  final names = <String>{};
  final pattern = RegExp(
    r'^(?:final |abstract |base |sealed )*class (\w+)',
    multiLine: true,
  );
  for (final entity in Directory('lib').listSync(recursive: true)) {
    if (entity is! File || !entity.path.endsWith('.dart')) continue;
    if (entity.path.endsWith('.g.dart') ||
        entity.path.endsWith('.freezed.dart')) {
      continue;
    }
    for (final match in pattern.allMatches(entity.readAsStringSync())) {
      names.add(match.group(1)!);
    }
  }
  return names;
}

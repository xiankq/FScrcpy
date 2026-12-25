import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preference_codec.dart';
import 'package:fscrcpy/core/settings/preference_schema.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/glass/glass_material.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';
import 'package:fscrcpy/widgets/overlays.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;

void main() {
  test('各平台默认档位与用户选择独立保存', () {
    expect(platformGlassEffects(TargetPlatform.macOS), GlassEffects.premium);
    expect(platformGlassEffects(TargetPlatform.iOS), GlassEffects.premium);
    expect(platformGlassEffects(TargetPlatform.windows), GlassEffects.off);
    expect(platformGlassEffects(TargetPlatform.linux), GlassEffects.off);
    expect(platformGlassEffects(TargetPlatform.android), GlassEffects.standard);
    expect(PreferenceCodec.decode({}).glassEffects, GlassEffects.automatic);
    for (final mode in GlassEffects.values) {
      final patch = PreferenceChanges(glassEffects: mode);
      final schema = PreferenceSchema(defaults: const {});
      final persisted = schema.merge(
        schema.defaults,
        PreferenceCodec.encodeChanges(patch),
      );
      expect(PreferenceCodec.decode(persisted).glassEffects, mode);
    }
  });

  testWidgets('Windows 默认实体面，用户可以切到标准，辅助偏好优先', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.windows;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    Future<void> show(GlassEffects mode, {bool reduce = false}) =>
        tester.pumpWidget(
          MaterialApp(
            home: GlassPreferences(
              effects: mode,
              reduceTransparency: reduce,
              child: Builder(
                builder: (context) {
                  final quality = GlassMaterial.quality(context);
                  return Text('${quality.name}:${opaqueGlass(context)}');
                },
              ),
            ),
          ),
        );
    await show(GlassEffects.automatic);
    expect(find.text('minimal:true'), findsOneWidget);
    await show(GlassEffects.standard);
    expect(find.text('standard:false'), findsOneWidget);
    await show(GlassEffects.standard, reduce: true);
    expect(find.text('minimal:true'), findsOneWidget);
  });

  // 防回归：标准档的弹层只有 2 点模糊，背景文字透出来和弹层文字叠在一起。
  for (final brightness in Brightness.values) {
    testWidgets('${brightness.name}：承载文字的弹层共用同一种厚磨砂', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final panel = liquid.GlassPopoverController();
      final menu = liquid.GlassMenuController();
      final actions = [GlassMenuAction(label: '动作', onPressed: () {})];
      late BuildContext page;
      final opened = <String, void Function()>{
        '确认框': () =>
            showAppDialog<void>(context: page, content: const Text('确认框')),
        '抽屉': () => showAppModalSheet<void>(
          context: page,
          builder: (_) => const Text('抽屉'),
        ),
        '长按菜单': () => showGlassActionMenu(
          context: page,
          targetRect: const Rect.fromLTWH(20, 200, 200, 40),
          actions: (_) => actions,
        ),
        '锚点菜单': menu.open,
        '面板': panel.open,
      };
      for (final MapEntry(key: name, value: open) in opened.entries) {
        for (final size in [const Size(400, 800), const Size(1000, 800)]) {
          tester.view.physicalSize = size;
          await tester.pumpWidget(
            MaterialApp(
              key: UniqueKey(),
              theme: ConnectTokens.theme(brightness),
              builder: (_, child) => GlassPreferences(
                effects: GlassEffects.standard,
                reduceTransparency: false,
                child: child!,
              ),
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    page = context;
                    return Column(
                      children: [
                        GlassMenuButton.custom(
                          controller: menu,
                          tooltip: '菜单',
                          actions: actions,
                          triggerBuilder: (_, _) => const Text('菜单'),
                        ),
                        GlassAnchoredPanel(
                          controller: panel,
                          width: 200,
                          radius: 20,
                          alignment: liquid.GlassMenuAlignment.topLeft,
                          triggerBuilder: (_, _) => const Text('页面'),
                          contentBuilder: (_, _) => const Text('面板'),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          );
          final expected = GlassMaterial.overlaySettings(page)!;
          expect(expected.blur, greaterThanOrEqualTo(16));
          open();
          await tester.pumpAndSettle();
          final surfaces = tester
              .widgetList<liquid.AdaptiveGlass>(
                find.byType(liquid.AdaptiveGlass),
              )
              .map((surface) => surface.settings);
          expect(surfaces, contains(expected), reason: '$name $size');
        }
      }
    });
  }
}

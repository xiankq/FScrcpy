import 'package:flutter_test/flutter_test.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart' as liquid;
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';

void main() {
  // 防回归：系统为深色、应用选浅色时，菜单文字按系统取成白色，在浅色玻璃上看不见。
  for (final (app, system) in [
    (Brightness.light, Brightness.dark),
    (Brightness.dark, Brightness.light),
  ]) {
    testWidgets('应用${app.name}、系统${system.name}时菜单文字跟随应用', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = system;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      final actions = [
        GlassMenuAction(label: '普通', onPressed: () {}),
        GlassMenuAction(label: '已选', onPressed: () {}, selected: true),
        const GlassMenuAction(label: '禁用', onPressed: null),
        GlassMenuAction(label: '删除', onPressed: () {}, destructive: true),
      ];
      await tester.pumpWidget(
        MaterialApp(
          theme: ConnectTokens.theme(app),
          builder: (context, child) => GlassPreferences(
            effects: GlassEffects.standard,
            reduceTransparency: false,
            child: child!,
          ),
          home: Scaffold(
            body: Column(
              children: [
                GlassMenuButton.custom(
                  tooltip: '菜单',
                  actions: actions,
                  triggerBuilder: (_, toggle) =>
                      TextButton(onPressed: toggle, child: const Text('锚点菜单')),
                ),
                Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showGlassActionMenu(
                      context: context,
                      targetRect: const Rect.fromLTWH(20, 200, 200, 40),
                      actions: (_) => actions,
                    ),
                    child: const Text('长按菜单'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
      final colors = AppColors.of(tester.element(find.text('锚点菜单')));
      // 防回归：开着玻璃时也传实体底色，菜单成了没有边界的纯色块。
      final menu = tester.widget<liquid.GlassMenu>(
        find.byType(liquid.GlassMenu),
      );
      expect(menu.opaqueColor, isNull);
      for (final trigger in ['锚点菜单', '长按菜单']) {
        await tester.tap(find.text(trigger));
        await tester.pumpAndSettle();
        Color? color(String label) =>
            tester.widget<Text>(find.text(label)).style?.color;
        expect(color('普通'), colors.text, reason: trigger);
        expect(color('已选'), colors.text, reason: trigger);
        expect(color('禁用'), colors.disabled, reason: trigger);
        expect(color('删除'), colors.error, reason: trigger);
        await tester.tapAt(const Offset(790, 590));
        await tester.pumpAndSettle();
        expect(find.text('普通'), findsNothing, reason: trigger);
      }
    });
  }
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/empty_illustration.dart';

void main() {
  testWidgets('入场动画播到一半离开页面不报错', (tester) async {
    for (final scene in EmptyScene.values) {
      await tester.pumpWidget(
        MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: EmptyIllustration(icon: Icons.devices, scene: scene),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull, reason: scene.name);
    }
  });

  testWidgets('入场播完后循环有限次并停下', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: const EmptyIllustration(icon: Icons.devices),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}

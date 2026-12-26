import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/widgets/middle_ellipsis_text.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('放不下时省略中间，开头和扩展名都还看得到', (tester) async {
    const name = 'Screenshot_20261226_101530_com.example.app.png';
    Future<String> shown(double width) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: width,
                child: const MiddleEllipsisText(name),
              ),
            ),
          ),
        ),
      );
      return tester.widget<Text>(find.byType(Text)).data!;
    }

    expect(await shown(780), name);
    final short = await shown(300);
    expect(short, startsWith('Screen'));
    expect(short, contains('…'));
    expect(short, endsWith('.app.png'));
    expect(find.bySemanticsLabel(name), findsOneWidget);
  });
}

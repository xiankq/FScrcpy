import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/search_field.dart';

void main() {
  // 焦点留在搜索框时，进入下一页再返回会重新弹出软键盘。
  testWidgets('手机上点搜索框以外的位置后收起键盘', (tester) async {
    final focus = FocusNode();
    final text = TextEditingController();
    addTearDown(focus.dispose);
    addTearDown(text.dispose);
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: Scaffold(
          body: Column(
            children: [
              AppSearchField(controller: text, focusNode: focus),
              const Expanded(child: Text('content')),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byType(TextField));
    await tester.pump();
    expect(focus.hasFocus, isTrue);

    await tester.tap(find.text('content'));
    await tester.pump();

    expect(focus.hasFocus, isFalse);
  });
}

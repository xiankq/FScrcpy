import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/form_controls.dart';

void main() {
  testWidgets('行尾紧凑分段在宽松有界高度（如列表行尾）里保持 36 高并可切换', (tester) async {
    int? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: Center(
          child: SizedBox(
            width: 156,
            child: ConnectSegmentedControl<int>(
              options: const [(0, '系统'), (1, '浅色'), (2, '深色')],
              selected: 1,
              onSelected: (value) => picked = value,
              compact: true,
            ),
          ),
        ),
      ),
    );
    final size = tester.getSize(find.byType(ConnectSegmentedControl<int>));
    expect(size.height, DesignTokens.componentSectionButtonSize);
    await tester.tap(find.text('深色'));
    expect(picked, 2);
  });
}

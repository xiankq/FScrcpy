import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/file_browser.dart';
import 'package:scrcpy_connect/widgets/glass/glass_action_bar.dart';
import 'package:scrcpy_connect/widgets/glass/glass_menu.dart';
import 'package:scrcpy_connect/pages/files/widgets/file_view_menu.dart';

void main() {
  testWidgets('底栏各项在等宽格中居中，包括浮层触发的「视图与排序」', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: Scaffold(
          body: Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              width: 360,
              child: GlassActionBar(
                actions: [
                  GlassActionBarButton(
                    label: '发送',
                    icon: const Icon(Icons.send),
                    onPressed: () {},
                  ),
                  FileViewMenuButton(
                    viewMode: FileViewMode.list,
                    sortKey: FileSortKey.name,
                    ascending: true,
                    onViewModeChanged: (_) {},
                    onSortKeyChanged: (_) {},
                    onAscendingChanged: (_) {},
                  ),
                  GlassMenuButton(
                    tooltip: 'x',
                    label: '更多',
                    icon: const Icon(Icons.more),
                    actions: [GlassMenuAction(label: 'a', onPressed: () {})],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    final bar = tester.getRect(find.byType(GlassActionBar));
    final labels = ['发送', '视图与排序', '更多'];
    final centers = [for (final t in labels) tester.getCenter(find.text(t)).dx];
    final slot = (bar.width - 16) / labels.length;
    for (final (i, center) in centers.indexed) {
      expect(
        center,
        moreOrLessEquals(bar.left + 8 + slot * (i + .5), epsilon: .5),
        reason: labels[i],
      );
    }
  });
}

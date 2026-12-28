import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/files/file_search.dart';
import 'package:fscrcpy/pages/files/search/widgets/file_search_controls.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/form_controls.dart';

void main() {
  testWidgets('搜索范围和类型同排，空间不足时仍可切换范围', (tester) async {
    var entireStorage = false;
    Future<void> showControls(double width) => tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: width,
              child: StatefulBuilder(
                builder: (_, setState) => FileSearchControls(
                  entireStorage: entireStorage,
                  filter: FileCatalogFilter.all,
                  onScopeChanged: (value) =>
                      setState(() => entireStorage = value),
                  onTypeChanged: (_) {},
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await showControls(328);
    final current = find.text('当前及其子目录');
    final internal = find.text('内部储存');
    final type = find.byKey(const ValueKey('file-search-type-field'));
    final group = find.ancestor(
      of: current,
      matching: find.byWidgetPredicate(
        (widget) => widget is ConnectSegmentedControl<bool>,
      ),
    );
    expect(find.descendant(of: group, matching: internal), findsOneWidget);
    expect(tester.getCenter(group).dy, tester.getCenter(type).dy);
    expect(find.text('全部'), findsOneWidget);

    await tester.tap(internal);
    await tester.pump();
    expect(entireStorage, isTrue);
    await tester.tap(current);
    await tester.pumpAndSettle();
    expect(entireStorage, isFalse);

    await showControls(150);
    expect(group, findsNothing);
    expect(
      tester.getTopLeft(type).dy,
      greaterThan(tester.getBottomLeft(current).dy),
    );
    expect(type.hitTestable(), findsOneWidget);

    await showControls(216);
    expect(group, findsNothing);
    expect(tester.getCenter(current).dy, tester.getCenter(type).dy);
    await tester.tap(current);
    await tester.pumpAndSettle();
    expect(internal, findsOneWidget);
    await tester.tap(internal);
    await tester.pumpAndSettle();
    expect(entireStorage, isTrue);
  });

  testWidgets('compact filter shows its value and opens a choice dialog', (
    tester,
  ) async {
    FileCatalogFilter? selected;
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 96,
              child: FileSearchTypeField(
                value: FileCatalogFilter.archives,
                onChanged: (value) => selected = value,
              ),
            ),
          ),
        ),
      ),
    );
    final label = find.text('压缩包');
    expect(
      tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
      isFalse,
    );
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(find.text('选择文件类型'), findsOneWidget);
    expect(find.byType(Dialog), findsOneWidget);
    await tester.tap(find.text('图片'));
    await tester.pumpAndSettle();
    expect(selected, FileCatalogFilter.images);
  });
}

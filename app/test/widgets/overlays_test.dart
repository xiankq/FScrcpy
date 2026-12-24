import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/glass/glass_preferences.dart';
import 'package:fscrcpy/widgets/overlays.dart';

void main() {
  testWidgets('输入弹窗支持大字、键盘提交和取消', (tester) async {
    String? result;
    await tester.pumpWidget(
      _host((context) async {
        result = await askText(context, title: '设备名称', initial: '旧名称');
      }),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), ' 新名称 ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(result, '新名称');
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('取消'));
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('抽屉保留大字滚动、动作结果与遮罩关闭', (tester) async {
    String? result;
    await tester.pumpWidget(
      _host((context) async {
        result = await showAppModalSheet<String>(
          context: context,
          builder: (context) => SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < 20; i++) Text('检查项目 $i'),
                TextButton(
                  onPressed: () => Navigator.pop(context, '完成'),
                  child: const Text('完成'),
                ),
              ],
            ),
          ),
        );
      }),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('完成'));
    await tester.tap(find.text('完成'));
    await tester.pumpAndSettle();
    expect(result, '完成');
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    expect(result, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('抽屉标题栏左侧关闭不返回结果，右侧确认返回草稿', (tester) async {
    String? result = 'untouched';
    await tester.pumpWidget(
      _host((context) async {
        result = await showAppModalSheet<String>(
          context: context,
          builder: (context) => SheetHeader(
            title: '日志筛选',
            confirmLabel: '应用筛选',
            onConfirm: () => Navigator.pop(context, '草稿'),
          ),
        );
      }),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    final close = tester.getCenter(find.bySemanticsLabel('关闭'));
    final title = tester.getCenter(find.text('日志筛选'));
    final confirm = tester.getCenter(find.bySemanticsLabel('应用筛选'));
    expect(close.dx, lessThan(title.dx));
    expect(confirm.dx, greaterThan(title.dx));

    await tester.tap(find.bySemanticsLabel('关闭'));
    await tester.pumpAndSettle();
    expect(result, isNull);

    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('应用筛选'));
    await tester.pumpAndSettle();
    expect(result, '草稿');
    expect(tester.takeException(), isNull);
  });

  testWidgets('文字反馈和 Tooltip 显示提示文字', (tester) async {
    await tester.pumpWidget(
      _host((context) {
        feedback(context, '保存完成');
      }),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    expect(find.text('保存完成'), findsOneWidget);
    await tester.longPress(find.byTooltip('操作说明'));
    await tester.pumpAndSettle();
    expect(find.text('操作说明'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('窄屏键盘和安全区内可编辑、切换辅助偏好并提交', (tester) async {
    final preferences = ValueNotifier(false);
    addTearDown(preferences.dispose);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 24);
    tester.view.padding = const FakeViewPadding(top: 24);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.reset);
    String? result;
    await tester.pumpWidget(
      _host((context) async {
        result = await askText(context, title: '修改被控设备名称', label: '此名称只在本机显示');
      }, preferences: preferences),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '保留输入与焦点');
    final editable = tester.widget<EditableText>(find.byType(EditableText));
    expect(editable.focusNode.hasFocus, isTrue);
    preferences.value = true;
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      '保留输入与焦点',
    );
    expect(editable.focusNode.hasFocus, isTrue);
    await tester.ensureVisible(find.text('保存'));
    await tester.pumpAndSettle();
    final action = tester.getRect(find.text('保存'));
    expect(action.top, greaterThanOrEqualTo(24));
    expect(action.bottom, lessThanOrEqualTo(360));
    await tester.tap(find.text('保存'));
    tester.view.resetViewInsets();
    await tester.pump();
    await tester.pump(alertExitDuration ~/ 2);
    expect(tester.getRect(find.text('保存')), action);
    await tester.pumpAndSettle();
    expect(result, '保留输入与焦点');
    expect(tester.takeException(), isNull);
  });

  testWidgets('分支页面里打开的抽屉推到根导航器，盖住底部导航', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: Scaffold(
          body: Navigator(
            onGenerateRoute: (_) => MaterialPageRoute<void>(
              builder: (context) => TextButton(
                onPressed: () => showAppModalSheet<void>(
                  context: context,
                  builder: (context) => const Text('抽屉内容'),
                ),
                child: const Text('打开'),
              ),
            ),
          ),
          bottomNavigationBar: const SizedBox(height: 80, child: Text('底部导航')),
        ),
      ),
    );
    await tester.tap(find.text('打开'));
    await tester.pumpAndSettle();
    final root = tester.state<NavigatorState>(find.byType(Navigator).first);
    expect(Navigator.of(tester.element(find.text('抽屉内容'))), same(root));
    expect(tester.takeException(), isNull);
  });

  testWidgets('系统减少动态时抽屉直接停在终点，下拉仍可关闭', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _host((context) {
        showAppModalSheet<void>(
          context: context,
          builder: (context) => const SafeArea(
            child: Padding(padding: EdgeInsets.all(24), child: Text('检查范围')),
          ),
        );
      }, reduceMotion: true),
    );
    await tester.tap(find.text('打开'));
    // 打开前先不可见地量一次内容高度；抽屉在随后的帧出现。
    final shown = find.text('检查范围').hitTestable();
    for (var i = 0; i < 5 && shown.evaluate().isEmpty; i++) {
      await tester.pump();
    }
    final initial = tester.getTopLeft(shown);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(shown), initial);
    final drag = await tester.startGesture(tester.getCenter(find.text('检查范围')));
    for (var i = 0; i < 20; i++) {
      await drag.moveBy(const Offset(0, 30));
      await tester.pump(const Duration(milliseconds: 16));
    }
    await drag.up();
    await tester.pumpAndSettle();
    expect(find.text('检查范围'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}

Widget _host(
  void Function(BuildContext) open, {
  ValueNotifier<bool>? preferences,
  bool reduceMotion = false,
}) => MaterialApp(
  theme: ConnectTokens.theme(Brightness.light),
  builder: (context, child) {
    Widget configure(bool reduced) => MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: const TextScaler.linear(2),
        highContrast: reduced,
        disableAnimations: reduced,
        reduceMotion: reduceMotion,
      ),
      child: GlassPreferences(reduceTransparency: reduced, child: child!),
    );
    return preferences == null
        ? configure(false)
        : ValueListenableBuilder<bool>(
            valueListenable: preferences,
            builder: (context, reduced, _) => configure(reduced),
          );
  },
  home: Scaffold(
    body: Builder(
      builder: (context) => Column(
        children: [
          TextButton(onPressed: () => open(context), child: const Text('打开')),
          const Tooltip(message: '操作说明', child: Icon(Icons.info)),
        ],
      ),
    ),
  ),
);

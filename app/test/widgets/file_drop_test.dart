@TestOn('mac-os || windows || linux')
library;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/file_drop.dart';

void main() {
  testWidgets('拖放只交给指针所在的最里层区域，不接收的区域和弹窗后面收不到', (tester) async {
    final dropped = <String, List<String>>{};
    Widget region(String name, {Widget? child, bool enabled = true}) =>
        FileDropRegion(
          label: name,
          onDrop: enabled ? (paths) => dropped[name] = paths : null,
          child: child ?? const SizedBox.expand(),
        );
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: Scaffold(
          body: region(
            '页面',
            child: Column(
              children: [
                SizedBox(height: 100, child: region('已连接的手机')),
                SizedBox(height: 100, child: region('没连接的手机', enabled: false)),
                const Expanded(child: SizedBox.expand()),
              ],
            ),
          ),
        ),
      ),
    );

    Future<Object?> send(String method, double y, [List<String>? paths]) async {
      Object? reply;
      await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'com.fscrcpy.app/desktop_drop',
        const StandardMethodCodec().encodeMethodCall(
          MethodCall(method, {'window': 0, 'x': 40.0, 'y': y, 'paths': ?paths}),
        ),
        (data) => reply = const StandardMethodCodec().decodeEnvelope(data!),
      );
      await tester.pumpAndSettle();
      return reply;
    }

    expect(await send('over', 50), isTrue);
    expect(find.text('已连接的手机'), findsOneWidget);
    await send('drop', 50, ['/a.jpg']);
    expect(dropped, {
      '已连接的手机': ['/a.jpg'],
    });
    expect(find.text('已连接的手机'), findsNothing);

    // 不接收的设备卡交给它外面的页面。
    await send('over', 150);
    expect(find.text('页面'), findsOneWidget);
    await send('leave', 0);
    expect(find.text('页面'), findsNothing);

    showDialog<void>(
      context: tester.element(find.byType(Scaffold)),
      builder: (_) => const AlertDialog(title: Text('确认')),
    ).ignore();
    await tester.pumpAndSettle();
    dropped.clear();
    expect(await send('over', 50), isFalse);
    await send('drop', 50, ['/b.jpg']);
    expect(dropped, isEmpty);
  });
}

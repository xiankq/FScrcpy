import 'dart:async';
import 'dart:io';
import 'dart:ui' show AppExitResponse;

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log.dart';
import 'package:fscrcpy/widgets/app_lifecycle_observer.dart';

Future<DiagnosticLog> _log(WidgetTester tester) async =>
    (await tester.runAsync(() async {
      final directory = await Directory.systemTemp.createTemp('quit-');
      addTearDown(() => directory.delete(recursive: true));
      return DiagnosticLog.open(directory);
    }))!;

void main() {
  // 防回归：桌面「退出」要等全部连接排空才回复系统；排空卡住时点了退出没有任何反应。
  testWidgets('退出时清理超过时限仍退出，并记入诊断', (tester) async {
    final log = await _log(tester);
    final observer = AppLifecycleObserver(
      setVisible: null,
      shutdown: () => Completer<void>().future,
      diagnostics: log,
    );
    AppExitResponse? response;
    unawaited(observer.requestExit().then((value) => response = value));

    await tester.pump(const Duration(seconds: 4));
    expect(response, isNull);
    await tester.pump(const Duration(seconds: 3));
    expect(response, AppExitResponse.exit);
    expect(log.recent.map((e) => e.event), contains('app.quit.timeout'));
  });

  testWidgets('用户在退出前改主意时取消退出，不开始清理', (tester) async {
    var shutdowns = 0;
    final observer = AppLifecycleObserver(
      setVisible: null,
      shutdown: () async => shutdowns++,
      confirmQuit: () async => false,
    );
    expect(await observer.requestExit(), AppExitResponse.cancel);
    expect(shutdowns, 0);
  });

  // 防回归：清理抛错时退出处理也抛错，系统收不到回复，错误也没有记下来。
  testWidgets('退出时清理失败仍退出，并记入诊断', (tester) async {
    final log = await _log(tester);
    final observer = AppLifecycleObserver(
      setVisible: null,
      shutdown: () async => throw StateError('drain failed'),
      diagnostics: log,
    );
    AppExitResponse? response;
    unawaited(observer.requestExit().then((value) => response = value));

    await tester.pump(const Duration(seconds: 2));
    expect(response, AppExitResponse.exit);
    expect(log.recent.map((e) => e.event), contains('app.quit.failed'));
  });
}

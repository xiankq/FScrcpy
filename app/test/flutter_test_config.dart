import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 测试按简体中文界面断言文案：把测试环境的系统语言固定为 zh_CN。
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  void chinese() {
    binding.platformDispatcher.localesTestValue = const [Locale('zh', 'CN')];
    binding.platformDispatcher.localeTestValue = const Locale('zh', 'CN');
    // 没有 BuildContext 的文案（错误说明等）用全局语言，也固定为中文。
    useAppLocale(appChineseLocale);
  }

  chinese();
  setUp(chinese);
  await testMain();
}

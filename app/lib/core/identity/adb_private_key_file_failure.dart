import 'package:fscrcpy/core/settings/app_text.dart';

/// 选中的私钥文件读不出来；[message] 在显示时按界面语言生成。
final class AdbPrivateKeyFileFailure implements Exception {
  const AdbPrivateKeyFileFailure(this.message);
  final AppText message;
}

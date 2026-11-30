import 'package:flutter/services.dart'
    show MissingPluginException, PlatformException;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/platform/models/app_info.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

export 'package:scrcpy_connect/core/platform/models/app_info.dart';

/// 异步读取期间关闭的应用不能接收迟到的安装包信息。
Future<AppInfo> readAppInfo({required bool Function() isClosed}) async {
  void check() {
    if (isClosed()) {
      throw RequestFailure('disposed', l10n.sysPlatformAppSessionClosed);
    }
  }

  check();
  // 读取实际安装包元数据，沿用构建时版本，不在 Rust 或 Dart 另存一份版本号。
  final PackageInfo info;
  try {
    info = await PackageInfo.fromPlatform();
  } on PlatformException catch (error, stack) {
    Error.throwWithStackTrace(
      RequestFailure(
        'application_info_unavailable',
        l10n.sysPlatformAppInfoUnreadable,
        {'platformCode': error.code},
      ),
      stack,
    );
  } on MissingPluginException catch (_, stack) {
    Error.throwWithStackTrace(
      RequestFailure(
        'application_info_unavailable',
        l10n.sysPlatformAppInfoNotProvided,
      ),
      stack,
    );
  }
  check();
  if (info.version.isEmpty) {
    throw RequestFailure(
      'application_info_unavailable',
      l10n.sysPlatformAppVersionMissing,
    );
  }
  return AppInfo(
    appName: info.appName,
    packageName: info.packageName,
    version: info.version,
    buildNumber: info.buildNumber,
  );
}

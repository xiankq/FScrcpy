import 'package:flutter/services.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 主控上要用户自己确认的系统设置页。
enum SystemSettingsPage {
  /// Android：电池优化豁免确认；已豁免但仍「限制后台」时进入应用详情。
  batteryOptimization,

  /// Android：厂商的自启动管理页（目前只有小米／HyperOS）。
  autostart,

  /// 本机的「本地网络」权限：macOS 隐私设置，iOS 应用设置。
  localNetwork,
}

/// 直接打开主控的系统设置页。结果只说明系统是否接受了打开请求，
/// 授权结果由调用方在应用回到前台后重新读取。
final class SystemSettings {
  const SystemSettings({
    required this._request,
    required this._launch,
    required this.operatingSystem,
  });

  final Future<Json> Function(String, Json) _request;
  final Future<bool> Function(Uri) _launch;

  /// 取值同 `Platform.operatingSystem`。
  final String operatingSystem;

  static final _macLocalNetwork = Uri.parse(
    'x-apple.systempreferences:com.apple.preference.security?Privacy_LocalNetwork',
  );

  /// iOS 的 `UIApplication.openSettingsURLString`，进入本应用的设置页。
  static final _iosAppSettings = Uri.parse('app-settings:');

  /// 这台主控能否直接打开 [page]；不能时页面只显示说明，不显示按钮。
  bool canOpen(SystemSettingsPage page) => switch (operatingSystem) {
    'android' => page != .localNetwork,
    'macos' || 'ios' => page == .localNetwork,
    _ => false,
  };

  Future<bool> open(SystemSettingsPage page) async {
    if (!canOpen(page)) return false;
    switch (operatingSystem) {
      case 'android':
        try {
          final result = await _request('settings.open', {'page': page.name});
          return result['opened'] == true;
        } on PlatformException catch (error, stack) {
          Error.throwWithStackTrace(
            RequestFailure(
              error.code,
              error.message ?? l10n.sysSystemSettingsNotOpened,
            ),
            stack,
          );
        }
      case 'macos':
        return _launch(_macLocalNetwork);
      default:
        return _launch(_iosAppSettings);
    }
  }
}

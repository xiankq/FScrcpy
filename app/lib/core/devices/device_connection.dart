import 'dart:async';

import 'package:adb/adb.dart';

/// 一次实际连接及其 SDK 所有者；业务记录 ID 不进入原生连接登记表。
final class DeviceConnection {
  DeviceConnection({
    required this.client,
    required this.device,
    this.releasePlatformResources,
  });
  final AdbClient client;
  final AdbDevice device;

  /// 只使用本次连接核验得到的系统版本，不能沿用旧设备记录的值。
  int? verifiedApiLevel;

  /// 此精确连接借用的平台传输资源，只在 SDK 实际断开成功后释放。
  /// 失败时保留回调与退休记录，后续重试不得重新断开已确认释放的传输。
  final Future<void> Function()? releasePlatformResources;

  /// 这条连接的传输是否已关闭（对端断开或本机已切断）。关闭后经它的远端收尾都不可能成功：
  /// 活动只做本机释放，手机上的残留交给后继连接清理。查询失败时按「未确认关闭」返回 false，
  /// 调用方保留原来的收尾责任。
  Future<bool> transportClosed() async {
    try {
      return (await client.services.connectionFacts(device)).closed;
    } catch (_) {
      return false;
    }
  }
}

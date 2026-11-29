import 'package:scrcpy_connect/core/devices/models/device_record.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 本次实际属性查询的结果；空值表示未知，不以设备记录或连接选择器补齐。
final class DeviceFacts {
  const DeviceFacts({
    this.serial,
    this.bootSerial,
    this.model,
    this.androidVersion,
    this.apiLevel,
    this.guid,
    this.bootId,
  });

  /// 本次 ro.serialno；与 ro.boot.serialno 分别保存，不能跨属性冒充同一身份。
  final String? serial;
  final String? bootSerial;
  final String? model;
  final String? androidVersion;
  final int? apiLevel;
  final String? guid;

  /// 本次开机的内核 boot_id；读不到时为空。只用于识别「连到了运行本应用的这台手机」。
  final String? bootId;

  /// 主控自己也是 Android 时，对方 boot_id 与本机相同即为同一台手机。
  /// 自己远控自己会让转发的按键和触摸回到本窗口再次转发，形成死循环，所以直接拒绝。
  void assertNotHost(String? hostBootId) {
    if (hostBootId != null && bootId != null && hostBootId == bootId) {
      throw RequestFailure('self_device', l10n.sysLinkSelfDevice);
    }
  }

  /// 普通重连拒绝已知冲突；修改配置或重新授权还须核验原记录的真实序列号。
  /// 缺失事实不证明原缓存有效；本方法不更新记录，也不证明主控密钥或 TLS 信任。
  void assertMatches(DeviceRecord record, {bool requireKnownSerial = false}) {
    if (record.serial != null && serial != null && record.serial != serial ||
        record.guid != null && guid != null && record.guid != guid) {
      throw RequestFailure(
        'device_identity_mismatch',
        l10n.sysLinkIdentityMismatch,
      );
    }
    if (requireKnownSerial && (record.serial == null || serial == null)) {
      throw RequestFailure(
        'device_identity_unverified',
        l10n.sysLinkIdentityUnverified,
      );
    }
  }
}

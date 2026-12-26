import 'package:fscrcpy/core/devices/models/device_setup_receipt.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';

/// 附近的一台手机：[service] 是点它时要用的服务，[saved] 是已添加过的记录，
/// [tail] 是序列号末四位，用来在几台新手机之间分辨。
typedef NearbyPhone = ({
  DiscoveredDevice service,
  DeviceSnapshot? saved,
  String? tail,
});

/// 无线调试服务名为 `adb-<序列号>-<随机后缀>`，IP 调试为 `adb-<序列号>`；
/// 同名服务冲突时系统再加 ` (2)`。
final _instance = RegExp(r'^adb-([^-]+)(?:-[^-]+)?(?: \(\d+\))?$');

String? _serial(String instance) => _instance.firstMatch(instance)?.group(1);

/// 同一台手机会同时广播配对、加密连接和 IP 调试几个服务，合成一行并留下最省事的那个：
/// 已添加的直接连接；新手机先用正在等配对码的服务，其次是只需在手机上点允许的 IP 调试。
List<NearbyPhone> nearbyPhones(
  List<DiscoveredDevice> found,
  List<DeviceSnapshot> known,
) {
  final records = {for (final device in known) device.id: device};
  final bySerial = <String, DeviceSnapshot>{
    for (final device in known.reversed) ?device.serial: device,
  };
  final savedByInstance = <String, DeviceSnapshot>{
    for (final item in found)
      if (item.instance.isNotEmpty) item.instance: ?records[item.deviceId],
  };
  final phones = <Object, NearbyPhone>{};
  for (final item in found) {
    final serial = _serial(item.instance);
    final saved =
        records[item.deviceId] ??
        savedByInstance[item.instance] ??
        bySerial[serial];
    final key = saved?.id ?? serial ?? item.endpoint;
    final current = phones[key];
    if (current != null &&
        _rank(current.service, saved) <= _rank(item, saved)) {
      continue;
    }
    phones[key] = (service: item, saved: saved, tail: _tail(serial));
  }
  // 已添加的排在前面：多数时候打开这页是要重新连上它。
  return [
    ...phones.values.where((phone) => phone.saved != null),
    ...phones.values.where((phone) => phone.saved == null),
  ];
}

int _rank(DiscoveredDevice item, DeviceSnapshot? saved) => switch (item.kind) {
  .tls => saved == null ? 2 : 0,
  .tcp => 1,
  .pairing => saved == null ? 0 : 2,
};

String? _tail(String? serial) => serial == null || serial.length <= 4
    ? serial
    : serial.substring(serial.length - 4);

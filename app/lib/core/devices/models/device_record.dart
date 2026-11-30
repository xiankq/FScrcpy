import 'dart:io';

import 'package:fscrcpy/core/settings/app_locale.dart';

/// 产品保存的连接方式；地址不是设备身份。
enum DeviceTransport { tcp, wireless, tls, usb }

final class DeviceRecordsFailure implements Exception {
  const DeviceRecordsFailure(
    this.code,
    this.message, [
    this.details = const {},
  ]);
  final String code;
  final String message;
  final Map<String, Object?> details;
  @override
  String toString() => '$code: $message';
}

const _absent = Object();

/// 用户没有命名时保存的固定占位名。它是存储值，不随界面语言变化；显示时用 [deviceDisplayName]。
const unnamedDeviceName = 'Android 设备';

/// 给用户看的设备名：没有命名时用型号，没有型号时用当前语言的「Android 设备」。
String deviceDisplayName(String? name, String? model) =>
    name == null || name.isEmpty || name == unnamedDeviceName
    ? model ?? l10n.commonAndroidDevice
    : name;

/// 产品设备记录，不包含 Client、原生句柄或私钥材料。
final class DeviceRecord {
  factory DeviceRecord({
    required String id,
    required String name,
    required String address,
    required int port,
    required DeviceTransport transport,
    String status = 'offline',
    String? guid,
    String? serial,
    String? model,
    String? androidVersion,
    int? apiLevel,
    int? battery,
    bool? charging,
    int? batteryUpdatedAt,
    int? lastSeen,
    String? reason,
    bool autoReconnect = false,
    bool observationWanted = true,
  }) {
    recordString(id, 'id', 36);
    if (!validDeviceId(id)) {
      throw DeviceRecordsFailure(
        'invalid_device_id',
        l10n.sysLinkInvalidRecordId,
      );
    }
    final checkedName = validateDeviceName(name);
    final checkedAddress = validateDeviceAddress(
      address,
      allowEmpty: transport != DeviceTransport.tcp,
    );
    recordInteger(port, 'port', 65535);
    if (transport == DeviceTransport.tcp && port == 0) {
      throw DeviceRecordsFailure('invalid_port', l10n.sysLinkTcpPortRange);
    }
    recordString(status, 'status', 32);
    if (!const {
      'offline',
      'connecting',
      'connected',
      'unauthorized',
      'authorizing',
    }.contains(status)) {
      throw DeviceRecordsFailure(
        'invalid_device_state',
        l10n.sysLinkRecordStateInvalid,
      );
    }
    return DeviceRecord._(
      id: id,
      name: checkedName,
      address: checkedAddress,
      port: port,
      transport: transport,
      status: status,
      guid: _nullableText(guid, 'guid', 256),
      serial: _nullableText(serial, 'serial', 256),
      model: _nullableText(model, 'model', 256),
      androidVersion: _nullableText(androidVersion, 'androidVersion', 256),
      apiLevel: _nullableInteger(apiLevel, 'apiLevel', 0xffffffff),
      battery: _nullableInteger(battery, 'battery', 100),
      charging: charging,
      batteryUpdatedAt: _nullableInteger(
        batteryUpdatedAt,
        'batteryUpdatedAt',
        0x7fffffffffffffff,
      ),
      lastSeen: _nullableInteger(lastSeen, 'lastSeen', 0x7fffffffffffffff),
      reason: _nullableText(reason, 'reason', 4096),
      autoReconnect: autoReconnect,
      observationWanted: observationWanted,
    );
  }
  const DeviceRecord._({
    required this.id,
    required this.name,
    required this.address,
    required this.port,
    required this.transport,
    required this.status,
    required this.guid,
    required this.serial,
    required this.model,
    required this.androidVersion,
    required this.apiLevel,
    required this.battery,
    required this.charging,
    required this.batteryUpdatedAt,
    required this.lastSeen,
    required this.reason,
    required this.autoReconnect,
    required this.observationWanted,
  });
  factory DeviceRecord.fromJson(Object? value) {
    final map = recordObject(value);
    final transport = DeviceTransport.values
        .where((v) => v.name == map['transport'])
        .firstOrNull;
    if (transport == null) {
      throw DeviceRecordsFailure(
        'invalid_transport',
        l10n.sysLinkRecordTransportInvalid,
      );
    }
    return DeviceRecord(
      id: recordString(map['id'], 'id', 36),
      name: validateDeviceName(map['name']),
      address: validateDeviceAddress(
        map['address'],
        allowEmpty: transport != DeviceTransport.tcp,
      ),
      port: recordInteger(map['port'], 'port', 65535),
      transport: transport,
      status: recordString(map['status'], 'status', 32),
      guid: _optionalText(map, 'guid', 256),
      serial: _optionalText(map, 'serial', 256),
      model: _optionalText(map, 'model', 256),
      androidVersion: _optionalText(map, 'androidVersion', 256),
      apiLevel: _optionalInteger(map, 'apiLevel', 0xffffffff),
      battery: _optionalInteger(map, 'battery', 100),
      charging: _optionalBoolean(map, 'charging'),
      batteryUpdatedAt: _optionalInteger(
        map,
        'batteryUpdatedAt',
        0x7fffffffffffffff,
      ),
      lastSeen: _optionalInteger(map, 'lastSeen', 0x7fffffffffffffff),
      reason: _reasonCode(_optionalText(map, 'reason', 4096)),
      autoReconnect: _boolean(map, 'autoReconnect', false),
      observationWanted: _boolean(map, 'observationWanted', true),
    );
  }
  final String id, name, address, status;
  final int port;
  final DeviceTransport transport;
  final String? guid, serial, model, androidVersion, reason;
  final int? apiLevel, battery, batteryUpdatedAt, lastSeen;
  final bool? charging;
  final bool autoReconnect, observationWanted;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'address': address,
    'port': port,
    'guid': guid,
    'serial': serial,
    'transport': transport.name,
    'status': status,
    'model': model,
    'androidVersion': androidVersion,
    'apiLevel': apiLevel,
    'battery': battery,
    'charging': charging,
    'batteryUpdatedAt': batteryUpdatedAt,
    'lastSeen': lastSeen,
    'reason': reason,
    'autoReconnect': autoReconnect,
    'observationWanted': observationWanted,
  };

  DeviceRecord copyWith({
    String? name,
    String? address,
    int? port,
    DeviceTransport? transport,
    String? status,
    Object? guid = _absent,
    Object? serial = _absent,
    Object? model = _absent,
    Object? androidVersion = _absent,
    Object? apiLevel = _absent,
    Object? battery = _absent,
    Object? charging = _absent,
    Object? batteryUpdatedAt = _absent,
    Object? lastSeen = _absent,
    Object? reason = _absent,
    bool? autoReconnect,
    bool? observationWanted,
  }) => DeviceRecord(
    id: id,
    name: name ?? this.name,
    address: address ?? this.address,
    port: port ?? this.port,
    transport: transport ?? this.transport,
    status: status ?? this.status,
    guid: identical(guid, _absent)
        ? this.guid
        : _nullableText(guid, 'guid', 256),
    serial: identical(serial, _absent)
        ? this.serial
        : _nullableText(serial, 'serial', 256),
    model: identical(model, _absent)
        ? this.model
        : _nullableText(model, 'model', 256),
    androidVersion: identical(androidVersion, _absent)
        ? this.androidVersion
        : _nullableText(androidVersion, 'androidVersion', 256),
    apiLevel: identical(apiLevel, _absent)
        ? this.apiLevel
        : _nullableInteger(apiLevel, 'apiLevel', 0xffffffff),
    battery: identical(battery, _absent)
        ? this.battery
        : _nullableInteger(battery, 'battery', 100),
    charging: identical(charging, _absent)
        ? this.charging
        : _nullableBoolean(charging, 'charging'),
    batteryUpdatedAt: identical(batteryUpdatedAt, _absent)
        ? this.batteryUpdatedAt
        : _nullableInteger(
            batteryUpdatedAt,
            'batteryUpdatedAt',
            0x7fffffffffffffff,
          ),
    lastSeen: identical(lastSeen, _absent)
        ? this.lastSeen
        : _nullableInteger(lastSeen, 'lastSeen', 0x7fffffffffffffff),
    reason: identical(reason, _absent)
        ? this.reason
        : _nullableText(reason, 'reason', 4096),
    autoReconnect: autoReconnect ?? this.autoReconnect,
    observationWanted: observationWanted ?? this.observationWanted,
  );
}

/// 两条记录是否已被核验为同一台手机：ADB 序列号或无线调试配对 GUID 相同。
/// 名称、型号或地址相同都不算；序列号只在连接核验或从核验过的记录导出时写入。
bool sameVerifiedDevice(DeviceRecord a, DeviceRecord b) =>
    a.id != b.id &&
    ((a.serial ?? '').isNotEmpty && a.serial == b.serial ||
        (a.guid ?? '').isNotEmpty && a.guid == b.guid);

/// 把同一台手机的两条记录合成一条，保留 [keep] 的 ID。
/// [keepIsOlder] 表示 [keep] 在列表中更早：用户起的名称和观察偏好以较早的记录为准。
/// 网络地址以 [keep] 自己的为准，没有时沿用另一条的地址和配对 GUID；USB 连接不需要地址，
/// 合并后用 USB 连接也不会覆盖网络地址，拔线后仍可按网络地址自动重连。
DeviceRecord mergeDeviceRecords(
  DeviceRecord keep,
  DeviceRecord other, {
  required bool keepIsOlder,
}) {
  final older = keepIsOlder ? keep : other;
  final newer = keepIsOlder ? other : keep;
  final endpoint =
      keep.transport != DeviceTransport.usb ||
          other.transport == DeviceTransport.usb
      ? keep
      : other;
  final battery = (other.batteryUpdatedAt ?? -1) > (keep.batteryUpdatedAt ?? -1)
      ? other
      : keep;
  final lastSeen = [keep.lastSeen, other.lastSeen].nonNulls.fold<int?>(
    null,
    (latest, value) => latest == null || value > latest ? value : latest,
  );
  return DeviceRecord(
    id: keep.id,
    name: older.name != unnamedDeviceName ? older.name : newer.name,
    address: endpoint.address,
    port: endpoint.port,
    transport: endpoint.transport,
    guid: endpoint.guid,
    status: keep.status,
    serial: keep.serial ?? other.serial,
    model: keep.model ?? other.model,
    androidVersion: keep.androidVersion ?? other.androidVersion,
    apiLevel: keep.apiLevel ?? other.apiLevel,
    battery: battery.battery,
    charging: battery.charging,
    batteryUpdatedAt: battery.batteryUpdatedAt,
    lastSeen: lastSeen,
    reason: keep.reason,
    autoReconnect: keep.autoReconnect || other.autoReconnect,
    observationWanted: older.observationWanted,
  );
}

bool validDeviceId(String value) => RegExp(
  r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
).hasMatch(value);
bool _control(String value) =>
    value.runes.any((c) => c < 32 || c >= 127 && c <= 159);
String validateDeviceName(Object? value) {
  final name = recordString(value, 'name', 320).trim();
  if (name.isEmpty || name.runes.length > 80 || _control(name)) {
    throw DeviceRecordsFailure('invalid_name', l10n.sysLinkNameLength);
  }
  return name;
}

String validateDeviceAddress(Object? value, {bool allowEmpty = false}) {
  if (value is! String ||
      value.length > 253 ||
      _control(value) ||
      RegExp(r'\s|[/\\\[\]]').hasMatch(value)) {
    throw DeviceRecordsFailure(
      'invalid_address',
      l10n.sysLinkAddressInvalidPortSeparate,
    );
  }
  if (value.isEmpty && !allowEmpty) {
    throw DeviceRecordsFailure('invalid_address', l10n.sysLinkAddressEmpty);
  }
  if (value.contains(':')) {
    final zone = value.split('%');
    if (zone.length > 2 ||
        zone.length == 2 && zone[1].isEmpty ||
        InternetAddress.tryParse(zone.first)?.type !=
            InternetAddressType.IPv6) {
      throw DeviceRecordsFailure('invalid_address', l10n.sysLinkIpv6Invalid);
    }
  }
  return value;
}

Map<String, Object?> recordObject(Object? value) {
  if (value is! Map || value.keys.any((key) => key is! String)) {
    throw DeviceRecordsFailure('invalid_data', l10n.sysLinkRecordNotObject);
  }
  return Map<String, Object?>.from(value);
}

String recordString(Object? value, String key, int limit) {
  if (value is! String ||
      value.isEmpty ||
      value.length > limit ||
      value.contains('\u0000')) {
    throw DeviceRecordsFailure(
      'invalid_data',
      l10n.sysLinkRecordFieldInvalid(key),
    );
  }
  return value;
}

int recordInteger(Object? value, String key, int maximum) {
  if (value is! int || value < 0 || value > maximum) {
    throw DeviceRecordsFailure(
      'invalid_data',
      l10n.sysLinkRecordNumberFieldInvalid(key),
    );
  }
  return value;
}

String? _optionalText(Map<String, Object?> value, String key, int limit) =>
    value[key] == null ? null : recordString(value[key], key, limit);
int? _optionalInteger(Map<String, Object?> value, String key, int limit) =>
    value[key] == null ? null : recordInteger(value[key], key, limit);
bool _boolean(Map<String, Object?> value, String key, bool fallback) {
  if (!value.containsKey(key)) return fallback;
  final result = value[key];
  if (result is! bool) {
    throw DeviceRecordsFailure(
      'invalid_data',
      l10n.sysLinkRecordBoolFieldInvalid(key),
    );
  }
  return result;
}

bool? _optionalBoolean(Map<String, Object?> value, String key) =>
    value[key] == null ? null : _boolean(value, key, false);

String? _nullableText(Object? value, String key, int limit) =>
    value == null ? null : recordString(value, key, limit);
int? _nullableInteger(Object? value, String key, int limit) =>
    value == null ? null : recordInteger(value, key, limit);
bool? _nullableBoolean(Object? value, String key) {
  if (value == null) return null;
  if (value is! bool) {
    throw DeviceRecordsFailure(
      'invalid_data',
      l10n.sysLinkRecordBoolFieldInvalid(key),
    );
  }
  return value;
}

/// 记录里的连接问题只存代码，界面按代码和当前语言生成说明。
/// 旧版本直接存了当时语言的说明或异常文字，读出时统一迁移成通用代码。
String? _reasonCode(String? reason) =>
    reason == null || RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(reason)
    ? reason
    : 'connection_problem';

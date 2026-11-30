import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/devices/device_record_storage.dart';
import 'package:fscrcpy/core/devices/models/device_metadata.dart';

Future<Directory> _directory() async {
  final temporary = await Directory.systemTemp.createTemp('device-merge-');
  final directory = Directory(await temporary.resolveSymbolicLinks());
  addTearDown(() => directory.delete(recursive: true));
  return directory;
}

void main() {
  // 防回归：同一台手机先用 USB、后用无线（或反过来）连过，列表里出现两台设备，
  // 之后「添加设备 → USB」每次都报「多条记录匹配 USB 序列号」。
  test('重新打开时把核验过序列号相同的记录合并为一台，保留较早记录的位置、名称和两种连接方式', () async {
    final directory = await _directory();
    final first = await DeviceRecordStorage.open(directory: directory);
    final usb = await first.add(
      address: '',
      port: 0,
      transport: DeviceTransport.usb,
      serial: 'phone',
    );
    await first.update(
      usb.id,
      (record) => record.copyWith(name: '我的手机', model: 'Pixel 8'),
    );
    final other = await first.add(address: '192.0.2.9', port: 5555);
    final wifi = await first.add(
      address: '192.0.2.1',
      port: 5555,
      serial: 'phone',
    );
    await first.update(
      wifi.id,
      (record) => record.copyWith(autoReconnect: true, lastSeen: 20),
    );

    final reopened = await DeviceRecordStorage.open(directory: directory);

    expect(reopened.mergedOnOpen, [(from: wifi.id, into: usb.id)]);
    expect(reopened.current.devices.map((record) => record.id), [
      usb.id,
      other.id,
    ]);
    final merged = reopened.current.find(usb.id)!;
    expect(merged.name, '我的手机');
    expect(merged.model, 'Pixel 8');
    expect(merged.transport, DeviceTransport.tcp);
    expect(merged.address, '192.0.2.1');
    expect(merged.port, 5555);
    expect(merged.autoReconnect, isTrue);
    expect(merged.lastSeen, 20);
  });

  test('身份未核验或使用不同专属密钥的记录不合并', () async {
    final directory = await _directory();
    final first = await DeviceRecordStorage.open(directory: directory);
    await first.add(address: '192.0.2.1', port: 5555);
    await first.add(address: '192.0.2.1', port: 5555);
    final dedicated = await first.add(
      address: '',
      port: 0,
      transport: DeviceTransport.usb,
      serial: 'phone',
      identityFingerprint: 'a' * 64,
    );
    await first.add(address: '192.0.2.2', port: 5555, serial: 'phone');

    final reopened = await DeviceRecordStorage.open(directory: directory);

    expect(reopened.mergedOnOpen, isEmpty);
    expect(reopened.current.devices, hasLength(4));
    expect(reopened.current.find(dedicated.id), isNotNull);
  });

  test('导入与现有手机序列号或配对 GUID 相同的记录时合并，不新增第二台', () async {
    final directory = await _directory();
    final records = await DeviceRecordStorage.open(directory: directory);
    final usb = await records.add(
      address: '',
      port: 0,
      transport: DeviceTransport.usb,
      serial: 'phone',
    );
    final paired = await records.add(
      address: '192.0.2.5',
      port: 0,
      transport: DeviceTransport.tls,
      guid: 'adb-tablet-guid',
    );

    final result = await records.importMetadata(
      DeviceMetadata.parse({
        'format': 'scrcpy-connect-metadata',
        'version': 1,
        'devices': [
          {
            'name': '旧电脑上的手机',
            'address': '192.0.2.1',
            'port': 5555,
            'transport': 'tcp',
            'serial': 'phone',
            'model': 'Pixel 8',
          },
          {
            'name': '平板',
            'address': '192.0.2.5',
            'port': 0,
            'transport': 'tls',
            'guid': 'adb-tablet-guid',
          },
          {
            'name': '新手机',
            'address': '192.0.2.7',
            'port': 5555,
            'transport': 'tcp',
          },
        ],
        'settings': <String, Object?>{},
      }),
    );

    expect(records.current.devices, hasLength(3));
    expect(result.receipt.deviceIds.take(2), [usb.id, paired.id]);
    final merged = records.current.find(usb.id)!;
    expect(merged.transport, DeviceTransport.tcp);
    expect(merged.address, '192.0.2.1');
    expect(merged.model, 'Pixel 8');
    expect(records.current.find(paired.id)!.name, '平板');
  });
}

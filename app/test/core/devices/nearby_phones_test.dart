import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/devices/models/device_setup_receipt.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/devices/nearby_phones.dart';

void main() {
  DiscoveredDevice service(
    DiscoveredDeviceKind kind,
    String instance,
    int port, {
    String? deviceId,
  }) => DiscoveredDevice(
    kind: kind,
    instance: instance,
    endpoint: (address: '192.168.1.9', port: port),
    deviceId: deviceId,
  );

  test('同一台新手机的几个服务合成一行，正在显示配对码时用配对服务', () {
    final phones = nearbyPhones([
      service(.tls, 'adb-R5CT10ABCDE-x1Yz2W', 40001),
      service(.pairing, 'adb-R5CT10ABCDE-x1Yz2W', 40002),
      service(.tcp, 'adb-R5CT10ABCDE', 5555),
    ], const []);
    expect(phones, hasLength(1));
    expect(phones.single.service.kind, DiscoveredDeviceKind.pairing);
    expect(phones.single.tail, 'BCDE');
    expect(phones.single.saved, isNull);
  });

  test('已添加的手机按记录识别并排在前面，连接用已配对的加密服务', () {
    final phones = nearbyPhones(
      [
        service(.pairing, 'adb-NEWPHONE-aaaaaa', 40010),
        service(.pairing, 'adb-SAVED-bbbbbb', 40011),
        service(.tcp, 'adb-SAVED', 5555),
        service(.tls, 'adb-SAVED-bbbbbb', 40012, deviceId: 'saved'),
      ],
      const [DeviceSnapshot(id: 'saved', name: 'Pixel 8', serial: 'SAVED')],
    );
    expect(phones.map((phone) => phone.saved?.name), ['Pixel 8', null]);
    expect(phones.first.service.kind, DiscoveredDeviceKind.tls);
    expect(phones.first.service.endpoint.port, 40012);
  });

  test('服务名不含序列号时按端点区分，不把两台手机合成一台', () {
    final phones = nearbyPhones([
      service(.tcp, '', 5555),
      service(.tcp, '', 5556),
    ], const []);
    expect(phones, hasLength(2));
    expect(phones.first.tail, isNull);
  });
}

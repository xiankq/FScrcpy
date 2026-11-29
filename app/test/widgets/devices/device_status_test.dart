import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/widgets/devices/device_status.dart';

void main() {
  test('网络连接显示地址和端口，USB 不显示', () {
    DeviceSnapshot device(
      DeviceTransport transport,
      String? address,
      int? port,
    ) => DeviceSnapshot(
      id: 'd',
      transport: transport,
      address: address,
      port: port,
    );
    expect(
      deviceTransportLabel(device(.tcp, '192.168.1.8', 5555)),
      'IP 连接 · 192.168.1.8:5555',
    );
    expect(
      deviceTransportLabel(device(.tls, 'fe80::1', 37000)),
      '无线调试 · [fe80::1]:37000',
    );
    expect(deviceTransportLabel(device(.tcp, null, null)), 'IP 连接');
    expect(deviceTransportLabel(device(.usb, null, null)), 'USB');
  });
}

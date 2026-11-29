import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_connect/core/devices/models/device_facts.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';

void main() {
  test('被控手机与本机 boot_id 相同即连到了自己，拒绝连接', () {
    const facts = DeviceFacts(serial: 'abc', bootId: 'boot-1');
    expect(
      () => facts.assertNotHost('boot-1'),
      throwsA(
        isA<RequestFailure>().having((e) => e.code, 'code', 'self_device'),
      ),
    );
  });

  test('boot_id 不同或任一方读不到时按普通设备连接', () {
    const facts = DeviceFacts(serial: 'abc', bootId: 'boot-1');
    facts.assertNotHost('boot-2');
    facts.assertNotHost(null);
    const DeviceFacts(serial: 'abc').assertNotHost('boot-1');
  });
}

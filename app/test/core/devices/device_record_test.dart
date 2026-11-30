import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/devices/models/device_record.dart';

void main() {
  test('设备记录直接构造与更新共享校验，保留未修改字段并区分明确清空', () {
    final record = DeviceRecord(
      id: '00000000-0000-4000-8000-000000000001',
      name: '  手机  ',
      address: '192.168.1.2',
      port: 5555,
      transport: .tcp,
      battery: 50,
      model: 'model',
      charging: true,
    );
    expect(record.name, '手机');
    final renamed = record.copyWith(name: ' 平板 ', model: null);
    expect(renamed.name, '平板');
    expect(renamed.model, isNull);
    expect(renamed.battery, 50);
    expect(renamed.charging, isTrue);
    expect(record.model, 'model');
    expect(
      () => renamed.copyWith(port: 0),
      throwsA(isA<DeviceRecordsFailure>()),
    );
    expect(
      () => renamed.copyWith(battery: 101),
      throwsA(isA<DeviceRecordsFailure>()),
    );
    expect(
      () => renamed.copyWith(status: 'unknown'),
      throwsA(isA<DeviceRecordsFailure>()),
    );
    expect(DeviceRecord.fromJson(renamed.toJson()).toJson(), renamed.toJson());
  });

  test('设备记录的连接问题只存代码；旧版本存下的说明文字读出时迁移成代码', () {
    Map<String, Object?> saved(String? reason) => {
      'id': '00000000-0000-4000-8000-000000000001',
      'name': '手机',
      'address': '192.168.1.2',
      'port': 5555,
      'transport': 'tcp',
      'status': 'offline',
      'reason': ?reason,
    };
    // 旧版本把当时语言的说明或异常文字直接写进记录，切换语言后会原样留下。
    expect(
      DeviceRecord.fromJson(saved('无法连接到手机：Connection refused')).reason,
      'connection_problem',
    );
    expect(
      DeviceRecord.fromJson(saved('SocketException: timed out')).reason,
      'connection_problem',
    );
    expect(
      DeviceRecord.fromJson(saved('health_response_timeout')).reason,
      'health_response_timeout',
    );
    expect(DeviceRecord.fromJson(saved(null)).reason, isNull);
  });
}

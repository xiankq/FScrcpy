import 'package:adb/adb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/devices/device_health_service.dart';

void main() {
  // 防回归：断网期间旧连接的退休清理一直失败，健康检查每 2 秒重试一次并报告同一失败，
  // 整个断网期间诊断里刷满 health.check.failed。
  testWidgets('退休清理失败后按退避重试，不在每个检查周期重复报告', (tester) async {
    final connection = DeviceConnection(
      client: _ClosedLink(),
      device: const AdbDevice(id: 'link', serial: 'phone', state: 'device'),
    );
    var now = Duration.zero;
    var current = true, cleaned = false;
    var retires = 0, failures = 0;
    final health = DeviceHealthService(
      current: (_) => current ? connection : null,
      retire: (_, _, {required reason}) async {
        retires++;
        // 退休即撤销准入；之后只剩清理重试。
        current = false;
        if (!cleaned) throw StateError('旧连接清理未完成');
      },
      onError: (_, _) => failures++,
      elapsed: () => now,
    );
    Future<void> advanceTo(int seconds) async {
      while (now < Duration(seconds: seconds)) {
        now += const Duration(seconds: 1);
        await tester.pump(const Duration(seconds: 1));
      }
    }

    health.start('phone', connection);
    await advanceTo(2);
    expect(retires, 1);

    // 退避 4、8、16、32 秒：一分钟内只再重试 3 次，而不是每 2 秒一次。
    await advanceTo(61);
    expect(retires, 4);
    expect(failures, retires);

    // 退避上限与自动重连一致（64 秒），之后每 64 秒重试一次。
    await advanceTo(661);
    expect(retires, 14);
    expect(failures, retires);

    // 清理完成后不再检查这条连接。
    cleaned = true;
    await advanceTo(661 + 64);
    expect(retires, 15);
    await advanceTo(661 + 200);
    expect(retires, 15);
    expect(failures, 14);
  });
}

/// 只在 ADB 边界替换：本机传输已关闭。
final class _ClosedLink implements AdbClient {
  _ClosedLink() {
    services = AdbServices(() => _Facts(), (device) async => device, () {});
  }
  @override
  late final AdbServices services;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应调用：${invocation.memberName}');
}

final class _Facts implements NativeAdbApi {
  @override
  Future<AdbConnectionFacts> connectionFacts(String id) async =>
      const AdbConnectionFacts(
        officialServer: false,
        closed: true,
        features: [],
        connectionId: 'physical',
      );

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应调用原生命令：${invocation.memberName}');
}

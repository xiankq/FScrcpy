import 'dart:async';

import 'package:adb/adb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/devices/device_connection_pool.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';

void main() {
  // 防回归：Wi-Fi 断开后健康监测退休旧连接，画面、伴生等清理还要经由这条收不到回复的链路，
  // 一直失败或卡住；旧连接排在设备队列最前，之后的重连和「断开」都跟着失败或卡住。
  test('健康退休先切断本机传输，清理按已关闭链路收尾后释放连接', () async {
    final link = _Link();
    final pool = DeviceConnectionPool(
      stopActivities: (_, connection) async {
        // 真实清理在链路未关闭时要等手机回复；这里没有回复，只有链路已关闭才能收尾。
        if (!link.closed) throw StateError('手机没有回复');
      },
    );
    final connection = await _admit(pool, link);

    await pool.release('phone', connection, abortTransport: true);

    expect(link.events, ['abort', 'disconnect']);
    expect(pool.current('phone'), isNull);
  });

  testWidgets('旧连接清理超过期限时先切断传输再等一次，仍未收尾就报告未释放，不再无限等待', (tester) async {
    {
      final link = _Link();
      final stopping = Completer<void>();
      final pool = DeviceConnectionPool(
        cleanupTimeout: const Duration(seconds: 15),
        stopActivities: (_, _) => stopping.future,
      );
      _admit(pool, link);
      await tester.pump();

      Object? failure;
      var done = false;
      pool
          .disconnect('phone')
          .then<void>(
            (_) => done = true,
            onError: (Object error) => failure = error,
          );
      await tester.pump(const Duration(seconds: 14));
      expect(done, isFalse);
      expect(failure, isNull);
      await tester.pump(const Duration(seconds: 1));
      expect(link.events, ['abort']);
      await tester.pump(const Duration(seconds: 15));
      expect(
        failure,
        isA<RequestFailure>().having(
          (e) => e.code,
          'code',
          'connection_cleanup_unconfirmed',
        ),
      );

      // 原清理稍后完成：下一次断开沿用同一次清理，不重复停止活动，并完成回收。
      stopping.complete();
      pool.disconnect('phone').then<void>((_) => done = true);
      await tester.pump();
      expect(done, isTrue);
      expect(link.events, ['abort', 'disconnect']);
      expect(pool.current('phone'), isNull);
    }
  });
}

Future<DeviceConnection> _admit(DeviceConnectionPool pool, _Link link) =>
    pool.replace(
      'phone',
      open: (_) async => DeviceConnection(
        client: link,
        device: const AdbDevice(id: 'link', serial: 'phone', state: 'device'),
      ),
      verify: (_, _) async {},
    );

/// 只在 ADB 边界替换：记录本机传输的切断与断开顺序。
final class _Link implements AdbClient {
  _Link() {
    services = AdbServices(
      () => _Native(this),
      (device) async => device,
      () {},
    );
  }
  @override
  late final AdbServices services;
  final events = <String>[];
  bool closed = false;

  @override
  Future<void> disconnect(AdbDevice device) async {
    closed = true;
    events.add('disconnect');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应调用：${invocation.memberName}');
}

final class _Native implements NativeAdbApi {
  _Native(this.link);
  final _Link link;
  @override
  Future<void> abortConnection(String id) async {
    link.closed = true;
    link.events.add('abort');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应调用：${invocation.memberName}');
}

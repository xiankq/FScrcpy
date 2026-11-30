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

  // 防回归：Wi-Fi 断开时图库缩略图任务的远端取消经已关闭的链路发出，收尾失败被当作旧连接责任，
  // 每次重连都先排空它、在拨号前失败，设备一直「等待重连」。
  test('旧连接的活动因链路已关闭收尾失败时记为残留，下次连接照常拨号', () async {
    final link = _Link();
    final residue = <(String, Object)>[];
    final pool = DeviceConnectionPool(
      stopActivities: (_, _) async {
        if (link.closed) {
          throw const RequestFailure('media_cleanup_unknown', '手机没有确认缩略图任务退出。');
        }
      },
      onResidueLeft: (id, error) => residue.add((id, error)),
    );
    final connection = await _admit(pool, link);

    await pool.release('phone', connection, abortTransport: true);

    expect(link.events, ['abort', 'disconnect']);
    expect(residue.single.$1, 'phone');
    expect(
      residue.single.$2,
      isA<RequestFailure>().having(
        (e) => e.code,
        'code',
        'media_cleanup_unknown',
      ),
    );
    final next = _Link();
    final reconnected = await _admit(pool, next);
    expect(pool.current('phone'), same(reconnected));
  });

  test('链路仍开着时活动收尾失败，保留旧连接责任，不拨号也不断开', () async {
    final link = _Link();
    var failing = true;
    final residue = <Object>[];
    final pool = DeviceConnectionPool(
      stopActivities: (_, _) async {
        if (failing) throw const RequestFailure('io_error', '手机拒绝了清理。');
      },
      onResidueLeft: (_, error) => residue.add(error),
    );
    await _admit(pool, link);
    var dialled = 0;
    await expectLater(
      pool.replace(
        'phone',
        open: (_) async {
          dialled++;
          return DeviceConnection(
            client: _Link(),
            device: const AdbDevice(
              id: 'next',
              serial: 'phone',
              state: 'device',
            ),
          );
        },
        verify: (_, _) async {},
      ),
      throwsA(isA<RequestFailure>()),
    );
    expect(dialled, 0);
    expect(link.events, isEmpty);
    expect(residue, isEmpty);
    failing = false;
    await pool.disconnect('phone');
    expect(link.events, ['disconnect']);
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
  Future<AdbConnectionFacts> connectionFacts(String id) async =>
      AdbConnectionFacts(
        officialServer: false,
        closed: link.closed,
        features: const [],
      );

  @override
  Future<void> abortConnection(String id) async {
    link.closed = true;
    link.events.add('abort');
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应调用：${invocation.memberName}');
}

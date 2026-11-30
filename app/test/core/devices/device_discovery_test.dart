import 'dart:async';
import 'dart:io';

import 'package:adb/adb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/devices/device_discovery.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:multicast_dns/multicast_dns.dart';

void main() {
  // 防回归：附近设备页、扫码配对轮询和后台自动重连共用一个扫描器，新一轮扫描会撤销正在进行的那一轮，
  // 附近设备页随机显示「搜索失败」，扫码页打开期间自动重连每次都以「已取消」失败。
  test('同时发起的搜索共享同一轮结果，一方取消不影响另一方', () async {
    final network = _Network();
    final discovery = DeviceDiscovery(
      listenAddresses: [InternetAddress.anyIPv4],
      clientFactory: (_) => _Client(network),
    );
    addTearDown(discovery.close);

    final page = discovery.scan();
    final reconnect = discovery.scan();
    final leaving = AdbCancellation();
    final qr = discovery.scan(cancellation: leaving);
    await Future<void>.delayed(Duration.zero);
    leaving.cancel();
    await expectLater(
      qr,
      throwsA(isA<RequestFailure>().having((e) => e.code, 'code', 'cancelled')),
    );
    network.answer();

    expect(await page, isEmpty);
    expect(await reconnect, isEmpty);
    expect(network.started, 1);
  });

  test('所有调用方都取消后结束这一轮，下一次搜索重新查询', () async {
    final network = _Network();
    final discovery = DeviceDiscovery(
      listenAddresses: [InternetAddress.anyIPv4],
      clientFactory: (_) => _Client(network),
    );
    addTearDown(discovery.close);
    final stop = AdbCancellation();
    final first = discovery.scan(cancellation: stop);
    await Future<void>.delayed(Duration.zero);
    stop.cancel();
    await expectLater(first, throwsA(isA<RequestFailure>()));

    final next = discovery.scan();
    await Future<void>.delayed(Duration.zero);
    network.answer();
    expect(await next, isEmpty);
    expect(network.started, 2);
  });
}

final class _Network {
  var started = 0;
  final _answers = Completer<void>();
  void answer() {
    if (!_answers.isCompleted) _answers.complete();
  }
}

final class _Client implements MDnsClient {
  _Client(this.network);
  final _Network network;

  @override
  Future<void> start({
    InternetAddress? listenAddress,
    NetworkInterfacesFactory? interfacesFactory,
    int mDnsPort = 5353,
    InternetAddress? mDnsAddress,
    Function? onError,
  }) async => network.started++;

  @override
  Stream<T> lookup<T extends ResourceRecord>(
    ResourceRecordQuery query, {
    Duration timeout = const Duration(seconds: 5),
  }) {
    // 与真实客户端一样：取消订阅立即返回，回答到达时结束本次查询。
    final controller = StreamController<T>();
    unawaited(network._answers.future.then((_) => controller.close()));
    return controller.stream;
  }

  @override
  void stop() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

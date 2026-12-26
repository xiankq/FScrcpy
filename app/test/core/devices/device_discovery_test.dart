import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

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
      listInterfaces: () async => [_wifi],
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
      listInterfaces: () async => [_wifi],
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

  test('IPv4 查询发到每张网卡，隧道组播失败时仍返回其他网卡的地址', () async {
    const service = '_adb-tls-connect._tcp.local';
    const instance = 'adb-phone.$service';
    const hostname = 'phone.local';
    final until = DateTime.now()
        .add(const Duration(minutes: 1))
        .millisecondsSinceEpoch;
    List<ResourceRecord> records(String address) => [
      PtrResourceRecord(service, until, domainName: instance),
      SrvResourceRecord(
        instance,
        until,
        target: hostname,
        port: 36899,
        priority: 0,
        weight: 0,
      ),
      IPAddressResourceRecord(
        hostname,
        until,
        address: InternetAddress(address),
      ),
    ];
    final network = _Network({
      'wifi': records('192.0.2.2'),
      'ethernet': records('198.51.100.2'),
      'virtual': records('203.0.113.2'),
    });
    final discovery = DeviceDiscovery(
      listInterfaces: () async => [
        _wifi,
        _Interface('ethernet', 2, '198.51.100.1'),
        _Interface('virtual', 3, '203.0.113.1'),
        _Interface('vpn', 4, '203.0.113.129'),
      ],
      clientFactory: (bind) => _Client(network, bind: bind),
      socketFactory: (
        _,
        _, {
        reuseAddress = true,
        reusePort = true,
        ttl = 1,
      }) async => _Socket(network.selectedAddresses),
    );
    addTearDown(discovery.close);

    final found = await discovery.scan();

    expect(
      network.selectedAddresses,
      unorderedEquals([
        '192.0.2.1',
        '198.51.100.1',
        '203.0.113.1',
        '203.0.113.129',
      ]),
    );
    expect(network.requests, isNot(contains(ResourceRecordType.addressIPv6)));
    expect(found.map((endpoint) => (endpoint.address, endpoint.port)), [
      ('192.0.2.2', 36899),
      ('198.51.100.2', 36899),
      ('203.0.113.2', 36899),
    ]);
  });

  test('主控是 Android 手机时不列出它自己', () async {
    const service = '_adb._tcp.local';
    final until = DateTime.now()
        .add(const Duration(minutes: 1))
        .millisecondsSinceEpoch;
    final network = _Network({
      'wifi': [
        for (final (name, address) in [
          ('self', '192.0.2.1'),
          ('other', '192.0.2.2'),
        ]) ...[
          PtrResourceRecord(service, until, domainName: 'adb-$name.$service'),
          SrvResourceRecord(
            'adb-$name.$service',
            until,
            target: '$name.local',
            port: 5555,
            priority: 0,
            weight: 0,
          ),
          IPAddressResourceRecord(
            '$name.local',
            until,
            address: InternetAddress(address),
          ),
        ],
      ],
    });
    final discovery = DeviceDiscovery(
      listInterfaces: () async => [_wifi],
      clientFactory: (_) => _Client(network),
      hostIsAndroid: true,
    );
    addTearDown(discovery.close);

    final found = await discovery.scan();

    expect(found.map((endpoint) => endpoint.address), ['192.0.2.2']);
  });
}

final _wifi = _Interface('wifi', 1, '192.0.2.1');

final class _Network {
  _Network([this.records = const {}]);

  final Map<String, List<ResourceRecord>> records;
  final selectedAddresses = <String>[];
  final requests = <int>[];
  var started = 0;
  final _answers = Completer<void>();
  void answer() {
    if (!_answers.isCompleted) _answers.complete();
  }
}

final class _Client implements MDnsClient {
  _Client(this.network, {this.bind});
  final _Network network;
  final RawDatagramSocketFactory? bind;
  late final String _interfaceName;

  @override
  Future<void> start({
    InternetAddress? listenAddress,
    NetworkInterfacesFactory? interfacesFactory,
    int mDnsPort = 5353,
    InternetAddress? mDnsAddress,
    Function? onError,
  }) async {
    if (bind case final bind?) {
      await bind(listenAddress!, mDnsPort);
    }
    _interfaceName = (await interfacesFactory!(listenAddress!.type))
        .single
        .name;
    network.started++;
  }

  @override
  Stream<T> lookup<T extends ResourceRecord>(
    ResourceRecordQuery query, {
    Duration timeout = const Duration(seconds: 5),
  }) {
    if (network.records[_interfaceName] case final records?) {
      network.requests.add(query.resourceRecordType);
      return Stream.fromIterable(
        records.whereType<T>().where(
          (record) =>
              record.resourceRecordType == query.resourceRecordType &&
              record.name == query.fullyQualifiedName,
        ),
      );
    }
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

final class _Interface implements NetworkInterface {
  _Interface(this.name, this.index, String address)
    : addresses = [_InterfaceAddress(address)];

  @override
  final String name;
  @override
  final int index;
  @override
  final List<InterfaceAddress> addresses;
}

final class _InterfaceAddress implements InterfaceAddress {
  _InterfaceAddress(this.address)
    : rawAddress = InternetAddress(address).rawAddress;

  @override
  final String address;
  @override
  final Uint8List rawAddress;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _Socket implements RawDatagramSocket {
  _Socket(this.selectedAddresses);

  final List<String> selectedAddresses;

  @override
  void setRawOption(RawSocketOption option) {
    expect(option.level, RawSocketOption.levelIPv4);
    expect(option.option, RawSocketOption.IPv4MulticastInterface);
    final address = InternetAddress.fromRawAddress(option.value).address;
    selectedAddresses.add(address);
    if (address == '203.0.113.129') throw const OSError('组播不可用');
  }

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

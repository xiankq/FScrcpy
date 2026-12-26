import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:adb/adb.dart';
import 'package:multicast_dns/multicast_dns.dart';
import 'package:fscrcpy/core/devices/models/adb_discovery_endpoint.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

/// 有界发现、候选有效期和 socket 的唯一所有者；不写设备记录或授予信任。
/// 每轮使用新客户端，避免库的缓存命中阻止刷新发送实际查询。
final class DeviceDiscovery {
  DeviceDiscovery({
    this.timeout = const Duration(seconds: 3),
    this.maxServices = 128,
    this.maxEndpoints = 256,
    this.maxConcurrentResolutions = 8,
    MDnsClient Function(RawDatagramSocketFactory)? clientFactory,
    RawDatagramSocketFactory? socketFactory,
    DateTime Function()? now,
    Future<List<NetworkInterface>> Function()? listInterfaces,
    bool? hostIsAndroid,
  }) : _hostIsAndroid = hostIsAndroid ?? Platform.isAndroid,
       _clientFactory = clientFactory ?? _defaultClient,
       _socketFactory = socketFactory ?? RawDatagramSocket.bind,
       _now = now ?? DateTime.now,
       _listInterfaces = listInterfaces ?? _ipv4Interfaces {
    if (timeout <= Duration.zero ||
        timeout > const Duration(minutes: 1) ||
        maxServices < 1 ||
        maxServices > 1024 ||
        maxEndpoints < 1 ||
        maxEndpoints > 4096 ||
        maxConcurrentResolutions < 1 ||
        maxConcurrentResolutions > 32) {
      throw ArgumentError('发现期限和容量必须有效且有界。');
    }
  }

  final Duration timeout;
  final int maxServices, maxEndpoints, maxConcurrentResolutions;
  final bool _hostIsAndroid;
  final MDnsClient Function(RawDatagramSocketFactory) _clientFactory;
  final RawDatagramSocketFactory _socketFactory;
  final DateTime Function() _now;
  final Future<List<NetworkInterface>> Function() _listInterfaces;
  final _operations = <_DiscoveryScan>{};
  final _endpoints = <String, AdbDiscoveryEndpoint>{};
  Future<void> _tail = Future.value();
  Future<void>? _closing;
  final _rounds = <String?, _SharedRound>{};
  bool _closed = false;
  int _generation = 0;

  static MDnsClient _defaultClient(RawDatagramSocketFactory sockets) =>
      MDnsClient(rawDatagramSocketFactory: sockets);

  static Future<List<NetworkInterface>> _ipv4Interfaces() =>
      NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLinkLocal: true,
      );

  /// 只允许 GUID 本身或 mDNS 的数字冲突别名；名称前缀不构成身份。
  static bool matchesGuid(String instance, String guid) =>
      guid.isNotEmpty &&
      (instance == guid ||
          RegExp('^${RegExp.escape(guid)} \\([0-9]+\\)\$').hasMatch(instance));

  /// 附近设备页、扫码配对和自动重连可能同时搜索：同一目标的并发请求加入正在进行的一轮，
  /// 共享结果，不互相撤销。一方取消只结束它自己的等待；所有调用方都取消后这一轮才停止。
  /// 不同目标的轮次排队执行。取消或失败不发布残缺扫描；仍有效的旧候选可继续被精确核验。
  Future<List<AdbDiscoveryEndpoint>> scan({
    AdbCancellation? cancellation,
    String? pairingInstance,
  }) {
    if (_closed) {
      return Future.error(
        RequestFailure('disposed', l10n.sysDeviceDiscoveryOwnerClosed),
      );
    }
    if (pairingInstance != null &&
        (pairingInstance.isEmpty ||
            pairingInstance.length > 255 ||
            pairingInstance.contains(RegExp(r'[\r\n\x00]')))) {
      return Future.error(
        RequestFailure('invalid_argument', l10n.sysDevicePairingServiceInvalid),
      );
    }
    if (cancellation?.isCancelled == true) {
      return Future.error(
        RequestFailure('cancelled', l10n.sysDeviceDiscoveryCancelled),
      );
    }
    var round = _rounds[pairingInstance];
    if (round == null || round.operation.stopped) {
      final operation = _DiscoveryScan();
      _operations.add(operation);
      final result = _tail.then((_) => _run(operation, pairingInstance));
      _tail = result.then<void>((_) {}, onError: (Object _, StackTrace _) {});
      final created = round = _SharedRound(operation, result);
      _rounds[pairingInstance] = created;
      unawaited(
        result
            .then<void>((_) {}, onError: (Object _, StackTrace _) {})
            .whenComplete(() {
              if (identical(_rounds[pairingInstance], created)) {
                _rounds.remove(pairingInstance);
              }
            }),
      );
    }
    final shared = round;
    shared.waiting++;
    final caller = Completer<List<AdbDiscoveryEndpoint>>();
    var left = false;
    void leave({required bool cancelled}) {
      if (left) return;
      left = true;
      if (--shared.waiting == 0 && cancelled) {
        shared.operation.stop(
          RequestFailure('cancelled', l10n.sysDeviceDiscoveryCancelled),
        );
      }
    }

    final unregister = cancellation?.onCancel(() {
      if (caller.isCompleted) return;
      leave(cancelled: true);
      caller.completeError(
        RequestFailure('cancelled', l10n.sysDeviceDiscoveryCancelled),
      );
    });
    shared.result.then<void>(
      (found) {
        leave(cancelled: false);
        if (!caller.isCompleted) caller.complete(found);
      },
      onError: (Object error, StackTrace stack) {
        leave(cancelled: false);
        if (!caller.isCompleted) caller.completeError(error, stack);
      },
    );
    return caller.future.whenComplete(() => unregister?.call());
  }

  bool isCurrent(AdbDiscoveryEndpoint endpoint) {
    if (_closed) return false;
    _expire();
    return _endpoints[endpoint.key]?.generation == endpoint.generation;
  }

  void _expire() =>
      _endpoints.removeWhere((_, item) => !item.validUntil.isAfter(_now()));

  Future<List<AdbDiscoveryEndpoint>> _run(
    _DiscoveryScan operation,
    String? pairingInstance,
  ) async {
    Timer? deadline;
    var cleanupAttempted = false;
    try {
      operation.check();
      for (final old in _operations.toList()) {
        if (!identical(old, operation) && old.finished) await _cleanup(old);
      }
      operation.check();
      deadline = Timer(timeout, operation.endWindow);
      final interfaces = await _listInterfaces();
      operation.check();
      if (interfaces.isEmpty) return const [];
      await Future.wait([
        for (final interface in interfaces)
          () async {
            final client = _clientFactory((
              host,
              port, {
              bool reuseAddress = true,
              bool reusePort = true,
              int ttl = 1,
            }) async {
              final socket = await _socketFactory(
                host,
                port,
                reuseAddress: reuseAddress,
                reusePort: reusePort,
                ttl: ttl,
              );
              // 即使 start 尚未交付或随后抛错，也必须拥有已经创建的 socket。
              operation.sockets.add(socket);
              // 绑定 0.0.0.0 可接收组播。发送时仍需指定网卡，避免所有查询走默认路由。
              socket.setRawOption(
                RawSocketOption(
                  RawSocketOption.levelIPv4,
                  RawSocketOption.IPv4MulticastInterface,
                  interface.addresses.first.rawAddress,
                ),
              );
              return socket;
            });
            operation.clients.add(client);
            try {
              await client.start(
                listenAddress: InternetAddress.anyIPv4,
                interfacesFactory: (_) async => [interface],
                onError: (Object error) {
                  if (!operation.recordSocketError(client, error)) {
                    operation.stop(error);
                  }
                },
              );
            } catch (error) {
              // 只提供 IP 路由的隧道可能不支持组播，其他网卡继续发现。
              if (!operation.recordSocketError(client, error)) rethrow;
            }
          }(),
      ]);
      operation.check();
      if (operation.windowEnded) {
        throw RequestFailure('timeout', l10n.sysDeviceDiscoveryStartTimeout);
      }
      final queue = Queue<Future<void> Function()>();
      final running = <Future<void>>{};
      final services = <String>{};
      final queried = <(MDnsClient, String)>{};
      final found = <String, AdbDiscoveryEndpoint>{};
      final removed = <String>{};
      final removedEndpoints = <String>{};

      void pump() {
        while (!operation.stopped &&
            !operation.windowEnded &&
            queue.isNotEmpty &&
            running.length < maxConcurrentResolutions) {
          late Future<void> work;
          work = queue
              .removeFirst()()
              .catchError((Object error, StackTrace stack) {
                operation.stop(error);
              })
              .whenComplete(() {
                running.remove(work);
                pump();
              });
          running.add(work);
        }
      }

      void pointer(
        MDnsClient client,
        AdbDiscoveryKind kind,
        String suffix,
        PtrResourceRecord record,
      ) {
        final fullname = _canonical(record.domainName);
        if (!fullname.toLowerCase().endsWith('.$suffix')) return;
        final instance = fullname.substring(
          0,
          fullname.length - suffix.length - 1,
        );
        if (fullname.length > 255 ||
            instance.isEmpty ||
            fullname.contains(RegExp(r'[\r\n\x00]'))) {
          return;
        }
        if (pairingInstance != null && instance != pairingInstance) return;
        if (record.validUntil <= _now().millisecondsSinceEpoch) {
          removed.add(fullname);
          return;
        }
        if (!services.contains(fullname) && services.length >= maxServices) {
          throw RequestFailure(
            'discovery_limit',
            l10n.sysDeviceDiscoveryServiceLimit,
          );
        }
        services.add(fullname);
        if (!queried.add((client, fullname))) return;
        queue.add(
          () => _resolve(
            operation,
            client,
            kind,
            fullname,
            instance,
            record.validUntil,
            found,
            removed,
            removedEndpoints,
          ),
        );
        pump();
      }

      await Future.wait([
        for (final client in operation.clients)
          for (final (kind, suffix) in _services)
            if (pairingInstance == null || kind == AdbDiscoveryKind.pairing)
              _query<PtrResourceRecord>(
                operation,
                client,
                ResourceRecordQuery.serverPointer(suffix),
                (record) => pointer(client, kind, suffix, record),
              ),
      ]);
      while (running.isNotEmpty) {
        await Future.wait(running.toList());
      }
      operation.check();
      if (operation.clients.every(operation.socketErrors.containsKey)) {
        throw RequestFailure(
          'discovery_unavailable',
          l10n.sysDeviceDiscoveryOpenFailed(
            '${operation.socketErrors.values.first}',
          ),
        );
      }
      cleanupAttempted = true;
      await _cleanup(operation);
      operation.check();
      if (_closed) {
        throw RequestFailure('cancelled', l10n.sysDeviceDiscoveryEnded);
      }
      _expire();
      // 一轮完整服务解析替换该服务的旧地址；无回答只能由 TTL 失效，不能假定离线。
      final resolved = found.values.map((item) => item.serviceName).toSet();
      final retained = Map.of(_endpoints)
        ..removeWhere(
          (key, item) =>
              removed.contains(item.serviceName) ||
              removedEndpoints.contains(key) ||
              resolved.contains(item.serviceName) && !found.containsKey(key),
        );
      for (final entry in found.entries) {
        final item = entry.value;
        if (removed.contains(item.serviceName) ||
            !item.validUntil.isAfter(_now())) {
          continue;
        }
        final previous = retained[entry.key];
        retained[entry.key] = AdbDiscoveryEndpoint(
          kind: item.kind,
          serviceName: item.serviceName,
          instance: item.instance,
          hostname: item.hostname,
          address: item.address,
          port: item.port,
          validUntil: item.validUntil,
          generation: previous?.generation ?? ++_generation,
        );
      }
      if (retained.length > maxEndpoints) {
        throw RequestFailure(
          'discovery_limit',
          l10n.sysDeviceDiscoveryCacheLimit,
        );
      }
      _endpoints
        ..clear()
        ..addAll(retained);
      // 主控自己也是 Android 且开着无线调试时会搜到本机；连接本机一定被拒绝，不列出来。
      final own = {
        if (_hostIsAndroid)
          for (final interface in interfaces)
            for (final address in interface.addresses) address.address,
      };
      return List.unmodifiable(
        _endpoints.values
            .where((item) => !own.contains(item.address))
            .where(
              (item) =>
                  pairingInstance == null ||
                  item.kind == AdbDiscoveryKind.pairing &&
                      item.instance == pairingInstance,
            )
            .toList()
          ..sort((a, b) => a.key.compareTo(b.key)),
      );
    } finally {
      deadline?.cancel();
      operation.finished = true;
      if (!cleanupAttempted) await _cleanup(operation);
    }
  }

  Future<void> _resolve(
    _DiscoveryScan operation,
    MDnsClient client,
    AdbDiscoveryKind kind,
    String fullname,
    String instance,
    int ptrExpiry,
    Map<String, AdbDiscoveryEndpoint> found,
    Set<String> removed,
    Set<String> removedEndpoints,
  ) async {
    final addresses = <Future<void>>[];
    final targets = <String>{};
    await _query<SrvResourceRecord>(
      operation,
      client,
      ResourceRecordQuery.service(fullname),
      (srv) {
        if (srv.validUntil <= _now().millisecondsSinceEpoch) {
          removed.add(fullname);
          return;
        }
        if (srv.port < 1 ||
            srv.port > 65535 ||
            srv.target.length > 255 ||
            srv.target.isEmpty) {
          return;
        }
        final hostname = _canonical(srv.target);
        if (!targets.add('$hostname:${srv.port}')) return;
        if (targets.length > 8) {
          throw RequestFailure(
            'discovery_limit',
            l10n.sysDeviceDiscoveryTargetLimit,
          );
        }
        addresses.add(
          _query<IPAddressResourceRecord>(
            operation,
            client,
            ResourceRecordQuery.addressIPv4(hostname),
            (record) {
              final ip = record.address;
              if (ip.isMulticast ||
                  ip.isLoopback ||
                  ip.rawAddress.every((byte) => byte == 0)) {
                return;
              }
              final expiry = [
                ptrExpiry,
                srv.validUntil,
                record.validUntil,
              ].reduce((a, b) => a < b ? a : b);
              final endpoint = AdbDiscoveryEndpoint(
                kind: kind,
                serviceName: fullname,
                instance: instance,
                hostname: hostname,
                address: ip.address,
                port: srv.port,
                validUntil: DateTime.fromMillisecondsSinceEpoch(
                  expiry,
                  isUtc: true,
                ),
                generation: 0,
              );
              if (expiry <= _now().millisecondsSinceEpoch) {
                removedEndpoints.add(endpoint.key);
                found.remove(endpoint.key);
                return;
              }
              if (!found.containsKey(endpoint.key) &&
                  found.length >= maxEndpoints) {
                throw RequestFailure(
                  'discovery_limit',
                  l10n.sysDeviceDiscoveryEndpointLimit,
                );
              }
              found[endpoint.key] = endpoint;
            },
          ).catchError((Object error, StackTrace stack) {
            operation.stop(error);
          }),
        );
      },
    );
    await Future.wait(addresses);
  }

  Future<void> _query<T extends ResourceRecord>(
    _DiscoveryScan operation,
    MDnsClient client,
    ResourceRecordQuery query,
    void Function(T) accept,
  ) async {
    operation.check();
    if (operation.windowEnded || operation.socketErrors.containsKey(client)) {
      return;
    }
    final done = Completer<void>();
    var count = 0;
    final subscription = client
        .lookup<T>(query, timeout: timeout)
        .listen(
          (record) {
            if (done.isCompleted ||
                operation.stopped ||
                operation.windowEnded ||
                operation.socketErrors.containsKey(client)) {
              return;
            }
            try {
              if (++count > 1024) {
                throw RequestFailure(
                  'discovery_limit',
                  l10n.sysDeviceDiscoveryResponseLimit,
                );
              }
              accept(record);
            } catch (error, stack) {
              done.completeError(error, stack);
              operation.stop(error);
            }
          },
          onError: (Object error, StackTrace stack) {
            if (done.isCompleted) return;
            if (operation.recordSocketError(client, error)) {
              done.complete();
            } else {
              done.completeError(error, stack);
            }
          },
          onDone: () {
            if (!done.isCompleted) done.complete();
          },
        );
    operation.subscriptions.add(subscription);
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    operation.pending.add(finish);
    try {
      await done.future;
      operation.check();
    } finally {
      operation.pending.remove(finish);
      await subscription.cancel();
      operation.subscriptions.remove(subscription);
    }
  }

  Future<void> _cleanup(_DiscoveryScan operation) async {
    operation.endWindow();
    Object? failure;
    for (final client in operation.clients.toList()) {
      try {
        client.stop();
        operation.clients.remove(client);
      } catch (error) {
        failure ??= error;
      }
    }
    for (final subscription in operation.subscriptions.toList()) {
      try {
        await subscription.cancel();
        operation.subscriptions.remove(subscription);
      } catch (error) {
        failure ??= error;
      }
    }
    for (final socket in operation.sockets.toList()) {
      try {
        socket.close();
        operation.sockets.remove(socket);
      } catch (error) {
        failure ??= error;
      }
    }
    if (failure != null) {
      throw RequestFailure(
        'discovery_cleanup_unconfirmed',
        l10n.sysDeviceDiscoveryCleanupPending(failure),
      );
    }
    _operations.remove(operation);
  }

  Future<void> close() {
    if (_closing case final pending?) return pending;
    _closed = true;
    _rounds.clear();
    for (final operation in _operations) {
      operation.stop(
        RequestFailure('cancelled', l10n.sysDeviceDiscoveryOwnerClosed),
      );
    }
    final closing = () async {
      await _tail;
      for (final operation in _operations.toList()) {
        await _cleanup(operation);
      }
      _endpoints.clear();
    }();
    return _closing = closing.catchError((Object error, StackTrace stack) {
      _closing = null;
      Error.throwWithStackTrace(error, stack);
    });
  }
}

final class _SharedRound {
  _SharedRound(this.operation, this.result);
  final _DiscoveryScan operation;
  final Future<List<AdbDiscoveryEndpoint>> result;
  int waiting = 0;
}

final class _DiscoveryScan {
  final sockets = <RawDatagramSocket>{};
  final clients = <MDnsClient>{};
  final socketErrors = <MDnsClient, Object>{};
  final pending = <void Function()>{};
  final subscriptions = <StreamSubscription<ResourceRecord>>{};
  bool windowEnded = false, finished = false;
  Object? failure;
  bool get stopped => failure != null;

  bool recordSocketError(MDnsClient client, Object error) {
    if (error is! SocketException && error is! OSError) return false;
    socketErrors[client] = error;
    return true;
  }

  void check() {
    if (failure case final error?) throw error;
  }

  void stop(Object error) {
    failure ??= error;
    endWindow();
  }

  void endWindow() {
    windowEnded = true;
    for (final finish in pending.toList()) {
      finish();
    }
  }
}

String _canonical(String name) =>
    name.endsWith('.') ? name.substring(0, name.length - 1) : name;

const _services = [
  (AdbDiscoveryKind.pairing, '_adb-tls-pairing._tcp.local'),
  (AdbDiscoveryKind.tlsConnect, '_adb-tls-connect._tcp.local'),
  (AdbDiscoveryKind.tcpConnect, '_adb._tcp.local'),
];

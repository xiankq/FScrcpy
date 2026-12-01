import 'dart:convert';
import 'dart:typed_data';

import 'package:adb/src/api.dart';
import 'package:adb/src/official_client.dart';

/// 官方 ADB server 的命令边界替身：按真实 adb 37 的输出回复 connect/disconnect。
final class _FakeServer
    implements NativeAdbApi, NativeAdbServerApi, NativeAdbHandshakeApi {
  _FakeServer(this.info);

  final AdbServerInfo info;
  final transports = <String>{};
  bool reachable = true;
  final _specs = <String, AdbServerCommandSpec>{};
  int _ids = 0;

  @override
  Future<String> createServerCommand(
    String leaseId,
    AdbServerCommandSpec spec,
  ) async {
    final id = 'c${++_ids}';
    _specs[id] = spec;
    return id;
  }

  @override
  Future<AdbServerCommandResult> runServerCommand(String commandId) async {
    // 去掉 -H 127.0.0.1 -P <port>。
    final arguments = _specs[commandId]!.arguments.skip(4).toList();
    final target = arguments.last;
    String stdout = '', stderr = '';
    var exitCode = 0;
    switch (arguments.first) {
      case 'connect':
        if (target == 'phone-usb') throw StateError('USB sent to adb connect');
        if (reachable) {
          transports.add(target);
          stdout = 'connected to $target';
        } else {
          stdout = "failed to connect to '$target': Connection refused";
        }
      case 'disconnect':
        if (target == 'phone-usb') {
          throw StateError('USB sent to adb disconnect');
        }
        if (transports.remove(target)) {
          stdout = 'disconnected $target';
        } else {
          stderr = "error: no such device '$target'";
          exitCode = 1;
        }
    }
    return AdbServerCommandResult(
      status: AdbServerCommandStatus.exited,
      exitCode: exitCode,
      stdout: Uint8List.fromList(utf8.encode('$stdout\n')),
      stderr: Uint8List.fromList(utf8.encode(stderr)),
    );
  }

  @override
  Future<void> confirmServerCommand(String commandId) async {}
  @override
  Future<void> cancelServerCommand(String commandId) async {}
  @override
  Future<void> closeServerCommand(String commandId) async {}
  @override
  Future<List<AdbServerInfo>> listServers() async => [info];
  @override
  Future<String> createServerHandshake(String leaseId) async => 'h${++_ids}';
  @override
  Future<void> cancelHandshake(String handshakeId) async {}
  @override
  Future<void> closeHandshake(String handshakeId) async {}

  @override
  Future<AdbDevice> connectServer(
    String serverAddress,
    String serial,
    int timeoutMs, {
    String? handshakeId,
  }) async {
    if (!transports.contains(serial)) throw const AdbException('disconnected');
    return AdbDevice(id: 'd${++_ids}', serial: serial, state: 'device');
  }

  @override
  Future<void> disconnect(String id) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> main() async {
  await _reconnectsAfterRefusedConnect();
  await _releasesConnectionTheServerAlreadyDropped();
  await _attachesEnumeratedUsb();
}

/// 断网时 `adb connect` 被拒绝、server 没留下传输；之后的清理 `adb disconnect` 回复
/// 「no such device」。这不能算清理失败，否则网络恢复后每次重连都卡在清理上。
Future<void> _reconnectsAfterRefusedConnect() async {
  final server = _fakeServer();
  final client = OfficialAdbClient(server, server.info);
  const target = '127.0.0.1:15555';

  server.reachable = false;
  await _expectFailure(client.connect(target), 'connect_failed');
  server.reachable = true;
  final device = await client.connect(target);

  _expect(device.serial == target, '网络恢复后重连应成功');
}

/// 断线后官方 server 自己移除了传输；应用释放旧连接时不应报告清理失败，也不应阻塞重连。
Future<void> _releasesConnectionTheServerAlreadyDropped() async {
  final server = _fakeServer();
  final client = OfficialAdbClient(server, server.info);
  const target = '127.0.0.1:15556';
  final device = await client.connect(target);

  server.transports.clear();
  await client.disconnect(device);
  final again = await client.connect(target);

  _expect(again.serial == target, 'server 已移除传输后应能重新连接');
}

Future<void> _attachesEnumeratedUsb() async {
  final server = _fakeServer();
  final client = OfficialAdbClient(server, server.info);
  const transport = AdbTransport(
    serial: 'phone-usb',
    state: 'device',
    usbPath: '1-1',
  );
  server.transports.add(transport.serial);

  final device = await client.attachUsb(transport);
  _expect(device.serial == transport.serial, 'attach should select USB');
  await client.disconnect(device);
  _expect(server.transports.contains(transport.serial), 'USB stays attached');
  final again = await client.attachUsb(transport);
  _expect(again.id != device.id, 'new attachment has its own native handle');
}

_FakeServer _fakeServer() => _FakeServer(
  AdbServerInfo(
    serverId: 's',
    leaseId: 'l',
    launch: AdbServerLaunchSpec(
      executable: '/adb',
      arguments: const [],
      environment: const {},
      endpoint: '127.0.0.1:5099',
    ),
    phase: AdbServerPhase.ready,
    transportStateUnknown: false,
  ),
);

Future<void> _expectFailure(Future<Object?> future, String code) async {
  try {
    await future;
  } on AdbException catch (error) {
    _expect(error.code == code, '期望 $code，实际 ${error.code}');
    return;
  }
  throw StateError('期望失败 $code，实际成功');
}

void _expect(bool condition, String message) {
  if (!condition) throw StateError(message);
}

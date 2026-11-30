import 'dart:io';
import 'dart:typed_data';

import 'package:adb/adb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/platform/bundled_server_files.dart';
import 'package:fscrcpy/core/platform/native_host.dart';
import 'package:fscrcpy/core/platform/native_host_dependencies.dart';
import 'package:scrcpy/scrcpy.dart';

const _fingerprint =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // 防回归：电脑上的 adb 子进程崩溃或被结束后，应用一直交回同一个已经失效的客户端，
  // 自动重连和手动连接全部失败，只有重启应用才能恢复。
  test('ADB 服务退出后，下一次连接关闭旧服务并启动新服务', () async {
    final fixture = await _Fixture.open();
    final first = await fixture.client();
    expect(fixture.execution.prepared, hasLength(1));

    fixture.execution.prepared.single.running = false;
    final second = await fixture.client();

    expect(second, isNot(same(first)));
    expect(fixture.execution.prepared, hasLength(2));
    expect(fixture.execution.prepared.first.closed, isTrue);
    expect(await fixture.client(), same(second));
  });

  // 防回归：ADB 服务启动失败一次后，之后所有连接都报「清理未确认」，直到重启应用。
  test('ADB 服务启动失败给出明确原因，下一次连接重新启动', () async {
    final fixture = await _Fixture.open();
    fixture.execution.failNext = true;

    final failure = await fixture.client().then<Object?>(
      (_) => null,
      onError: (Object error) => error,
    );
    expect(
      failure,
      isA<RequestFailure>().having(
        (e) => e.code,
        'code',
        'adb_server_unavailable',
      ),
    );
    expect(failureMessage(failure, fallback: 'fallback'), isNot('fallback'));

    final client = await fixture.client();
    expect(client, same(fixture.execution.prepared.single.client));
  });
}

final class _Fixture {
  _Fixture(this.host, this.execution, this.identity);
  final NativeHost host;
  final _Execution execution;
  final File identity;

  Future<AdbClient> client() => host.clientForIdentity(
    identityPath: identity.path,
    fingerprint: _fingerprint,
  );

  static Future<_Fixture> open() async {
    final temporary = await Directory.systemTemp.createTemp('native-host-');
    final directory = Directory(await temporary.resolveSymbolicLinks());
    final identity = File('${directory.path}/adbkey');
    await identity.writeAsString('identity fixture');
    final execution = _Execution();
    final host = await NativeHost.attach(
      dataDirectory: '${directory.path}/data',
      dependencies: execution,
    );
    addTearDown(() async {
      await host.close();
      await temporary.delete(recursive: true);
    });
    return _Fixture(host, execution, identity);
  }
}

final class _Execution extends NativeHostDependencies {
  final api = _NativeExecution();
  final prepared = <_Server>[];
  bool failNext = false;
  @override
  bool get desktop => true;
  @override
  Future<AdbHost> prepareServer({
    required Directory directory,
    required String identityPath,
    required NativeAdbApi bindings,
    required AdbAdmissionScopeInfo admissionScope,
    Directory? binaryDirectory,
  }) async {
    if (failNext) {
      failNext = false;
      throw const AdbException('io_error', 'adb did not answer');
    }
    final server = _Server('server-${prepared.length}');
    prepared.add(server);
    return server;
  }

  @override
  Future<NativeAdbApi> bindings() async => api;
  @override
  Future<BundledServerFiles> assets(Directory directory) async =>
      BundledServerFiles({'scrcpy': Uint8List(0), 'companion': Uint8List(0)});
  @override
  Future<ScrcpyClient> createScrcpy(Uint8List bytes) async =>
      ScrcpyClient(_UnusedCapture());
}

/// 只在 SDK 边界替换：服务器是否仍在运行由测试决定。
final class _Server implements AdbHost {
  _Server(this.id);
  final String id;
  bool running = true, closed = false;
  @override
  final AdbClient client = _UnusedClient();
  @override
  bool get needsReplacement => false;
  @override
  Future<bool> isServerRunning() async => running;
  @override
  Map<String, Object?>? get nativeConfiguration => {'serverId': id};
  @override
  Future<void> close() async => closed = true;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final class _UnusedClient implements AdbClient {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应使用客户端：${invocation.memberName}');
}

final class _UnusedCapture implements NativeScrcpyApi {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应启动捕获：${invocation.memberName}');
}

final class _NativeExecution
    implements
        NativeAdbApi,
        NativeAdbAdmissionApi,
        NativeAdbScopedFileScopeApi,
        NativeAdbScopedServerApi,
        NativeAdbServerApi,
        NativeAdbFileApi,
        NativeAdbLocalFileApi,
        NativeAdbHandshakeApi,
        AdbIdentities {
  AdbAdmissionScopeInfo? scope;

  @override
  Future<AdbAdmissionScopeInfo?> inspectAdmissionScope(String key) async =>
      scope;
  @override
  Future<AdbAdmissionScopeInfo> attachAdmissionScope(
    String key, {
    String? expectedScopeId,
    int timeoutMs = 7000,
  }) async => scope = AdbAdmissionScopeInfo(
    scopeKey: key,
    scopeId: 'scope-1',
    accepting: true,
  );
  @override
  Future<void> closeAdmissionScope(String id, {int timeoutMs = 7000}) async =>
      scope = null;
  @override
  Future<String> fileScopeAttachScoped(String key, String scopeId) async =>
      'files-1';
  @override
  Future<void> fileScopeClose(String id) async {}
  @override
  Future<void> initializeFileHelpers(List<AdbFileHelper> helpers) async {}
  @override
  Future<List<AdbDevice>> devices() async => [];
  @override
  Future<List<AdbServerInfo>> listServers() async => [];
  @override
  Future<AdbIdentityInfo?> inspectIdentity(String path) async =>
      const AdbIdentityInfo(
        fingerprint: _fingerprint,
        fingerprintAlgorithm: 'sha256',
        fingerprintInput: 'adb-public-key',
        bits: 2048,
        exponent: 65537,
      );
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应执行 SDK 操作：${invocation.memberName}');
}

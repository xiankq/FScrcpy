import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:adb/adb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/files/adb_file_executor.dart';
import 'package:fscrcpy/core/files/file_cancellation.dart';
import 'package:fscrcpy/core/files/file_failure.dart';
import 'package:fscrcpy/core/files/models/file_stamp.dart';

void main() {
  test('本机文件查询只借用原生文件能力，不解析连接或创建 ADB 客户端', () async {
    final native = _LocalFiles();
    final files = AdbFileExecutor(
      localFiles: native,
      resolveConnection: (_) async => throw StateError('本机查询没有设备连接'),
      fileScopeId: 'scope',
      fileScopeKey: 'owner',
    );
    addTearDown(files.close);
    final stamp = await files.stat(
      '',
      '/文件.txt',
      local: true,
      cancellation: FileCancellation(),
    );
    expect(stamp.identity, 'original-file');
    expect(stamp.size, 42);
    expect(stamp.modifiedResolutionNanos, 1000000000);
    final facts = await files.list(
      '',
      '/目录',
      local: true,
      limit: 3,
      cancellation: FileCancellation(),
    );
    expect(facts.entries.single.nameBytes, [0xff, 0x61]);
    expect(facts.entries.single.stamp?.identity, 'original-file');
    expect(facts.truncated, isTrue);
    expect(native.paths, ['/文件.txt', '/目录']);
    expect(native.limit, 3);
    await files.close();
    await expectLater(
      files.stat('', '/late', local: true, cancellation: FileCancellation()),
      throwsA(isA<FileFailure>()),
    );
    expect(native.paths, hasLength(2));
  });

  // 防回归：连接退休（断线或健康检查判定无响应）停下的复制曾报成 cancelled，
  // 传输被记成「已取消」而不是「已中断」，重连后也不再继续。
  group('复制途中', () {
    late _Device device;
    late AdbFileExecutor files;
    late DeviceConnection connection;
    setUp(() {
      device = _Device();
      connection = DeviceConnection(
        client: _Client(AdbServices(() => device, (d) async => d, () {})),
        device: const AdbDevice(id: 'link', serial: 'phone', state: 'device'),
      );
      files = AdbFileExecutor(
        localFiles: _LocalFiles(),
        resolveConnection: (_) async => connection,
        fileScopeId: 'scope',
        fileScopeKey: 'owner',
      );
      addTearDown(files.close);
    });

    Future<int> copy(FileCancellation cancellation) => files.copy(
      'phone',
      '/文件.txt',
      '/sdcard/.part',
      push: true,
      expected: const FileStamp(
        identity: 'original-file',
        mode: 0x81a4,
        size: 42,
        modifiedSeconds: 100,
        modifiedResolutionNanos: 1000000000,
      ),
      cancellation: cancellation,
      onProgress: (_) {},
    );

    test('连接被退休时报连接断开，不报取消', () async {
      final copying = copy(FileCancellation());
      await device.reading.future;
      await files.stopForConnection(connection);
      await expectLater(
        copying,
        throwsA(
          isA<FileFailure>().having(
            (e) => isDeviceDisconnectFailure(e.code),
            '断线代码',
            isTrue,
          ),
        ),
      );
      // 旧连接上迟到的新复制同样是断线，不是用户取消。
      await expectLater(
        copy(FileCancellation()),
        throwsA(
          isA<FileFailure>().having(
            (e) => isDeviceDisconnectFailure(e.code),
            '断线代码',
            isTrue,
          ),
        ),
      );
    });

    test('任务自己的取消仍报取消', () async {
      final cancellation = FileCancellation();
      final copying = copy(cancellation);
      await device.reading.future;
      cancellation.cancel();
      await expectLater(
        copying,
        throwsA(isA<FileFailure>().having((e) => e.code, 'code', 'cancelled')),
      );
    });
  });

  // 防回归：拉取已暂存、尚未提交时链路断开，释放暂存句柄要经原连接发请求，
  // 连接已关闭时永远失败，旧连接退休卡住，每次重连都在拨号前失败。
  test('原连接已关闭时停止不再经它释放暂存句柄，由断开连接一并回收', () async {
    final device = _PullDevice();
    final connection = DeviceConnection(
      client: _Client(AdbServices(() => device, (d) async => d, () {})),
      device: const AdbDevice(id: 'link', serial: 'phone', state: 'device'),
    );
    final files = AdbFileExecutor(
      localFiles: _LocalFiles(),
      resolveConnection: (_) async => connection,
      fileScopeId: 'scope',
      fileScopeKey: 'owner',
    );
    addTearDown(files.close);
    await pull(files);
    device.closed = true;

    await files.stopForConnection(connection);
    expect(device.released, 0);
    // 暂存句柄已不再由本机持有：提交报告句柄失效，而不是再走原连接。
    await expectLater(
      files.mutate(
        'phone',
        'commit',
        '/本机/文件.txt',
        local: true,
        cancellation: FileCancellation(),
      ),
      throwsA(
        isA<FileFailure>().having((e) => e.code, 'code', 'source_changed'),
      ),
    );
  });

  test('原连接仍开着时停止照常释放暂存句柄', () async {
    final device = _PullDevice();
    final connection = DeviceConnection(
      client: _Client(AdbServices(() => device, (d) async => d, () {})),
      device: const AdbDevice(id: 'link', serial: 'phone', state: 'device'),
    );
    final files = AdbFileExecutor(
      localFiles: _LocalFiles(),
      resolveConnection: (_) async => connection,
      fileScopeId: 'scope',
      fileScopeKey: 'owner',
    );
    addTearDown(files.close);
    await pull(files);

    await files.stopForConnection(connection);
    expect(device.released, 1);
  });
}

Future<int> pull(AdbFileExecutor files) => files.copy(
  'phone',
  '/sdcard/文件.txt',
  '/本机/文件.txt',
  push: false,
  expected: const FileStamp(
    identity: 'original-file',
    mode: 0x81a4,
    size: 42,
    modifiedSeconds: 100,
    modifiedResolutionNanos: 1000000000,
  ),
  cancellation: FileCancellation(),
  onProgress: (_) {},
);

/// 原生文件执行：拉取留下暂存句柄；链路关闭后不再受理任何执行。
final class _PullDevice implements NativeAdbApi, NativeAdbFileApi {
  bool closed = false;
  var released = 0;
  final _pending = <String, List<AdbFileExecutionEvent>>{};
  var _next = 0;

  @override
  Future<AdbConnectionFacts> connectionFacts(String id) async =>
      AdbConnectionFacts(
        officialServer: false,
        closed: closed,
        features: const [],
      );

  @override
  Future<String> fileExecute(
    String connectionId,
    AdbFileExecutionRequest request,
    int timeoutMs,
  ) async {
    if (closed) {
      throw const AdbException('disconnected', 'adb_connection_closed');
    }
    final id = 'op-${_next++}';
    _pending[id] = switch (request.kind) {
      AdbFileExecutionKind.stat => [
        AdbFileExecutionEvent(kind: 'stat', stamp: _LocalFiles.stamp),
        AdbFileExecutionEvent(kind: 'done'),
      ],
      AdbFileExecutionKind.copy => [
        AdbFileExecutionEvent(kind: 'done', transferred: 42, partId: 'part'),
      ],
      AdbFileExecutionKind.releasePart => () {
        released++;
        return [AdbFileExecutionEvent(kind: 'done', saveMode: 'released')];
      }(),
      _ => throw StateError('未预期的执行：${request.kind}'),
    };
    return id;
  }

  @override
  Future<AdbFileExecutionEvent?> fileNext(String operationId) async {
    final events = _pending[operationId]!;
    return events.isEmpty ? null : events.removeAt(0);
  }

  @override
  Future<void> fileCancel(String operationId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('未预期的原生调用：${invocation.memberName}');
}

/// 原生文件执行：第一条进度后阻塞，直到被取消。
final class _Device implements NativeAdbApi, NativeAdbFileApi {
  final reading = Completer<void>();
  final _cancelled = Completer<AdbFileExecutionEvent?>();
  var _reads = 0;

  @override
  Future<String> fileExecute(
    String connectionId,
    AdbFileExecutionRequest request,
    int timeoutMs,
  ) async => 'op';

  @override
  Future<AdbFileExecutionEvent?> fileNext(String operationId) async {
    if (_reads++ == 0) return AdbFileExecutionEvent(kind: 'progress');
    if (!reading.isCompleted) reading.complete();
    return _cancelled.future;
  }

  @override
  Future<void> fileCancel(String operationId) async {
    if (!_cancelled.isCompleted) _cancelled.complete(null);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('未预期的原生调用：${invocation.memberName}');
}

final class _Client implements AdbClient {
  _Client(this.services);
  @override
  final AdbServices services;
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('未预期的客户端调用：${invocation.memberName}');
}

final class _LocalFiles implements NativeAdbLocalFileApi {
  final paths = <String>[];
  int? limit;
  static const stamp = AdbFileExecutionStamp(
    identity: 'original-file',
    mode: 0x81a4,
    size: 42,
    modifiedSeconds: 100,
    modifiedNanos: 0,
    nanosecondPrecision: false,
  );

  @override
  Future<AdbFileExecutionStamp> localFileStat(Uint8List path) async {
    paths.add(utf8.decode(path));
    return stamp;
  }

  @override
  Future<AdbLocalFileFacts> localFileList(Uint8List path, int limit) async {
    paths.add(utf8.decode(path));
    this.limit = limit;
    return AdbLocalFileFacts([
      AdbFileExecutionEntry(name: [0xff, 0x61], stamp: stamp),
    ], truncated: true);
  }
}

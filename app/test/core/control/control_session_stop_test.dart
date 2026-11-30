import 'dart:async';
import 'dart:io';

import 'package:adb/adb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/control/app_launch_journal.dart';
import 'package:fscrcpy/core/control/control_session_service.dart';
import 'package:fscrcpy/core/control/models/video_session.dart';
import 'package:fscrcpy/core/control/remote_control.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:scrcpy/scrcpy.dart';

void main() {
  // 防回归：断网后对画面的停止一直停在「停止中」，没有任何事件，「关闭画面」看起来毫无反应。
  testWidgets('停止超过期限时发布失败状态并告知调用方，不再无限停在停止中', (tester) async {
    final directory = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('control-stop-'),
    ))!;
    addTearDown(() => directory.delete(recursive: true));
    final launches = (await tester.runAsync(
      () => AppLaunchJournal.open(directory: directory),
    ))!;
    final changes = <(VideoSessionChange, VideoSessionStatus, String?)>[];
    final connection = DeviceConnection(
      client: _DeadLink(),
      device: const AdbDevice(id: 'link', serial: 'phone', state: 'device'),
    );
    final service = ControlSessionService(
      scrcpy: const ScrcpyClient(_UnusedScrcpy()),
      requireConnection: (_) => connection,
      launches: launches,
      serverQueries: () => throw StateError('不应查询编码器'),
      onClipboardChanged: (_) {},
      onSessionChanged: (change, state) =>
          changes.add((change, state.status, state.failureCode)),
      requireClipboardAccess: () {},
    );
    final starting = service.startSession(
      const VideoSessionPlan(deviceId: 'phone', sessionId: 'screen'),
    );
    unawaited(starting.then<void>((_) {}, onError: (Object _) {}));
    await tester.pump();

    Object? failure;
    unawaited(
      service
          .stopSession(const ControlTarget(sessionId: 'screen'))
          .then<void>((_) {}, onError: (Object error) => failure = error),
    );
    await tester.pump(const Duration(seconds: 14));
    expect(failure, isNull);
    await tester.pump(const Duration(seconds: 2));

    expect(
      failure,
      isA<RequestFailure>().having((e) => e.code, 'code', 'stop_unconfirmed'),
    );
    expect(changes.last, (
      VideoSessionChange.failed,
      VideoSessionStatus.failed,
      'stop_unconfirmed',
    ));
  });
}

/// 断网的链路：命令发出后既没有回复，也不响应取消。
final class _DeadLink implements AdbClient {
  @override
  Stream<AdbShellEvent> shell(
    AdbDevice device,
    String command, {
    Duration timeout = const Duration(minutes: 5),
    AdbCancellation? cancellation,
  }) => StreamController<AdbShellEvent>().stream;

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应调用：${invocation.memberName}');
}

final class _UnusedScrcpy implements NativeScrcpyApi {
  const _UnusedScrcpy();
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw StateError('不应调用：${invocation.memberName}');
}

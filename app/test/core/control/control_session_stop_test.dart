import 'dart:async';
import 'dart:io';

import 'package:adb/adb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/control/app_launch_journal.dart';
import 'package:fscrcpy/core/control/control_session_service.dart';
import 'package:fscrcpy/core/control/models/video_session.dart';
import 'package:fscrcpy/core/control/remote_control.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/devices/models/remote_display.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:scrcpy/scrcpy.dart';

void main() {
  test('桌面模式核实本次系统版本，外接预览核实传输身份且没有音源资格', () async {
    final directory = await Directory.systemTemp.createTemp(
      'display-admission-',
    );
    addTearDown(() => directory.delete(recursive: true));
    final connection = DeviceConnection(
      client: _LinkWithFacts(),
      device: const AdbDevice(
        id: 'local-handle',
        serial: 'phone',
        state: 'device',
      ),
    )..verifiedApiLevel = 36;
    final service = ControlSessionService(
      scrcpy: const ScrcpyClient(_UnusedScrcpy()),
      requireConnection: (_) => connection,
      launches: await AppLaunchJournal.open(directory: directory),
      serverQueries: () => throw StateError('核验之前不应部署查询进程'),
      onClipboardChanged: (_) {},
      onSessionChanged: (_, _) {},
      requireClipboardAccess: () {},
    );
    addTearDown(service.close);
    await expectLater(
      service.startSession(
        const VideoSessionPlan(
          deviceId: 'phone',
          sessionId: 'desktop',
          destination: DisplayDestination.desktop(),
        ),
      ),
      throwsA(
        isA<RequestFailure>().having(
          (error) => error.code,
          'code',
          'desktop_unsupported',
        ),
      ),
    );
    const display = (
      id: 10,
      width: 1920,
      height: 1080,
      density: 240,
      type: 'external',
      name: 'monitor',
    );
    final preview = service.startSession(
      const VideoSessionPlan(
        deviceId: 'phone',
        sessionId: 'preview',
        destination: DisplayDestination.preview(display, 'local-handle'),
      ),
    );
    expect(service.hasAudioOwner('phone'), isFalse);
    expect(service.audioEligibleDevices, isEmpty);
    await expectLater(
      preview,
      throwsA(
        isA<RequestFailure>().having(
          (error) => error.code,
          'code',
          'display_removed',
        ),
      ),
    );
    await expectLater(
      service.sendControl(
        const ControlTarget(sessionId: 'preview'),
        const ControlAction.key(3),
      ),
      throwsA(
        isA<RequestFailure>().having(
          (error) => error.code,
          'code',
          'read_only',
        ),
      ),
    );
  });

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

final class _LinkWithFacts implements AdbClient {
  @override
  final services = AdbServices(() => _Facts(), (device) async => device, () {});
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError('不应提交设备命令');
}

final class _Facts implements NativeAdbApi {
  @override
  Future<AdbConnectionFacts> connectionFacts(String id) async =>
      const AdbConnectionFacts(
        connectionId: 'new-transport',
        officialServer: false,
        closed: false,
        features: [],
      );
  @override
  dynamic noSuchMethod(Invocation invocation) => throw StateError('仅可查询连接事实');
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

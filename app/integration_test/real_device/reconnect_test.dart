// 真实设备上的断线与重连：在 macOS 上启动真实应用（官方 ADB server 子进程），
// 经本机中继连接一台已授权的 Android 设备，切断、静默丢包、恢复中继并核对用户可见状态。
//
// 手动运行，不在 check.sh 里。运行方法见 test/README.md「怎么跑」。
import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/app_startup.dart';
import 'package:fscrcpy/bootstrap/app_bootstrap.dart';
import 'package:fscrcpy/core/control/models/video_session.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_connection_control.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_log.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/media/media_capabilities_provider.dart';
import 'package:fscrcpy/core/media/video_sessions.dart';
import 'package:fscrcpy/pages/control/control_page.dart';
import 'package:fscrcpy/pages/devices/devices_page.dart';
import 'package:fscrcpy/router/desktop_remote_window.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path/path.dart' as p;

import 'tcp_relay.dart';

const _serial = String.fromEnvironment(
  'REAL_DEVICE_SERIAL',
  defaultValue: 'emulator-5554',
);
const _adbdPort = int.fromEnvironment(
  'REAL_DEVICE_ADBD_PORT',
  defaultValue: 5555,
);
const _scenarioFilter = String.fromEnvironment('REAL_DEVICE_SCENARIOS');
const _remoteMegabytes = 50;

void main() {
  enableDesktopRemoteWindows();
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
  // macOS 可能在创建第一个子窗口时才请求读屏树。提前启用并在整组
  // 测试后恢复，避免系统新增的句柄与应用泄漏的句柄混在一起。
  if (Platform.isMacOS) {
    setUpAll(() {
      binding.platformDispatcher.semanticsEnabledTestValue = true;
    });
    tearDownAll(binding.platformDispatcher.clearSemanticsEnabledTestValue);
  }

  testWidgets('真实设备断线后自动重连，画面和传输随之恢复', (tester) async {
    final home = Platform.environment['HOME']!;
    final hostAdb = await _hostAdb(home);
    final state = await _run(hostAdb, ['-s', _serial, 'get-state']);
    expect(state.trim(), 'device', reason: '$_serial 不在线');

    final root = Directory(
      await (await Directory.systemTemp.createTemp('fscrcpy-real-device-'))
          .resolveSymbolicLinks(),
    );
    final remoteFile = '/sdcard/Download/${p.basename(root.path)}.bin';
    addTearDown(() => root.delete(recursive: true));
    addTearDown(
      () => _run(hostAdb, ['-s', _serial, 'shell', 'rm', '-f', remoteFile]),
    );
    final data = await Directory(p.join(root.path, 'data')).create();
    final outgoing = await Directory(p.join(root.path, 'outgoing')).create();
    final pulls = await Directory(p.join(root.path, 'pulls')).create();
    // 用本机 ADB 已获授权的密钥，避免在手机上再弹授权。
    final identity = p.join(data.path, 'host_identity.pem');
    await File(p.join(home, '.android', 'adbkey')).copy(identity);
    await Process.run('/bin/chmod', ['600', identity]);
    final log = await DiagnosticLog.open(
      Directory(p.join(root.path, 'diagnostics')),
    );
    addTearDown(log.close);
    final relay = await TcpRelay.start(upstreamPort: _adbdPort);
    addTearDown(relay.close);
    AppBootstrap? session;
    addTearDown(() async {
      await tester.pumpWidget(const SizedBox());
      await session?.dispose();
    });

    final r = _Run(tester, relay, log);
    await tester.pumpWidget(
      AppStartup(
        initialLocation: '/devices',
        desktopWindow: true,
        loadSession: () async {
          try {
            return session = await bootstrapApp(
              createSession: () => AppBootstrap.initialize(
                dataDirectory: data.path,
                diagnostics: log,
              ),
              diagnostics: log,
              prepareOutgoingDirectory: () async => outgoing,
            );
          } catch (error, stack) {
            r.report('setup', '启动会话失败：$error\n$stack');
            rethrow;
          }
        },
      ),
    );
    await r.waitFor(
      '应用会话就绪',
      () => session != null && find.byType(DevicesPage).evaluate().isNotEmpty,
      timeout: const Duration(seconds: 60),
    );
    r.attach();

    final saved = await r.container
        .read(deviceManagementProvider)
        .addDevice(DeviceEndpoint(address: '127.0.0.1', port: relay.port));
    r.deviceId = saved.id;
    final connectWatch = Stopwatch()..start();
    await r.container.read(deviceConnectionsProvider).connectDevice(saved.id);
    await r.waitFor(
      '首次连接',
      () =>
          r.device?.status == .connected &&
          r.showsText(r.l10n.commonStatusConnected),
      timeout: const Duration(seconds: 30),
    );
    r.report('setup', '手动连接成功 ${_s(connectWatch.elapsed)}');

    await r.scenario('a', '断开后等待重连，恢复后自动连上', r.cutAndReconnect);
    await r.scenario('f', '断线 30 秒内健康检查失败日志不刷屏', r.outageDiagnostics);
    await r.scenario('c', '静默丢包 40 秒后健康检查退役并重连', r.silentDrop);
    await r.scenario('d', '拉取文件时断开，任务中断后自动续传完成', () async {
      await _run(hostAdb, [
        '-s',
        _serial,
        'shell',
        'dd',
        'if=/dev/urandom',
        'of=$remoteFile',
        'bs=1048576',
        'count=$_remoteMegabytes',
      ]);
      final remoteSum = (await _run(hostAdb, [
        '-s',
        _serial,
        'shell',
        'md5sum',
        remoteFile,
      ])).split(' ').first;
      await r.pullAcrossCut(
        remoteFile,
        p.join(pulls.path, 'pulled.bin'),
        remoteSum,
      );
    });
    await r.scenario('b', '手机屏幕断开后暂停，重连后自动恢复出画面', r.screenAcrossCut);
    await r.scenario('e', '断线时关闭手机屏幕立即完成', r.closeWhileDisconnected);

    for (final line in r.lines) {
      // 汇总写进测试输出，方便核对每个场景的耗时。
      // ignore: avoid_print
      print(line);
    }
    expect(r.failures, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 30)));
}

final class _Run {
  _Run(this.tester, this.relay, this.log);

  final WidgetTester tester;
  final TcpRelay relay;
  final DiagnosticLog log;
  final lines = <String>[];
  final failures = <String>[];
  final _seen = Set<Object>.identity();
  final _diagnostics = <({Duration at, String event})>[];
  final _clock = Stopwatch()..start();
  late final ProviderContainer container;
  bool _attached = false;
  late final AppLocalizations l10n;
  late String deviceId;

  void attach() {
    final context = tester.element(find.byType(DevicesPage));
    container = ProviderScope.containerOf(context, listen: false);
    _attached = true;
    l10n = context.l10n;
    _collectDiagnostics();
    log.changes.listen((_) => _collectDiagnostics());
  }

  void _collectDiagnostics() {
    for (final record in log.recent) {
      if (_seen.add(record)) {
        _diagnostics.add((at: _clock.elapsed, event: record.event));
      }
    }
  }

  int diagnosticsSince(Duration from, String event) =>
      _diagnostics.where((r) => r.at >= from && r.event == event).length;

  DeviceSnapshot? get device =>
      _attached ? container.read(deviceListProvider).device(deviceId) : null;

  bool showsText(String text) =>
      find.textContaining(text, findRichText: true).evaluate().isNotEmpty;

  BuildContext get workbench => tester.element(find.byType(DevicesPage));

  void report(String id, String message) {
    final line = '[real-device] $id: $message';
    lines.add(line);
    debugPrint(line);
  }

  Future<void> scenario(
    String id,
    String title,
    Future<void> Function() body,
  ) async {
    if (_scenarioFilter.isNotEmpty &&
        !_scenarioFilter.split(',').contains(id)) {
      return;
    }
    report(id, '开始：$title');
    try {
      await body();
      report(id, '通过');
    } catch (error, stack) {
      failures.add('$id: $error');
      report(id, '失败：$error\n$stack');
    } finally {
      // 下一个场景从已连接、链路正常的状态开始。
      try {
        await ensureConnected();
      } catch (error) {
        failures.add('$id 收尾：$error');
        report(id, '收尾失败：$error');
      }
    }
  }

  Future<void> ensureConnected() async {
    await relay.throttle(0);
    await relay.thaw();
    await relay.restore();
    await waitFor(
      '恢复为已连接',
      () => device?.status == .connected,
      timeout: const Duration(seconds: 120),
    );
  }

  Future<Duration> waitFor(
    String what,
    bool Function() condition, {
    required Duration timeout,
  }) => waitForAsync(what, () async => condition(), timeout: timeout);

  Future<Duration> waitForAsync(
    String what,
    Future<bool> Function() condition, {
    required Duration timeout,
  }) async {
    final watch = Stopwatch()..start();
    while (!await condition()) {
      if (watch.elapsed > timeout) {
        _collectDiagnostics();
        final texts = find
            .byType(Text)
            .evaluate()
            .map((e) => (e.widget as Text).data ?? '')
            .where((t) => t.isNotEmpty)
            .take(40)
            .join(' | ');
        final recent = log.recent.reversed
            .take(15)
            .map((r) => '${r.event} ${r.fields}')
            .join('\n  ');
        throw TestFailure(
          '等待「$what」超时（${_s(timeout)}）；设备状态 ${device?.status.name}'
          '\n界面文字：$texts\n最近诊断：\n  $recent',
        );
      }
      await tester.pump(const Duration(milliseconds: 200));
    }
    return watch.elapsed;
  }

  Future<void> hold(Duration duration) async {
    final watch = Stopwatch()..start();
    while (watch.elapsed < duration) {
      await tester.pump(const Duration(milliseconds: 250));
      expect(device, isNotNull, reason: '断线期间设备记录被清除');
    }
  }

  bool get waitingForReconnect {
    final current = device;
    return current != null &&
        current.status == .offline &&
        current.autoReconnect &&
        showsText(l10n.commonStatusWaitingReconnect);
  }

  Future<void> cutAndReconnect() async {
    await relay.cut();
    final shown = await waitFor(
      '显示「${l10n.commonStatusWaitingReconnect}」',
      () => waitingForReconnect,
      timeout: const Duration(seconds: 30),
    );
    report('a', '断开后 ${_s(shown)} 显示「${l10n.commonStatusWaitingReconnect}」');
    await hold(const Duration(seconds: 10));
    await relay.restore();
    final back = await waitFor(
      '自动重连',
      () => device?.status == .connected,
      timeout: const Duration(seconds: 40),
    );
    report('a', '恢复链路后 ${_s(back)} 自动连上');
  }

  Future<void> outageDiagnostics() async {
    final from = _clock.elapsed;
    await relay.cut();
    await waitFor(
      '等待重连',
      () => waitingForReconnect,
      timeout: const Duration(seconds: 30),
    );
    await hold(const Duration(seconds: 30) - (_clock.elapsed - from));
    final failed = diagnosticsSince(from, 'health.check.failed');
    final reconnectFailed = diagnosticsSince(
      from,
      'connection.reconnect.failed',
    );
    report(
      'f',
      '30 秒断线：health.check.failed $failed 条，'
          'connection.reconnect.failed $reconnectFailed 条',
    );
    await relay.restore();
    expect(failed, lessThanOrEqualTo(5), reason: '健康检查失败日志刷屏');
  }

  Future<void> silentDrop() async {
    final from = _clock.elapsed;
    await relay.freeze();
    final retired = await waitFor(
      '健康检查退役连接',
      () => device?.status != .connected,
      timeout: const Duration(seconds: 40),
    );
    report('c', '静默丢包后 ${_s(retired)} 连接被判定断开（${device?.status.name}）');
    await waitFor(
      '显示「${l10n.commonStatusWaitingReconnect}」',
      () => waitingForReconnect,
      timeout: const Duration(seconds: 40),
    );
    final left = const Duration(seconds: 40) - (_clock.elapsed - from);
    if (left > Duration.zero) await hold(left);
    report(
      'c',
      '40 秒丢包内 health.check.failed '
          '${diagnosticsSince(from, 'health.check.failed')} 条',
    );
    await relay.cut();
    await relay.restore();
    final back = await waitFor(
      '自动重连',
      () => device?.status == .connected,
      timeout: const Duration(seconds: 70),
    );
    report('c', '恢复链路后 ${_s(back)} 自动连上');
  }

  Future<void> pullAcrossCut(
    String source,
    String destination,
    String remoteSum,
  ) async {
    final transfers = container.read(fileTransfersProvider);
    await relay.throttle(4 * 1024 * 1024);
    final submission = await transfers.startTransfer(
      FileTransferPlan(
        deviceId: deviceId,
        direction: .pull,
        items: [
          FileTransferSelection(source: source, destination: destination),
        ],
      ),
    );
    FileTransferSnapshot? task;
    Future<FileTransferSnapshot?> read() async {
      final all = await transfers.readTransfers();
      return task = all.transfers
          .where(
            (t) =>
                t.batchId == submission.batchId &&
                t.kind == FileTransferKind.file,
          )
          .firstOrNull;
    }

    await waitForAsync(
      '传输超过 10 MB',
      () async => ((await read())?.transferred ?? 0) > 10 * 1024 * 1024,
      timeout: const Duration(seconds: 60),
    );
    report('d', '已传 ${task!.transferred ~/ (1024 * 1024)} MB 时断开');
    await relay.cut();
    final interrupted = await waitForAsync('任务中断', () async {
      final current = await read();
      if (current?.status
          case FileTransferStatus.cancelled || FileTransferStatus.failed) {
        throw TestFailure(
          '断线后任务为 ${current!.status.name}（${current.errorCode}）：${current.error}',
        );
      }
      return current != null &&
          transferAwaitsReconnect(current.status, current.errorCode);
    }, timeout: const Duration(seconds: 30));
    report(
      'd',
      '断开后 ${_s(interrupted)} 任务为 ${task!.status.name}'
          '（${task!.errorCode}），界面文字「${l10n.commonTransferAwaitingReconnect}」',
    );
    await hold(const Duration(seconds: 5));
    await relay.throttle(0);
    await relay.restore();
    final completed = await waitForAsync('续传完成', () async {
      final current = await read();
      if (current?.status
          case FileTransferStatus.cancelled || FileTransferStatus.failed) {
        throw TestFailure('任务结束为 ${current!.status.name}：${current.error}');
      }
      return current?.status == FileTransferStatus.completed;
    }, timeout: const Duration(seconds: 120));
    final local = File(destination);
    expect(await local.length(), _remoteMegabytes * 1024 * 1024);
    final localSum = (await Process.run('/sbin/md5', [
      '-q',
      destination,
    ])).stdout.toString().trim();
    expect(localSum, remoteSum, reason: '拉取的文件内容不一致');
    report('d', '恢复链路后 ${_s(completed)} 完成，大小与 MD5 一致');
  }

  Future<List<VideoSessionView>> _screens() async =>
      (await container
              .read(videoSessionsProvider)
              .readVideoSessions(deviceId: deviceId))
          .where((v) => v.session.kind == VideoSessionKind.screen)
          .toList();

  bool _live(VideoSessionView view) =>
      view.session.status == VideoSessionStatus.streaming &&
      view.hasDecodedFrame;

  Future<void> _openScreen() async {
    unawaited(openRemoteRoute(workbench, deviceId: deviceId));
    await waitFor(
      '手机屏幕窗口出现',
      () => find.byType(ControlPage).evaluate().isNotEmpty,
      timeout: const Duration(seconds: 20),
    );
  }

  Future<void> screenAcrossCut() async {
    final opening = Stopwatch()..start();
    await _openScreen();
    await waitForAsync(
      '首帧',
      () async => (await _screens()).any(_live),
      timeout: const Duration(seconds: 60),
    );
    final first = (await _screens()).firstWhere(_live);
    final previousConnectionId = device!.connectionId;
    report('b', '打开手机屏幕 ${_s(opening.elapsed)} 后收到首帧');
    await relay.cut();
    final paused = await waitForAsync(
      '画面暂停',
      () async =>
          !(await _screens()).any(_live) && showsText(l10n.controlPaused),
      timeout: const Duration(seconds: 30),
    );
    report(
      'b',
      '断开后 ${_s(paused)} 画面显示「${l10n.controlPaused}」；'
          '会话 ${(await _screens()).map((v) => v.session.status.name)}',
    );
    await hold(const Duration(seconds: 5));
    await relay.restore();
    final reconnected = await waitFor(
      '设备重连',
      () =>
          device?.status == .connected &&
          device?.connectionId != previousConnectionId,
      timeout: const Duration(seconds: 40),
    );
    final resumed = await waitForAsync(
      '画面自动恢复',
      () async => (await _screens()).any(
        (v) =>
            _live(v) &&
            (v.sessionId != first.sessionId ||
                v.session.captureGeneration != first.session.captureGeneration),
      ),
      timeout: const Duration(seconds: 60),
    );
    await waitFor(
      '暂停横幅消失',
      () => !showsText(l10n.controlPaused),
      timeout: const Duration(seconds: 10),
    );
    report(
      'b',
      '恢复链路后 ${_s(reconnected)} 重连，'
          '再过 ${_s(resumed)} 新会话出画面',
    );
  }

  Future<void> closeWhileDisconnected() async {
    if (find.byType(ControlPage).evaluate().isEmpty) {
      await _openScreen();
      await waitForAsync(
        '首帧',
        () async => (await _screens()).any(_live),
        timeout: const Duration(seconds: 60),
      );
    }
    await relay.cut();
    await waitFor(
      '设备离线且画面暂停',
      () => device?.status == .offline && showsText(l10n.controlPaused),
      timeout: const Duration(seconds: 30),
    );
    final windows = RemoteWindows.maybeOf(
      tester.element(find.byType(ControlPage)),
    )!;
    final pane = windows.windowFor((
      destination: null,
      deviceId: deviceId,
      packageName: null,
    ))!;
    final closing = Stopwatch()..start();
    // 原生和内嵌窗口都由控制页面的同一个关闭回调收尾。
    unawaited(pane.close!());
    await waitFor(
      '窗口关闭',
      () =>
          windows.windowFor((
                destination: null,
                deviceId: deviceId,
                packageName: null,
              )) ==
              null &&
          find.byType(ControlPage).evaluate().isEmpty,
      timeout: const Duration(seconds: 10),
    );
    final elapsed = closing.elapsed;
    report('e', '断线时关闭手机屏幕用时 ${_s(elapsed)}');
    expect(elapsed, lessThan(const Duration(seconds: 2)));
    await waitForAsync(
      '会话结束',
      () async => (await _screens()).every(
        (v) =>
            v.session.status == VideoSessionStatus.stopped ||
            v.session.status == VideoSessionStatus.failed,
      ),
      timeout: const Duration(seconds: 30),
    );
  }
}

String _s(Duration d) => '${(d.inMilliseconds / 1000).toStringAsFixed(1)}s';

Future<String> _hostAdb(String home) async {
  const configured = String.fromEnvironment('REAL_DEVICE_HOST_ADB');
  if (configured.isNotEmpty) return configured;
  for (final directory in [
    ...?Platform.environment['PATH']?.split(':'),
    p.join(home, 'Library', 'Android', 'sdk', 'platform-tools'),
  ]) {
    final candidate = File(p.join(directory, 'adb'));
    if (await candidate.exists()) return candidate.path;
  }
  throw StateError('找不到本机 adb，用 --dart-define=REAL_DEVICE_HOST_ADB=… 指定');
}

Future<String> _run(String executable, List<String> arguments) async {
  final result = await Process.run(executable, arguments);
  if (result.exitCode != 0) {
    throw StateError('$executable ${arguments.join(' ')}: ${result.stderr}');
  }
  return result.stdout.toString();
}

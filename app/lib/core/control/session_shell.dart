import 'dart:convert';
import 'dart:math' as math;

import 'package:adb/adb.dart';
import 'package:fscrcpy/core/control/models/session_shell_result.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/devices/device_query.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

/// 固定的设备查询与任务操作；等待 SDK 流结束，不用 Future.timeout 丢弃执行。
final class SessionShell {
  const SessionShell(this.connection, this.timeout);
  final DeviceConnection connection;
  final Duration timeout;

  Future<SessionShellResult> run(
    String command, {
    AdbCancellation? cancellation,
    int maxBytes = 262144,
    bool requireExitCode = true,
    bool requireSuccess = true,
  }) async {
    final result = await readDeviceShell(
      connection,
      command,
      cancellation: cancellation,
      timeout: timeout,
      maxBytes: maxBytes,
    );
    final exitCode = result.exitCode;
    if (requireSuccess && exitCode != null && exitCode != 0) {
      _fail('shell_failed', l10n.sysControlShellFailed);
    }
    // 旧版 shell 没有退出码；只读查询仍须完整终态，并由调用方核验内容。
    // 修改设备状态的命令必须取得可核实的成功码。
    if (requireExitCode && exitCode == null) {
      _fail('result_unknown', l10n.sysControlShellNoExitCode);
    }
    try {
      return SessionShellResult(
        utf8.decode(result.stdout),
        utf8.decode(result.stderr),
        exitCode,
      );
    } on FormatException {
      _fail('invalid_data', l10n.sysControlShellInvalidUtf8);
    }
  }

  Future<({int width, int height, int density})> metrics(
    AdbCancellation stop,
  ) async {
    final result = await run(
      'wm size; wm density',
      cancellation: stop,
      maxBytes: 8192,
      requireExitCode: false,
    );
    int? width, height, density;
    for (final line in const LineSplitter().convert(result.stdout)) {
      final size = RegExp(r'^(?:Physical|Override) size: (\d+)x(\d+)$')
          .firstMatch(line.trim());
      if (size != null) {
        width = int.tryParse(size[1]!);
        height = int.tryParse(size[2]!);
      }
      final dpi = RegExp(r'^(?:Physical|Override) density: (\d+)$')
          .firstMatch(line.trim());
      if (dpi != null) density = int.tryParse(dpi[1]!);
    }
    if (width == null ||
        height == null ||
        density == null ||
        width <= 0 ||
        height <= 0 ||
        density <= 0) {
      _fail(
        'display_metrics_unavailable',
        l10n.sysControlDisplayMetricsUnavailable,
      );
    }
    return (width: width, height: height, density: density);
  }

  /// 5.2 在副屏拔掉后仍可能保留镜像虚拟屏，按原逻辑显示编号核对。
  Future<bool> displayPresent(int id, AdbCancellation stop) async {
    final result = await run(
      r"dumpsys display | grep -E '^  Display [0-9]+:'",
      cancellation: stop,
      requireExitCode: false,
      maxBytes: 8192,
    );
    return hasDisplay(result.stdout, id);
  }

  static bool hasDisplay(String output, int id) => const LineSplitter()
      .convert(output)
      .any((line) => line.trim() == 'Display $id:');

  Future<int> task(String package, int display, AdbCancellation stop) async {
    final result = await run(
      'cmd activity stack list',
      cancellation: stop,
      requireExitCode: false,
    );
    final root = uniqueTask(result.stdout, package, display);
    if (root == null) {
      _fail('task_identity_unverified', l10n.sysControlTaskUnverified);
    }
    return root;
  }

  /// 命令写入和媒体就绪都不能证明应用已经出现在目标显示器上。
  Future<int> confirmVisible(
    String package,
    int display,
    AdbCancellation stop, {
    int? expected,
  }) async {
    final elapsed = Stopwatch()..start();
    const limit = Duration(seconds: 4);
    for (var attempt = 0; attempt < 10; attempt++) {
      if (attempt != 0) {
        await Future<void>.delayed(const Duration(milliseconds: 180));
      }
      stop.check();
      final remaining = limit - elapsed.elapsed;
      if (remaining.inMilliseconds < 1) break;
      final result =
          await SessionShell(
            connection,
            remaining < timeout ? remaining : timeout,
          ).run(
            'cmd activity stack list',
            cancellation: stop,
            requireExitCode: false,
          );
      final root = uniqueTask(result.stdout, package, display, visible: true);
      if (root != null && (expected == null || root == expected)) return root;
    }
    _fail('app_launch_unknown', l10n.sysControlAppOpenUnconfirmed);
  }

  static int? uniqueTask(
    String output,
    String package,
    int display, {
    bool visible = false,
  }) {
    int? root, rootDisplay;
    final children = <int, int>{}, found = <int>{}, foreground = <int>{};
    for (final line in const LineSplitter().convert(output)) {
      if (line.startsWith('RootTask id=') || line.startsWith('Stack id=')) {
        root = int.tryParse(
          RegExp(r'^(?:RootTask|Stack) id=(\d+)').firstMatch(line)?[1] ?? '',
        );
        rootDisplay = int.tryParse(
          RegExp(r'\bdisplayId=(\d+)').firstMatch(line)?[1] ?? '',
        );
      } else if (line.trimLeft().startsWith('taskId=') && root != null) {
        children[root] = (children[root] ?? 0) + 1;
        final taskPackage = RegExp(r'^\s*taskId=\d+:\s+([^/\s]+)/')
            .firstMatch(line)?[1];
        if (rootDisplay == display && taskPackage == package) {
          found.add(root);
          if (RegExp(r'\bvisible=true\b').hasMatch(line) &&
              line.contains('topActivity=ComponentInfo{$package/')) {
            foreground.add(root);
          }
        }
      }
    }
    if (found.length != 1 ||
        children[found.single] != 1 ||
        (visible && !foreground.contains(found.single))) {
      return null;
    }
    return found.single;
  }

  Future<void> moveTask(
    int task,
    int display, {
    AdbCancellation? cancellation,
  }) async {
    final result = await run(
      'cmd activity display move-stack $task $display',
      cancellation: cancellation,
      maxBytes: 8192,
    );
    if (result.stderr.isNotEmpty) {
      _fail('task_move_failed', l10n.sysControlTaskMoveFailed);
    }
  }
}

int scaledDisplayDensity(
  ({int width, int height, int density}) metrics,
  int width,
  int height,
) =>
    (metrics.density *
            math.min(width, height) /
            math.min(metrics.width, metrics.height))
        .round()
        .clamp(72, 65535);

Never _fail(String code, String message) => throw RequestFailure(code, message);

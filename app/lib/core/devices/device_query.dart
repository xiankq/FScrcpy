import 'dart:convert';
import 'dart:typed_data';

import 'package:adb/adb.dart';
import 'package:scrcpy_connect/core/devices/device_connection.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 有界设备文本查询，共用旧版 shell 与 shell v2 的退出、取消及解码规则。
/// 只收集 stdout；stderr 同样计入预算，不把错误信息当作设备属性。
/// 调用方负责固定命令或参数转义，并在接纳结果前核对实际连接代次。
Future<String> readDeviceText(
  DeviceConnection connection,
  String command, {
  AdbCancellation? cancellation,
  Duration timeout = const Duration(seconds: 5),
  int maxBytes = 256 * 1024,
}) async {
  if (maxBytes <= 0) throw ArgumentError.value(maxBytes, 'maxBytes');
  cancellation?.check();
  adbTimeoutMillis(timeout);
  final ({Uint8List stdout, Uint8List stderr, int? exitCode}) result;
  try {
    result = await readDeviceShell(
      connection,
      command,
      cancellation: cancellation,
      timeout: timeout,
      maxBytes: maxBytes,
      onExit: (code) {
        if (code != null && code != 0) {
          throw RequestFailure(
            'query_unavailable',
            l10n.sysDeviceQueryUnavailable,
          );
        }
      },
    );
  } on RequestFailure catch (error) {
    if (error.code != 'result_unknown') rethrow;
    throw RequestFailure('query_unavailable', l10n.sysDeviceQueryInterrupted);
  }
  try {
    return utf8.decode(result.stdout);
  } on FormatException {
    throw RequestFailure('invalid_data', l10n.sysDeviceDataNotUtf8);
  }
}

/// 收集有界 shell 字节并核验完整终态；退出码和文字解码政策由调用者决定。
Future<({Uint8List stdout, Uint8List stderr, int? exitCode})> readDeviceShell(
  DeviceConnection connection,
  String command, {
  required Duration timeout,
  required int maxBytes,
  AdbCancellation? cancellation,
  void Function(int?)? onExit,
}) async {
  final stdout = BytesBuilder(copy: false), stderr = BytesBuilder(copy: false);
  var count = 0, terminal = false;
  int? exitCode;
  await for (final event in connection.client.shell(
    connection.device,
    command,
    cancellation: cancellation,
    timeout: timeout,
  )) {
    cancellation?.check();
    if (terminal) {
      throw RequestFailure('invalid_data', l10n.sysDeviceCommandDataAfterEnd);
    }
    count += event.bytes.length;
    if (count > maxBytes) {
      throw RequestFailure('byte_limit', l10n.sysDeviceCommandOutputLimit);
    }
    switch (event.channel) {
      case AdbShellChannel.stdout:
        stdout.add(event.bytes);
      case AdbShellChannel.stderr:
        stderr.add(event.bytes);
      case AdbShellChannel.exit:
        if (event.bytes.isNotEmpty) {
          throw RequestFailure(
            'invalid_data',
            l10n.sysDeviceExitReceiptInvalidBytes,
          );
        }
        exitCode = event.exitCode;
        onExit?.call(exitCode);
        terminal = true;
    }
  }
  cancellation?.check();
  if (!terminal) {
    throw RequestFailure('result_unknown', l10n.sysDeviceCommandNoFinalState);
  }
  return (
    stdout: stdout.takeBytes(),
    stderr: stderr.takeBytes(),
    exitCode: exitCode,
  );
}

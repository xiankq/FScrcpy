import 'package:fscrcpy/core/devices/models/remote_display.dart';
import 'package:fscrcpy/core/devices/remote_display_parser.dart';

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:adb/adb.dart';
import 'package:scrcpy/scrcpy.dart';
import 'package:fscrcpy/core/control/video_quality.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/devices/device_query.dart';
import 'package:fscrcpy/core/devices/models/scrcpy_query_result.dart';
import 'package:fscrcpy/core/devices/scrcpy_query_process.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:uuid/uuid.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

final class _ServerQueryJob {
  _ServerQueryJob(this.connection, this.cancellation, this.remote, this.query);
  final _ServerQuery query;
  final DeviceConnection connection;
  final AdbCancellation cancellation;
  final String remote;
  final settled = Completer<void>();
  AdbServiceSession? upload;
  Future<void>? uploadCompletion;
  void Function()? unsubscribe;
  ScrcpyQueryProcess? process;
  Future<void>? cleaning;
  bool cleaned = false;
}

enum _ServerQuery {
  displays('displays', 'list_displays', 128 * 1024),
  encoders('encoders', 'list_encoders', 512 * 1024),
  installedApps('apps', 'list_apps', 4 * 1024 * 1024);

  const _ServerQuery(this.pathName, this.option, this.maxBytes);
  final String pathName, option;
  String get label => this == displays
      ? l10n.controlDisplayList
      : this == encoders
      ? l10n.sysLinkQueryEncoders
      : l10n.sysLinkQueryApps;
  final int maxBytes;
  String get errorCode => this == displays
      ? 'displays_unavailable'
      : this == encoders
      ? 'encoder_probe'
      : 'apps_unavailable';
  String get cleanupCode => this == displays
      ? 'displays_cleanup_unconfirmed'
      : this == encoders
      ? 'encoder_probe_cleanup_unconfirmed'
      : 'apps_cleanup_unconfirmed';
}

/// 共享固定 scrcpy 清单查询的临时部署、真实执行和未确认清理。
/// 不拥有设备连接、窗口或画质策略；设备模块负责连接退休时排空及退出时关闭。
final class ScrcpyServerQueries {
  ScrcpyServerQueries({
    required Uint8List serverBytes,
    String Function()? newId,
    required this.timeout,
  }) : _server = Uint8List.fromList(serverBytes),
       _newId = newId ?? const Uuid().v4 {
    adbTimeoutMillis(timeout);
  }
  final Uint8List _server;
  final String Function() _newId;
  final Duration timeout;
  final _deployments = <_ServerQueryJob>{};
  final _jobs = <_ServerQueryJob>{};

  /// 按设备记下原连接关闭时没能删除的手机临时文件，经后继连接删除。
  final _residue = <String, Set<String>>{};
  final _residueCleaning = <String, Future<int>>{};
  bool _closed = false;
  Future<void>? _closing;

  Future<List<RemoteDisplay>> displays(
    DeviceConnection connection,
    AdbCancellation cancellation,
  ) async {
    final output = await _query(
      _ServerQuery.displays,
      connection,
      cancellation,
    );
    try {
      return parseRemoteDisplays(output);
    } on FormatException {
      _fail('displays_unavailable', l10n.controlDisplayUnavailable);
    }
  }

  Future<List<VideoEncoder>> encoders(
    DeviceConnection connection,
    AdbCancellation cancellation,
  ) => _query(
    _ServerQuery.encoders,
    connection,
    cancellation,
  ).then(_parseEncoders);

  /// 返回已安装应用；运行任务仍由互联服务读取，不能由此清单推断。
  Future<List<DeviceApp>> installedApps(
    DeviceConnection connection,
    AdbCancellation cancellation,
  ) => _query(
    _ServerQuery.installedApps,
    connection,
    cancellation,
  ).then(_parseApps);

  Future<String> _query(
    _ServerQuery query,
    DeviceConnection connection,
    AdbCancellation cancellation,
  ) {
    if (_closed) _fail('disposed', l10n.sysLinkScrcpyQueryClosed);
    cancellation.check();
    if (_server.isEmpty) {
      _fail(query.errorCode, l10n.sysLinkNoScrcpyServer(query.label));
    }
    final remote = '/data/local/tmp/interop-${query.pathName}-${_newId()}.jar';
    if (_deployments.any((job) => job.remote == remote)) {
      _fail(query.errorCode, l10n.sysLinkDeployIdentityInUse);
    }
    final job = _ServerQueryJob(connection, cancellation, remote, query);
    _jobs.add(job);
    _deployments.add(job);
    return _execute(job).whenComplete(() {
      // 同一取消令牌可属于多个查询；只能撤销本次实体，不能删掉后继登记。
      _jobs.remove(job);
      job.settled.complete();
    });
  }

  Future<void> _pushServer(_ServerQueryJob job) async {
    final AdbServiceSession session;
    try {
      session = await job.connection.client.services
          .sync(job.connection.device)
          .openPush(
            AdbPath(job.remote),
            maxBytes: _server.length,
            permissions: 384,
            timeout: timeout,
          );
    } catch (_) {
      // 未交付会话的关闭责任仍在 SDK；本对象没有句柄，不能擅自删除其可能仍在写入的路径。
      _deployments.remove(job);
      rethrow;
    }
    job.upload = session;
    // 创建不可丢弃；先持有迟到会话，再绑定可能已经撤销的令牌。
    job.unsubscribe = job.cancellation.onCancel(() {
      unawaited(session.close().catchError((Object _) {}));
    });
    Object? readFailure;
    try {
      job.cancellation.check();
      final reading =
          () async {
            int? transferred;
            await for (final event in session.events) {
              if (event.done) transferred = event.transferred;
            }
            return transferred;
          }().then<int?>(
            (value) => value,
            onError: (Object error, StackTrace stack) {
              readFailure = error;
              Error.throwWithStackTrace(error, stack);
            },
          );
      // 在写入等待期间也观察读取失败，实际错误仍由 await reading 报告。
      job.uploadCompletion = reading.then<void>(
        (_) {},
        onError: (Object _, StackTrace _) {},
      );
      await session.addStream(Stream.value(_server));
      await session.finish();
      final transferred = await reading;
      if (transferred != _server.length) {
        _fail(
          job.query == _ServerQuery.encoders
              ? 'encoder_probe_upload'
              : 'apps_upload',
          l10n.sysLinkUploadNoReceipt(job.query.label),
        );
      }
    } finally {
      if (readFailure != null) {
        // events 结束前已经尝试精确 close；失败后不能在同次查询中隐式重试并丢掉责任。
        _fail(
          job.query.cleanupCode,
          l10n.sysLinkUploadUnconfirmed('$readFailure'),
        );
      }
      await _releaseUpload(job);
    }
  }

  Future<void> _releaseUpload(_ServerQueryJob job) async {
    if (job.upload case final session?) {
      try {
        await session.close();
      } catch (error) {
        _fail(job.query.cleanupCode, l10n.sysLinkUploadCloseUnconfirmed(error));
      }
      await job.uploadCompletion;
      job.unsubscribe?.call();
      job.unsubscribe = null;
      job.upload = null;
      job.uploadCompletion = null;
    }
  }

  void cancelForConnection(DeviceConnection connection) {
    for (final job in _jobs.toList()) {
      if (identical(job.connection, connection)) job.cancellation.cancel();
    }
  }

  void cancel() {
    for (final job in _jobs.toList()) {
      job.cancellation.cancel();
    }
  }

  /// 原连接已关闭时，本机上传与进程句柄随连接断开回收，手机上的临时文件记为 [deviceId] 的残留，
  /// 不再经死链路重试；链路仍开着时失败保留原部署，由原连接重试。
  Future<void> stopForConnection(
    String deviceId,
    DeviceConnection connection,
  ) async {
    cancelForConnection(connection);
    await Future.wait([
      for (final job in _jobs.toList())
        if (identical(job.connection, connection)) job.settled.future,
    ]);
    try {
      await _cleanupFiles(connection);
    } catch (_) {
      if (!await connection.transportClosed()) rethrow;
      for (final job in _deployments.toList()) {
        if (!identical(job.connection, connection)) continue;
        _deployments.remove(job);
        (_residue[deviceId] ??= {}).add(job.remote);
      }
    }
  }

  /// 新连接准入后调用：经它删除同一台手机此前连接关闭时留下的临时文件，返回删除的个数。
  /// 失败的残留保留到下次连接，全部尝试后报告第一个失败。
  Future<int> cleanResidue(String deviceId, DeviceConnection connection) {
    if (_residueCleaning[deviceId] case final pending?) return pending;
    final paths = _residue[deviceId];
    if (_closed || paths == null || paths.isEmpty) return Future.value(0);
    final work = () async {
      var cleaned = 0;
      Object? failure;
      StackTrace? failureStack;
      for (final remote in paths.toList()) {
        try {
          await _removeRemote(connection, remote);
          paths.remove(remote);
          cleaned++;
        } catch (error, stack) {
          failure ??= error;
          failureStack ??= stack;
        }
      }
      if (paths.isEmpty) _residue.remove(deviceId);
      if (failure != null) Error.throwWithStackTrace(failure, failureStack!);
      return cleaned;
    }();
    return _residueCleaning[deviceId] = work.whenComplete(() {
      _residueCleaning.remove(deviceId);
    });
  }

  Future<void> close() {
    if (_closing case final pending?) return pending;
    _closed = true;
    cancel();
    final result = () async {
      await Future.wait(_jobs.map((job) => job.settled.future).toList());
      await Future.wait(
        _residueCleaning.values.map(
          (work) => work.then<void>((_) {}, onError: (Object _) {}),
        ),
      );
      Object? failure;
      StackTrace? failureStack;
      for (final job in _deployments.toList()) {
        try {
          await _cleanupDeployment(job);
        } catch (error, stack) {
          failure ??= error;
          failureStack ??= stack;
        }
      }
      if (failure != null) Error.throwWithStackTrace(failure, failureStack!);
    }();
    return _closing = result.catchError((Object error, StackTrace stack) {
      _closing = null;
      Error.throwWithStackTrace(error, stack);
    });
  }

  Future<String> _execute(_ServerQueryJob job) async {
    await _pushServer(job);
    job.cancellation.check();
    final process = job.process = ScrcpyQueryProcess(
      connection: job.connection,
      jarPath: job.remote,
      option: job.query.option,
      maxBytes: job.query.maxBytes,
      timeout: timeout,
    );
    final ScrcpyQueryResult result;
    try {
      result = await process.run(job.cancellation);
    } finally {
      // 读取失败也必须回到同一精确进程；无法确认时仍保留部署和原句柄供停止重试。
      await _cleanupDeployment(job);
    }
    if (result.exitCode != 0) {
      _fail(
        job.query == _ServerQuery.encoders
            ? 'shell_failed'
            : job.query.errorCode,
        l10n.sysLinkQueryCommandUnconfirmed(job.query.label),
      );
    }
    final String output;
    try {
      output = utf8.decode(result.stdout);
    } on FormatException {
      _fail(job.query.errorCode, l10n.sysLinkListNotUtf8);
    }
    return output;
  }

  List<VideoEncoder> _parseEncoders(String output) {
    if (!output.contains('List of video encoders:')) {
      _fail('encoder_probe', l10n.sysLinkEncoderListUnrecognized);
    }
    final entries = <VideoEncoder>[];
    final seen = <String>{};
    for (final line in const LineSplitter().convert(output)) {
      if (!line.contains('--video-codec=')) continue;
      final codec = RegExp(r'--video-codec=([A-Za-z0-9]+)(?:\s|$)')
          .firstMatch(line)?[1];
      final encoder = RegExp(r'--video-encoder=([A-Za-z0-9_.-]+)(?:\s|$)')
          .firstMatch(line)?[1];
      if (codec == null ||
          !ScrcpyVideoCodec.values.any((value) => value.name == codec) ||
          encoder == null ||
          encoder.length > 256) {
        _fail('encoder_probe', l10n.sysLinkEncoderEntryInvalid);
      }
      if (seen.add('$codec/$encoder')) {
        entries.add(
          VideoEncoder(
            codec: VideoCodec.values.byName(codec),
            name: encoder,
            hardware: line.contains('(hw)')
                ? true
                : line.contains('(sw)')
                ? false
                : null,
          ),
        );
      }
      if (entries.length > 1024) {
        _fail('encoder_probe', l10n.sysLinkEncoderListTooLarge);
      }
    }
    return entries;
  }

  Future<void> _cleanupFiles(DeviceConnection connection) async {
    Object? failure;
    StackTrace? failureStack;
    for (final job in _deployments.toList()) {
      if (!identical(job.connection, connection)) continue;
      try {
        await _cleanupDeployment(job);
      } catch (error, stack) {
        failure ??= error;
        failureStack ??= stack;
      }
    }
    if (failure != null) Error.throwWithStackTrace(failure, failureStack!);
  }

  Future<void> _cleanupDeployment(_ServerQueryJob job) {
    if (job.cleaned) return Future.value();
    if (job.cleaning case final pending?) return pending;
    return job.cleaning = _cleanupDeploymentResources(job)
        .catchError((Object error, StackTrace stack) {
          job.cleaning = null;
          Error.throwWithStackTrace(error, stack);
        });
  }

  Future<void> _cleanupDeploymentResources(_ServerQueryJob job) async {
    await _releaseUpload(job);
    if (job.process case final process?) {
      try {
        await process.close();
      } catch (error) {
        _fail(
          job.query.cleanupCode,
          l10n.sysLinkQueryNotReclaimed(job.query.label, error),
        );
      }
      job.process = null;
    }
    await _removeRemote(job.connection, job.remote);
    job.cleaned = true;
    _deployments.remove(job);
  }

  Future<void> _removeRemote(DeviceConnection connection, String remote) async {
    // 经典 shell 的正常 EOF 没有协议退出码；固定删除命令另取真实退出回执。
    // 等待完整终态与流结束，不能仅凭输出中的成功字样释放部署责任。
    final marker = '__INTEROP_QUERY_REMOVE_${const Uuid().v4()}__:';
    final result = await readDeviceShell(
      connection,
      'rm -f -- ${_quote(remote)}; __query_remove_status=\$?; '
      'printf ${_quote('\n$marker%s\n')} "\$__query_remove_status"; '
      'exit "\$__query_remove_status"',
      maxBytes: 8192,
      timeout: timeout,
    );
    final output = latin1.decode(result.stdout);
    final receipt = RegExp('^\n${RegExp.escape(marker)}(0|[1-9][0-9]{0,2})\n\$')
        .firstMatch(output);
    final status = receipt == null ? null : int.tryParse(receipt[1]!);
    if (receipt == null ||
        receipt.end != output.length ||
        status == null ||
        status > 255 ||
        result.exitCode != null && result.exitCode != status) {
      _fail('result_unknown', l10n.sysLinkTempFileDeleteUnknown);
    }
    if (status != 0) {
      _fail('shell_failed', l10n.sysLinkTempFileDeleteUnconfirmed);
    }
  }
}

List<DeviceApp> _parseApps(String output) {
  if (!output.contains('List of apps:')) {
    _fail('apps_unavailable', l10n.sysLinkAppListUnparsable);
  }
  final apps = <DeviceApp>[];
  ({bool system, String name})? pending;
  final package = RegExp(
    r'^[A-Za-z_][A-Za-z0-9_]*(?:\.[A-Za-z_][A-Za-z0-9_]*)*$',
  );
  bool validPackage(String value) =>
      value.length <= 230 && package.hasMatch(value);
  for (final line in const LineSplitter().convert(output)) {
    final trimmed = line.trim();
    if (trimmed.startsWith('* ') || trimmed.startsWith('- ')) {
      final system = trimmed.startsWith('*');
      final rest = trimmed.substring(2);
      final inline = RegExp(r'^(.*)\s(\S+)$').firstMatch(rest);
      if (inline != null &&
          inline[2]!.contains('.') &&
          validPackage(inline[2]!)) {
        apps.add(
          DeviceApp(
            name: inline[1]!.trim(),
            packageName: inline[2]!,
            system: system,
          ),
        );
        pending = null;
      } else {
        pending = (system: system, name: rest);
      }
    } else if (pending case final previous?) {
      pending = null;
      if (validPackage(trimmed)) {
        apps.add(
          DeviceApp(
            name: previous.name,
            packageName: trimmed,
            system: previous.system,
          ),
        );
      }
    }
  }
  return apps;
}

String _quote(String value) {
  if (value.contains('\x00')) {
    _fail('invalid_argument', l10n.sysLinkShellArgInvalid);
  }
  return "'${value.replaceAll("'", "'\\''")}'";
}

Never _fail(String code, String message) => throw RequestFailure(code, message);

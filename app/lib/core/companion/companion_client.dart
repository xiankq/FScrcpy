import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:adb/adb.dart';
import 'package:fscrcpy/core/companion/companion_exception.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/companion/companion_process.dart';
import 'package:fscrcpy/core/companion/models/companion_config.dart';
import 'package:fscrcpy/core/companion/models/companion_deployment_identity.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/utils/shell_quote.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

export 'package:fscrcpy/core/companion/companion_process.dart'
    show cleanupCompanionDeployment;

final class _Request {
  _Request(this.id, this.bytes, this.mutation);
  final String id;
  final Uint8List bytes;
  final bool mutation;
  final completion = Completer<Object?>();
  bool sent = false, written = false;
  Timer? timer;
  void Function()? unsubscribe;
}

/// 一次精确连接上的部署与 RPC 所有者；构造后即由调用者负责 finally close。
/// start 失败也保留本对象，以便重试关闭；close 不断开共享 ADB 连接。
/// 事件为单订阅、无历史重放；暂停期间有界缓存，溢出使本连接失败而非静默丢事实。
final class CompanionClient {
  CompanionClient({
    required this.connection,
    required Uint8List serverBytes,
    required this.config,
  }) : _serverBytes = Uint8List.fromList(serverBytes) {
    config.validate();
    if (serverBytes.isEmpty) throw ArgumentError('已核验的互联服务 JAR 不能为空。');
    _ready.future.ignore();
    _events = StreamController<Map<String, Object?>>(
      sync: true,
      onPause: () => _eventsPaused = true,
      onResume: () {
        _eventsPaused = false;
        _flushEvents();
      },
      onCancel: () {
        _queuedEvents.clear();
      },
    );
  }
  final DeviceConnection connection;
  final CompanionConfig config;
  final Uint8List _serverBytes;
  final _lifetime = AdbCancellation();
  final _sessionCancellation = <void Function()>[];
  final _pending = <String, _Request>{};
  final _mediaOperations = <String, String?>{};
  final _mediaCancellations = <String, String>{};
  final _mediaShutdowns = <String>{};
  final _queuedEvents = Queue<Map<String, Object?>>();
  late final StreamController<Map<String, Object?>> _events;
  final _ready = Completer<Map<String, Object?>>();
  Future<Map<String, Object?>>? _starting;
  Future<void>? _closing, _rpcReader, _shellDrain;
  Future<void> _writeTail = Future.value();
  AdbServiceSession? _upload, _process, _socket;
  Future<void>? _uploadCompletion;
  StreamIterator<Uint8List>? _shellLines;
  CompanionDeploymentIdentity? _identity;
  String? _jar;
  Object? _failure;
  Object? _eventFailure;
  bool _closed = false, _started = false, _eventsPaused = false;
  bool _launchIssued = false;
  bool _eventsFinished = false;
  bool _detached = false;
  bool get _mediaMayExist => _mediaOperations.isNotEmpty;
  Stream<Map<String, Object?>> get events => _events.stream;
  CompanionDeploymentIdentity? get deploymentIdentity => _identity;

  /// 传输已由调用方核实 closed；只排空本机，精确远端身份仍须持久移交。
  Future<void> detachClosedConnection() async {
    _detached = true;
    await _closing?.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    _closing = null;
    await close();
  }

  static String _randomHex(int bytes) {
    final random = Random.secure();
    return List.generate(
      bytes,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  static String _operationId() {
    final hex = _randomHex(16);
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  void _check() {
    if (_closed) {
      throw CompanionException('closed', l10n.coreCompanionAdmissionStopped);
    }
    if (_failure case final failure?) throw failure;
  }

  /// 上传调用方已核验的字节；只接受认证后 protocol=1、uid=2000 的启动事实。
  Future<Map<String, Object?>> start({AdbCancellation? cancellation}) {
    _check();
    cancellation?.check();
    return _starting ??= _start(cancellation);
  }

  Future<Map<String, Object?>> _start(AdbCancellation? cancellation) async {
    // 在任何异步失败前安装处理器，仍由实际 await 报告原错误。
    _ready.future.ignore();
    final unsubscribe = cancellation?.onCancel(_lifetime.cancel);
    final deadline = Timer(
      config.startupTimeout,
      () => _fault(
        CompanionException('timeout', l10n.coreCompanionStartupTimedOut),
      ),
    );
    try {
      final socketName = 'interop-companion-${_randomHex(16)}';
      final secret = _randomHex(32);
      final jar = _jar = '/data/local/tmp/$socketName.jar';
      _lifetime.check();
      await _pushServer(jar);
      _check();
      _lifetime.check();
      _launchIssued = true;
      _process = await connection.client.services.exec(
        connection.device,
        companionLaunchCommand(jar, socketName, secret),
        timeout: config.sessionTimeout,
      );
      _watch(_process!);
      _lifetime.check();
      _shellLines = StreamIterator(
        _companionLines(
          _process!.events.map((event) => event.bytes),
          maximumBytes: 8192,
        ),
      );
      var startupBytes = 0;
      var ready = false;
      while (await _shellLines!.moveNext()) {
        final bytes = _shellLines!.current;
        startupBytes += bytes.length + 1;
        if (startupBytes > 8192) {
          throw CompanionException(
            'companion_startup',
            l10n.coreCompanionStartupOutputTooLarge,
          );
        }
        final line = utf8.decode(bytes);
        if (_identity == null) {
          final match = RegExp(r'^__INTEROP_PID__([0-9]+):([0-9]+)$')
              .firstMatch(line);
          if (match == null) {
            throw CompanionException(
              'process_identity',
              l10n.coreCompanionStartupIdMissing,
            );
          }
          _identity = CompanionDeploymentIdentity(
            pid: int.parse(match[1]!),
            started: int.parse(match[2]!),
            jarPath: jar,
          );
        } else if (line == 'INTEROP_COMPANION_READY ${_identity!.pid}') {
          ready = true;
          break;
        }
      }
      if (!ready) {
        throw CompanionException(
          'companion_startup',
          l10n.coreCompanionNoStartupReceipt,
        );
      }
      _shellDrain = _drainShell();
      _check();
      _lifetime.check();
      _socket = await connection.client.services.connectSocket(
        connection.device,
        AdbSocket.localAbstract(socketName),
        timeout: config.sessionTimeout,
      );
      _watch(_socket!);
      _lifetime.check();
      _rpcReader = _readMessages();
      await _socket!.write(
        Uint8List.fromList(utf8.encode('${jsonEncode({'token': secret})}\n')),
      );
      final initial = await _ready.future;
      _check();
      _lifetime.check();
      _started = true;
      return initial;
    } catch (error, stack) {
      _fault(error);
      Error.throwWithStackTrace(error, stack);
    } finally {
      deadline.cancel();
      unsubscribe?.call();
    }
  }

  Future<void> _pushServer(String jar) async {
    // 创建不可提前放弃：先保存迟到句柄，再绑定已可能撤销的 lifetime。
    final session = _upload = await connection.client.services
        .sync(connection.device)
        .openPush(
          AdbPath(jar),
          maxBytes: _serverBytes.length,
          permissions: 420,
          timeout: config.startupTimeout,
        );
    _watch(session);
    try {
      _lifetime.check();
      final reading = () async {
        int? transferred;
        await for (final event in session.events) {
          if (event.done) transferred = event.transferred;
        }
        if (transferred != _serverBytes.length) {
          throw CompanionException(
            'server_integrity',
            l10n.coreCompanionUploadIncomplete,
          );
        }
      }();
      // 读写并行，立即观察读取错误；原错误仍由下面的 await 呈现。
      _uploadCompletion = reading.then<void>((_) {}, onError: (Object _) {});
      await session.addStream(Stream.value(_serverBytes));
      await session.finish();
      await reading;
    } finally {
      await _releaseUpload();
    }
  }

  Future<void> _releaseUpload() async {
    if (_upload case final session?) {
      try {
        await session.close();
      } catch (error) {
        // 关闭失败仍保留原 session；后续 close 只重试此精确操作。
        throw CompanionException(
          'cleanup_unconfirmed',
          l10n.coreCompanionUploadCloseUnconfirmed(error),
        );
      }
      await _uploadCompletion;
      _upload = null;
      _uploadCompletion = null;
    }
  }

  void _watch(AdbServiceSession session) {
    // 先保存精确句柄再绑定撤销；创建迟到后的清理失败仍由本对象重试。
    _sessionCancellation.add(
      _lifetime.onCancel(() {
        unawaited(session.close().catchError((Object _) {}));
      }),
    );
  }

  Future<void> _drainShell() async {
    try {
      while (await _shellLines!.moveNext()) {
        /* 启动后日志不持久保留。 */
      }
      if (!_lifetime.isCancelled) {
        _fault(
          CompanionException('disconnected', l10n.coreCompanionProcessEnded),
        );
      }
    } catch (error) {
      if (!_lifetime.isCancelled) _fault(error);
    }
  }

  Future<void> _readMessages() async {
    try {
      await for (final frame in _companionLines(
        _socket!.events.map((event) => event.bytes),
        maximumBytes: config.maximumMessageBytes,
      )) {
        _receive(
          frame.length < _isolateDecodeBytes
              ? _companionMessage(frame)
              : await _companionMessageInBackground(frame),
        );
      }
      if (!_lifetime.isCancelled) {
        _fault(
          CompanionException('disconnected', l10n.coreCompanionDisconnected),
        );
      }
    } catch (error) {
      if (!_lifetime.isCancelled) _fault(error);
    }
  }

  void _receive(Map<String, Object?> message) {
    if (message['event'] == 'ready') {
      if (_ready.isCompleted ||
          message['protocol'] is! int ||
          message['uid'] is! int ||
          message['protocol'] != 1 ||
          message['uid'] != 2000) {
        throw CompanionException(
          'protocol_error',
          l10n.coreCompanionProtocolMismatch,
        );
      }
      _ready.complete(message);
      return;
    }
    if (message['requestId'] case final String id) {
      final request = _pending[id];
      if (request == null &&
          !_mediaOperations.containsKey(id) &&
          !_mediaCancellations.containsKey(id) &&
          !_mediaShutdowns.contains(id)) {
        return;
      }
      if (message['error'] case final Map<Object?, Object?> error) {
        final code = error['code'], reason = error['message'];
        if (code is! String || reason is! String) {
          throw CompanionException(
            'protocol_error',
            l10n.coreCompanionErrorReceiptInvalid,
          );
        }
        // 远端媒体错误在回收后发送；唯一保留未知存活事实的错误是此代码。
        final mediaReaped =
            _mediaOperations.containsKey(id) && code != 'media_cleanup_unknown';
        if (mediaReaped) _mediaOperations.remove(id);
        _mediaCancellations.remove(id);
        _mediaShutdowns.remove(id);
        if (request != null) {
          _finish(
            request,
            // 手机端的 message 是中文诊断文字；给用户看的说明按错误码在本机生成。
            error: CompanionException(
              code,
              failureCodeMessage(
                code,
                fallback: l10n.coreCompanionRequestIncomplete(code),
              ),
              mediaReaped: mediaReaped,
            ),
          );
        }
      } else if (message.containsKey('result')) {
        // MediaJobs 仅在子进程已退出后回复成功；迟到回执也能结清原清理责任，
        // 但不能重新完成已取消的调用或发布旧结果。
        _mediaOperations.remove(id);
        final operation = _mediaCancellations.remove(id);
        final shutdown = _mediaShutdowns.remove(id);
        if (message['result'] case Map<Object?, Object?> result
            when result['reaped'] == true) {
          if (shutdown) {
            _mediaOperations.clear();
            _mediaCancellations.clear();
          } else if (operation != null) {
            _mediaOperations.removeWhere((_, value) => value == operation);
          }
        }
        if (request != null) _finish(request, result: message['result']);
      } else {
        throw CompanionException(
          'protocol_error',
          l10n.coreCompanionResultReceiptMissing,
        );
      }
    } else if (message['event'] is String) {
      if (_closed) return;
      if (!_events.hasListener) return;
      if (_eventsPaused) {
        if (_queuedEvents.length >= config.maximumQueuedEvents) {
          throw CompanionException(
            'event_limit',
            l10n.coreCompanionEventsTooSlow,
          );
        }
        _queuedEvents.add(message);
      } else {
        _events.add(message);
      }
    } else {
      throw CompanionException(
        'protocol_error',
        l10n.coreCompanionMessageTypeInvalid,
      );
    }
  }

  void _flushEvents() {
    while (!_eventsPaused && _queuedEvents.isNotEmpty) {
      _events.add(_queuedEvents.removeFirst());
    }
    if (_eventsFinished && _queuedEvents.isEmpty && !_events.isClosed) {
      if (_eventFailure case final error? when _events.hasListener) {
        _events.addError(error);
      }
      unawaited(_events.close());
    }
  }

  /// mutation 由业务调用者明确声明；未知副作用不会自动重放。
  Future<Object?> request(
    String command,
    Map<String, Object?> parameters, {
    required bool mutation,
    AdbCancellation? cancellation,
  }) {
    _check();
    if (!_started) {
      throw CompanionException('not_started', l10n.coreCompanionNotStarted);
    }
    return _request(command, parameters, mutation, cancellation);
  }

  Future<Object?> _request(
    String command,
    Map<String, Object?> parameters,
    bool mutation,
    AdbCancellation? cancellation, {
    bool allowClosing = false,
  }) {
    cancellation?.check();
    if (command.isEmpty || command.contains('\u0000')) {
      throw ArgumentError('无效命令。');
    }
    if (_pending.length >= config.maximumPendingRequests) {
      throw CompanionException('busy', l10n.coreCompanionTooManyRequests);
    }
    final id = _randomHex(16);
    final bytes = utf8.encode(
      jsonEncode({...parameters, 'command': command, 'requestId': id}),
    );
    if (bytes.length > config.maximumMessageBytes) {
      throw CompanionException(
        'input_limit',
        l10n.coreCompanionRequestTooLarge,
      );
    }
    final request = _Request(id, Uint8List.fromList([...bytes, 10]), mutation);
    final operation = parameters['operationId'];
    _pending[id] = request;
    request.unsubscribe = cancellation?.onCancel(
      () => _abandon(request, 'cancelled'),
    );
    request.timer = Timer(config.requestTimeout, () {
      final incompleteWrite = request.sent && !request.written;
      _abandon(request, 'timeout');
      if (incompleteWrite) {
        _fault(
          CompanionException('timeout', l10n.coreCompanionWriteIncomplete),
        );
      }
    });
    final write = _writeTail.then((_) async {
      if (request.completion.isCompleted) return;
      if (_failure != null || (_closed && !allowClosing)) {
        _abandon(request, 'disconnected');
        return;
      }
      request.sent = true;
      if (command == 'media.stat' || command == 'media.thumbnail') {
        _mediaOperations[id] = operation is String ? operation : null;
      } else if (command == 'media.thumbnail.cancel' && operation is String) {
        _mediaCancellations[id] = operation;
      } else if (command == 'media.shutdown') {
        _mediaShutdowns.add(id);
      }
      try {
        // 单个服务写入上限为 64 KiB；同一帧发出后始终完成它，避免取消制造半帧。
        for (var offset = 0; offset < request.bytes.length; offset += 65536) {
          final end = min(offset + 65536, request.bytes.length);
          await _socket!.write(
            Uint8List.sublistView(request.bytes, offset, end),
          );
        }
        request.written = true;
      } catch (error) {
        _fault(error);
      }
    });
    _writeTail = write.then<void>(
      (_) {},
      onError: (Object error) {
        _fault(error);
      },
    );
    return request.completion.future;
  }

  void _finish(_Request request, {Object? result, Object? error}) {
    if (request.completion.isCompleted) return;
    _pending.remove(request.id);
    request.timer?.cancel();
    request.unsubscribe?.call();
    if (error == null) {
      request.completion.complete(result);
    } else {
      request.completion.completeError(error);
    }
  }

  void _abandon(_Request request, String code) => _finish(
    request,
    error: CompanionException(
      request.sent && request.mutation ? 'result_unknown' : code,
      request.sent && request.mutation
          ? l10n.coreCompanionActionResultUnknown
          : l10n.coreCompanionRequestIncomplete(code),
    ),
  );
  void _fault(Object error) {
    if (_failure != null) return;
    _failure = error;
    if (!_ready.isCompleted) _ready.completeError(error);
    for (final request in _pending.values.toList()) {
      _abandon(request, 'disconnected');
    }
    _lifetime.cancel();
    _eventFailure = error;
    _eventsFinished = true;
    _flushEvents();
  }

  /// 同步停止新准入；断线移交保留远端身份，其余关闭须确认精确进程退出。
  Future<void> close() {
    if (_closing case final pending?) return pending;
    _closed = true;
    return _closing = _close().catchError((Object error, StackTrace stack) {
      _closing = null;
      Error.throwWithStackTrace(error, stack);
    });
  }

  Future<void> _close() async {
    // start 尚在等待时必须先取消，随后仍等待真实迟到返回并保留其资源。
    if (!_started) {
      _fault(CompanionException('closed', l10n.coreCompanionStartupClosed));
    }
    await _starting?.then<void>((_) {}, onError: (Object _) {});
    Object? failure;
    StackTrace? trace;
    Future<void> release(Future<void> Function() action) async {
      try {
        await action();
      } catch (error, stack) {
        failure ??= error;
        trace ??= stack;
      }
    }

    // 撤销普通请求，但保留完整写入中的帧和认证通道供精确 shutdown 使用。
    for (final request in _pending.values.toList()) {
      _abandon(request, 'cancelled');
    }
    await release(_releaseUpload);
    if (_mediaMayExist && _socket != null && _failure == null) {
      try {
        // 子进程关闭属于部署机制；不安装任何观察或通知产品策略。
        final result = await _request(
          'media.shutdown',
          {'operationId': _operationId()},
          false,
          null,
          allowClosing: true,
        );
        if (result is! Map<Object?, Object?> || result['reaped'] != true) {
          throw CompanionException(
            'cleanup_unconfirmed',
            l10n.coreCompanionChildNotExited,
          );
        }
        _mediaOperations.clear();
        _mediaCancellations.clear();
      } catch (error) {
        if (_socket != null && _failure == null && !_lifetime.isCancelled) {
          // 有效失败回执或未损坏通道上的超时不能夺走下一次确认机会。
          throw CompanionException(
            'cleanup_unconfirmed',
            l10n.coreCompanionMediaChildNotExited(error),
          );
        }
        // 通道实际失效后仍继续核验主进程；下方单独保留子进程未知事实。
      }
    }
    _lifetime.cancel();
    for (final request in _pending.values.toList()) {
      _abandon(request, 'cancelled');
    }
    if (_socket case final socket?) {
      await release(() async {
        await socket.close();
        _socket = null;
      });
    }
    if (_process case final process?) {
      await release(() async {
        await process.close();
        _process = null;
      });
    }
    await release(() async {
      await _shellLines?.cancel();
    });
    await release(() async {
      await _writeTail;
      await _rpcReader;
      await _shellDrain;
    });
    // 本机流清理失败时不继续删除远端输入，精确对象保留供下次关闭。
    if (failure == null && !_detached) {
      if (_identity case final identity?) {
        await release(() async {
          if (_mediaMayExist) {
            await stopCompanionProcess(
              connection,
              identity,
              timeout: config.cleanupTimeout,
            );
            return; // 主进程已退出也不删除子进程仍可能需要的 JAR。
          }
          await cleanupCompanionDeployment(
            connection,
            identity,
            timeout: config.cleanupTimeout,
          );
          _identity = null;
          _jar = null;
        });
      } else if (_jar case final jar?) {
        await release(() async {
          // 未取得进程身份时，仅能确认上传路径删除，不能假称 Java 已经退出。
          if (_launchIssued) {
            throw CompanionException(
              'cleanup_unconfirmed',
              l10n.coreCompanionProcessIdentityMissing,
            );
          }
          final result = await companionShell(
            connection,
            'rm -f -- ${shellQuote(jar)} && print -r -- removed',
            timeout: config.cleanupTimeout,
          );
          if (result.trim() != 'removed') {
            throw CompanionException(
              'cleanup_unconfirmed',
              l10n.coreCompanionDeploymentNotRemoved,
            );
          }
          _jar = null;
        });
      }
    }
    if (_mediaMayExist ||
        _detached && (_launchIssued || _jar != null) && _identity == null) {
      failure ??= CompanionException(
        'cleanup_unconfirmed',
        l10n.coreCompanionPhoneTasksNotExited,
      );
      trace ??= StackTrace.current;
    }
    if (failure != null) Error.throwWithStackTrace(failure!, trace!);
    for (final unsubscribe in _sessionCancellation) {
      unsubscribe();
    }
    _sessionCancellation.clear();
    _mediaCancellations.clear();
    _mediaShutdowns.clear();
    _eventsFinished = true;
    _flushEvents();
  }
}

/// 按字节限制单帧；不先把无换行输入解码为无界字符串。
Stream<Uint8List> _companionLines(
  Stream<Uint8List> chunks, {
  required int maximumBytes,
}) async* {
  final pending = BytesBuilder(copy: false);
  await for (final chunk in chunks) {
    var start = 0;
    for (var index = 0; index < chunk.length; index++) {
      if (chunk[index] != 10) continue;
      if (pending.length + index - start > maximumBytes) {
        throw CompanionException(
          'protocol_error',
          l10n.coreCompanionMessageTooLarge,
        );
      }
      pending.add(chunk.sublist(start, index));
      yield pending.takeBytes();
      start = index + 1;
    }
    if (pending.length + chunk.length - start > maximumBytes) {
      throw CompanionException(
        'protocol_error',
        l10n.coreCompanionMessageTooLarge,
      );
    }
    pending.add(chunk.sublist(start));
  }
  if (pending.isNotEmpty) {
    throw CompanionException(
      'protocol_error',
      l10n.coreCompanionMessageTruncated,
    );
  }
}

/// 应用图标等大回执（Base64 图片可达数百 KB）在后台 isolate 解析，不占界面线程的帧时间。
/// 小消息解析很快，起 isolate 反而更慢。
const _isolateDecodeBytes = 64 * 1024;

// 顶层函数：闭包只捕获 frame，不会把客户端状态带进 isolate 消息。
Future<Map<String, Object?>> _companionMessageInBackground(Uint8List frame) =>
    Isolate.run(() => _companionMessage(frame));

Map<String, Object?> _companionMessage(Uint8List frame) {
  try {
    final value = jsonDecode(utf8.decode(frame));
    if (value is! Map<String, dynamic>) throw const FormatException();
    return Map<String, Object?>.unmodifiable(value);
  } on FormatException {
    throw CompanionException('protocol_error', l10n.coreCompanionInvalidJson);
  }
}

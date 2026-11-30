import 'dart:async';

import 'package:fscrcpy/core/control/remote_control.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/recovery/models/runtime_snapshot.dart';
import 'package:fscrcpy/core/recovery/models/recovery_event.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

/// 精确的 UP/CANCEL 仅清理已有输入租约；状态未知时仍允许释放。
bool needsVerifiedControl(ControlTarget target, ControlAction action) =>
    !(action.isRelease && target.sessionId?.isNotEmpty == true);

/// 传输出现缺口后替换事件投影；快照携带核心发布水位，较旧排队事件不能覆盖它。
class StateRecovery {
  StateRecovery({
    required this.read,
    required this.emit,
    required this.isDisposed,
    this.timeout = const Duration(seconds: 12),
    Timer Function(Duration delay, void Function() run)? schedule,
  }) : _schedule = schedule ?? Timer.new;

  final Future<RuntimeSnapshot> Function(bool Function() current) read;
  final void Function(RecoveryEvent event) emit;
  final bool Function() isDisposed;
  final Duration timeout;

  /// 核验失败后按退避自动重试；门禁保持关闭，界面显示「正在自动重试」并可立即重试。
  final Timer Function(Duration delay, void Function() run) _schedule;
  static const _retryInitial = Duration(seconds: 1);
  static const _retryMax = Duration(seconds: 30);
  Timer? _retry;
  int _failures = 0;
  Future<RuntimeSnapshot>? _running;
  int _epoch = 0, _watermark = -1, _observed = -1, _gaps = 0;
  int _localRevision = 0;
  bool _pending = false, _disposed = false;

  bool get pending => _pending;
  bool get hasSnapshot => _watermark >= 0;

  void requireVerifiedState() {
    if (_disposed || isDisposed()) {
      throw RequestFailure('disposed', l10n.coreRecoveryClosed);
    }
    if (_pending) {
      throw RequestFailure('state_unverified', l10n.coreRecoveryVerifying);
    }
  }

  /// 本地业务变化没有原生序列；恢复期间发生变化时必须重读组合快照。
  void noteLocalStateChange() {
    if (!_disposed && !isDisposed()) _localRevision++;
  }

  /// 事件缺口作废在途读取；重复报告共用同一恢复任务。
  void reportGap() {
    if (_disposed || isDisposed()) return;
    _gaps++;
    unawaited(
      refresh().then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    );
  }

  /// 只接受越过已核验水位的事件；呈现帧不推进业务水位。
  bool accept({required int? sequence, bool telemetry = false}) {
    if (_disposed || isDisposed()) return false;
    if (sequence == null || sequence < 0) {
      reportGap();
      return false;
    }
    if (!telemetry && sequence > _observed) _observed = sequence;
    return !_pending && sequence > _watermark;
  }

  Future<RuntimeSnapshot> refresh() {
    if (_disposed || isDisposed()) {
      return Future.error(RequestFailure('cancelled', l10n.coreRecoveryEnded));
    }
    if (_running case final existing?) return existing;
    _retry?.cancel();
    _retry = null;
    _pending = true;
    final epoch = ++_epoch;
    final result = Completer<RuntimeSnapshot>();
    _running = result.future;
    // 先保存操作再发布事件，同步监听者可能立即重试。
    unawaited(_recover(epoch, result));
    return result.future;
  }

  Future<void> _recover(int epoch, Completer<RuntimeSnapshot> result) async {
    bool current() => !_disposed && !isDisposed() && _epoch == epoch;
    try {
      emit(const RecoveryStarted());
      if (!current()) {
        throw RequestFailure('cancelled', l10n.coreRecoveryEnded);
      }
      for (var attempt = 0; attempt < 4; attempt++) {
        final gaps = _gaps;
        final localRevision = _localRevision;
        final snapshot = await read(current).timeout(timeout);
        if (!current()) {
          throw RequestFailure('cancelled', l10n.coreRecoveryEnded);
        }
        final sequence = snapshot.sequence;
        if (sequence < _watermark) {
          throw RequestFailure(
            'invalid_snapshot',
            l10n.coreRecoverySnapshotStale,
          );
        }
        if (gaps != _gaps ||
            localRevision != _localRevision ||
            sequence < _observed) {
          continue;
        }
        final previousWatermark = _watermark;
        _watermark = sequence;
        _pending = false;
        // 监听者此时可恢复仍持有的可见呈现；核验过程中不能准入恢复。
        try {
          emit(RecoveryCompleted(snapshot));
        } catch (_) {
          // 回执未完成交付不能视为核验成功，亦不能推进快照水位。
          _watermark = previousWatermark;
          rethrow;
        }
        if (identical(_running, result.future)) _running = null;
        _failures = 0;
        result.complete(snapshot);
        return;
      }
      throw RequestFailure('state_busy', l10n.coreRecoveryBusy);
    } catch (error, stack) {
      if (current()) {
        // 使超时读取失效，防止它释放迟到的所有者。
        _epoch++;
        _pending = true;
        _running = null;
        try {
          emit(RecoveryFailed('$error'));
        } catch (_) {
          // 失败通知再次抛错时仍须以原始失败结算，不能留下悬空操作。
        }
        _scheduleRetry();
      }
      if (identical(_running, result.future)) _running = null;
      result.completeError(error, stack);
    }
  }

  void _scheduleRetry() {
    _retry?.cancel();
    var delay = _retryInitial * (1 << _failures.clamp(0, 5));
    if (delay > _retryMax) delay = _retryMax;
    _failures++;
    _retry = _schedule(delay, () {
      _retry = null;
      if (_disposed || isDisposed() || !_pending || _running != null) return;
      // 失败已通过 RecoveryFailed 发布；下一次失败会再安排重试。
      unawaited(
        refresh().then<void>((_) {}, onError: (Object _, StackTrace _) {}),
      );
    });
  }

  void dispose() {
    _disposed = true;
    _epoch++;
    _retry?.cancel();
    _retry = null;
  }
}

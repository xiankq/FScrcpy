import 'dart:async';

import 'package:adb/adb.dart';

/// 先进先出的在途名额：最多 [limit] 个操作同时进行，其余排队。排队中的操作取消时离队，
/// 不占名额，并抛出取消令牌的取消错误。
final class RequestSlots {
  RequestSlots(this.limit) : assert(limit > 0);

  final int limit;
  int _active = 0;
  final _waiting = <Completer<bool>>[];

  /// 没有在途与排队的操作。
  bool get idle => _active == 0 && _waiting.isEmpty;

  Future<T> run<T>(
    Future<T> Function() action, {
    AdbCancellation? cancellation,
  }) async {
    await _acquire(cancellation);
    try {
      return await action();
    } finally {
      _release();
    }
  }

  Future<void> _acquire(AdbCancellation? cancellation) async {
    cancellation?.check();
    if (_active < limit) {
      _active++;
      return;
    }
    final slot = Completer<bool>();
    _waiting.add(slot);
    if (cancellation != null) {
      unawaited(
        cancellation.whenCancelled.then((_) {
          if (_waiting.remove(slot)) slot.complete(false);
        }),
      );
    }
    // 释放方把名额直接交给队首，计数不变；离队时没有拿到名额，也就无需归还。
    if (!await slot.future) cancellation!.check();
  }

  void _release() {
    if (_waiting.isNotEmpty) {
      _waiting.removeAt(0).complete(true);
    } else {
      _active--;
    }
  }
}

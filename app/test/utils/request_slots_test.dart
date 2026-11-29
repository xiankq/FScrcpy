import 'dart:async';

import 'package:adb/adb.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_connect/utils/request_slots.dart';

void main() {
  test('超过名额的操作排队，按先后顺序接替', () async {
    final slots = RequestSlots(2);
    final gates = List.generate(4, (_) => Completer<void>());
    final started = <int>[];
    final runs = [
      for (var i = 0; i < 4; i++)
        slots.run(() async {
          started.add(i);
          await gates[i].future;
          return i;
        }),
    ];
    await pumpEventQueue();
    expect(started, [0, 1]);

    gates[1].complete();
    await pumpEventQueue();
    expect(started, [0, 1, 2]);

    gates[0].complete();
    gates[2].complete();
    gates[3].complete();
    expect(await Future.wait(runs), [0, 1, 2, 3]);
    expect(started, [0, 1, 2, 3]);
    expect(slots.idle, isTrue);
  });

  test('排队中取消的操作离队、不执行，也不占名额', () async {
    final slots = RequestSlots(1);
    final first = Completer<void>();
    final cancellation = AdbCancellation();
    var cancelledRan = false;
    final running = slots.run(() => first.future);
    final queued = slots.run(() async {
      cancelledRan = true;
    }, cancellation: cancellation);
    final after = slots.run(() async => 'next');

    cancellation.cancel();
    await expectLater(queued, throwsA(isA<AdbException>()));
    first.complete();
    await running;
    expect(await after, 'next');
    expect(cancelledRan, isFalse);
    expect(slots.idle, isTrue);
  });

  test('操作失败时归还名额并原样抛出错误', () async {
    final slots = RequestSlots(1);
    await expectLater(
      slots.run<void>(() async => throw StateError('read failed')),
      throwsStateError,
    );
    expect(await slots.run(() async => 1), 1);
    expect(slots.idle, isTrue);
  });
}

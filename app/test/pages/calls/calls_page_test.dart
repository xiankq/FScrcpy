import 'dart:async';

import 'package:adb/adb.dart' show AdbCancellation;
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/device_calls.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_observation.dart';
import 'package:fscrcpy/core/devices/models/device_observation_event.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/events/models/app_event.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/pages/calls/calls_page.dart';
import 'package:fscrcpy/styles/theme.dart';

import '../../support/fixed_state.dart';

const _ringing = DeviceCallsSnapshot(
  deviceId: 'device',
  status: .available,
  live: true,
  observationEnabled: true,
  observationEpoch: 1,
  canOpenSystemCallUi: true,
  calls: [DeviceCall(id: 'call', generation: 1, state: .ringing, name: '小明')],
);

void main() {
  // 防回归：「电话界面待核对」挂在页面上，通话结束或重连后仍显示上一通电话的结果。
  for (final (name, next) in [
    (
      '那通电话结束后',
      const DeviceCallsSnapshot(
        deviceId: 'device',
        status: .available,
        live: true,
        observationEnabled: true,
        observationEpoch: 1,
      ),
    ),
    ('重新连接后', _ringing.copyWith(observationEpoch: 2)),
  ]) {
    testWidgets('$name不再显示「电话界面待核对」', (tester) async {
      final events = StreamController<RuntimeEvent>.broadcast(sync: true);
      addTearDown(events.close);
      final calls = _Calls(_ringing);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            runtimeEventsProvider.overrideWithValue(events.stream),
            recoveryStateProvider.overrideWith(FixedRecovery.new),
            deviceCallsProvider.overrideWithValue(calls),
            deviceObservationProvider.overrideWithValue(calls),
          ],
          child: MaterialApp(
            theme: ConnectTokens.theme(Brightness.light),
            home: const CallsPage(
              device: DeviceSnapshot(id: 'device', status: .connected),
            ),
          ),
        ),
      );
      await _settle(tester);
      await tester.tap(find.text('打开手机画面接听'));
      await _settle(tester);
      expect(find.text('手机尚未确认接受打开系统通话界面的请求。'), findsOneWidget);

      calls.current = next;
      events.add(RuntimeEvent(DeviceCallsChanged(next)));
      await _settle(tester);

      expect(find.text('手机尚未确认接受打开系统通话界面的请求。'), findsNothing);
    });
  }
}

class _Calls implements DeviceCalls, DeviceObservation {
  _Calls(this.current);
  DeviceCallsSnapshot current;

  @override
  Future<DeviceCallsSnapshot> readCalls(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => current;

  @override
  Future<void> requestCurrentCallUi(
    String deviceId, {
    AdbCancellation? cancellation,
  }) async => throw RequestFailure('call_ui_unconfirmed', 'unconfirmed');

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// 响铃时舞台动画一直在跑，按固定时长推进到异步读取和路由动画结束。
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

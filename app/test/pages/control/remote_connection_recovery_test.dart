import 'package:flutter_test/flutter_test.dart';
import 'package:fscrcpy/core/devices/models/device_disconnect_requested.dart';
import 'package:fscrcpy/core/devices/models/device_list_changed.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/events/models/app_event.dart';
import 'package:fscrcpy/core/media/models/video_stop_requested.dart';
import 'package:fscrcpy/pages/control/remote_connection_recovery.dart';

void main() {
  test('只有已查看的整机画面可在原设备离线后消费一次重连意图', () {
    final recovery = RemoteConnectionRecovery();
    void observe(DeviceConnectionStatus status, {bool phoneScreen = true}) {
      recovery.acceptEvent(
        DeviceListChanged([
          DeviceSnapshot(
            id: 'device',
            name: 'Phone',
            status: status,
            autoReconnect: true,
          ),
        ]).toApplicationEvent(),
        deviceId: 'device',
        sessionId: 'session',
        phoneScreen: phoneScreen,
      );
    }

    observe(.offline);
    observe(.connected);
    expect(recovery.take(), isFalse);
    recovery.viewed();
    observe(.offline, phoneScreen: false);
    observe(.connected, phoneScreen: false);
    expect(recovery.take(), isFalse);
    observe(.offline);
    expect(recovery.pending, isTrue);
    expect(recovery.take(), isFalse);
    observe(.connected);
    expect(recovery.take(), isTrue);
    expect(recovery.take(), isFalse);
  });

  // 防回归：断网期间每次自动重连尝试都经历「连接中 → 离线」，网络恢复连上后画面要自己恢复。
  test('断线期间多次重连失败，最终连上后仍恢复原画面一次', () {
    final recovery = RemoteConnectionRecovery()..viewed();
    void observe(DeviceConnectionStatus status) => recovery.acceptEvent(
      DeviceListChanged([
        DeviceSnapshot(
          id: 'device',
          name: 'Phone',
          status: status,
          autoReconnect: true,
        ),
      ]).toApplicationEvent(),
      deviceId: 'device',
      sessionId: 'session',
      phoneScreen: true,
    );

    observe(.offline);
    for (var attempt = 0; attempt < 5; attempt++) {
      observe(.connecting);
      expect(recovery.take(), isFalse);
      observe(.offline);
    }
    observe(.connecting);
    observe(.connected);

    expect(recovery.take(), isTrue);
    expect(recovery.take(), isFalse);
  });

  for (final stop in <AppEvent>[
    const VideoStopRequested('session'),
    const DeviceDisconnectRequested('device'),
  ]) {
    test('${stop.type} 作废恢复，迟到连接不能撤销停止', () {
      final recovery = RemoteConnectionRecovery()..viewed();
      bool accept(AppEvent event) => recovery.acceptEvent(
        event.toApplicationEvent(),
        deviceId: 'device',
        sessionId: 'session',
        phoneScreen: true,
      );
      accept(
        DeviceListChanged([
          const DeviceSnapshot(
            id: 'device',
            name: 'Phone',
            status: .offline,
            autoReconnect: true,
          ),
        ]),
      );
      expect(recovery.pending, isTrue);
      expect(accept(const VideoStopRequested('other')), isFalse);
      expect(accept(const DeviceDisconnectRequested('other')), isFalse);
      expect(recovery.pending, isTrue);
      expect(accept(stop), isTrue);
      accept(
        DeviceListChanged([
          const DeviceSnapshot(
            id: 'device',
            name: 'Phone',
            status: .connected,
            autoReconnect: true,
          ),
        ]),
      );
      recovery.defer();
      expect(recovery.pending, isFalse);
      expect(recovery.take(), isFalse);
    });
  }
}

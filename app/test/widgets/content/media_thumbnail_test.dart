import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/content/content_preview.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_list_state.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/content/media_thumbnail.dart';

import '../../support/fixed_state.dart';

const _connected = DeviceSnapshot(
  id: 'phone',
  status: DeviceConnectionStatus.connected,
  connectionId: 'first',
);

void main() {
  testWidgets('断线时读失败的缩略图，重连后自动重新读取', (tester) async {
    final content = _Content();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          contentReaderProvider.overrideWithValue(content),
          deviceListProvider.overrideWith(_Devices.new),
          recoveryStateProvider.overrideWith(FixedRecovery.new),
        ],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: const Scaffold(
            body: SizedBox.square(
              dimension: 200,
              child: MediaThumbnail(
                path: '/sdcard/DCIM/a.jpg',
                name: 'a.jpg',
                device: _connected,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(content.loads, hasLength(1));
    final devices = ProviderScope.containerOf(
      tester.element(find.byType(MediaThumbnail)),
    ).read(deviceListProvider.notifier) as _Devices;

    // 连接断开：在途读取失败，设备变为离线。
    content.loads.single.completeError(
      const RequestFailure('disconnected', 'transport closed'),
    );
    devices.replace(
      _connected.copyWith(
        status: DeviceConnectionStatus.offline,
        connectionId: null,
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.bySemanticsLabel('重试缩略图'), findsOneWidget);
    expect(content.loads, hasLength(1));

    // 重连成功：新连接下重新读取，不需要逐张点重试。
    devices.replace(_connected.copyWith(connectionId: 'second'));
    await tester.pump();
    await tester.pump();
    expect(content.loads, hasLength(2));
  });
}

class _Devices extends DeviceListNotifier {
  @override
  DeviceListState build() => DeviceListState(devices: const [_connected]);

  void replace(DeviceSnapshot device) =>
      state = DeviceListState(devices: [device]);
}

class _Content implements ContentReader {
  final loads = <Completer<CachedContent>>[];

  @override
  Future<CachedContent> thumbnail({
    required String deviceId,
    required String path,
    required String operationId,
    int maxSize = 256,
  }) {
    final result = Completer<CachedContent>();
    loads.add(result);
    return result.future;
  }

  @override
  Future<void> cancelThumbnail({
    required String deviceId,
    required String operationId,
  }) async {}

  @override
  Future<void> releaseLease(String leaseId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

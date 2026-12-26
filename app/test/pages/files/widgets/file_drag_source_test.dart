@TestOn('mac-os')
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/files/transfer_query_provider.dart';
import 'package:fscrcpy/pages/files/widgets/file_drag_source.dart';
import 'package:fscrcpy/styles/theme.dart';

import '../../../core/platform/desktop_channel_harness.dart';

void main() {
  const channel = MethodChannel('com.fscrcpy.app/desktop_drag_out');

  for (final (name, status) in [
    ('全部取回后告诉目标应用写好了', FileTransferStatus.completed),
    ('没取回完时告诉目标应用失败', FileTransferStatus.failed),
    ('跳过的文件不算写入成功', FileTransferStatus.skipped),
  ]) {
    testWidgets('把手机文件拖到其他应用：放下才取回到目标位置，$name', (tester) async {
      final dragged = <Object?>[];
      String? requestId;
      messenger.setMockMethodCallHandler(channel, (call) async {
        requestId = (call.arguments as Map)['id'] as String;
        dragged.add((call.arguments as Map)['name']);
        return true;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final transfers = _Transfers();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fileTransfersProvider.overrideWithValue(transfers),
            deviceReadinessProvider('phone').overrideWithValue(
              const DeviceReadiness(
                connectionId: 'link',
                status: .connected,
                recovering: false,
              ),
            ),
            transferHistoryProvider.overrideWith(
              (_) async => FileTransferCollection(
                transfers: [
                  FileTransferSnapshot(
                    id: 'task',
                    batchId: 'batch',
                    status: status,
                  ),
                ],
              ),
            ),
          ],
          child: MaterialApp(
            theme: ConnectTokens.theme(Brightness.light),
            home: const Scaffold(
              body: FileDragSource(
                deviceId: 'phone',
                file: FileCatalogEntry(
                  name: '照片.jpg',
                  path: '/sdcard/DCIM/照片.jpg',
                  canOpen: true,
                ),
                child: SizedBox.square(dimension: 200, child: Text('照片.jpg')),
              ),
            ),
          ),
        ),
      );

      // 导航栏也会订阅传输历史，拖出回调可能在终态已可读时才到达。
      final scope = ProviderScope.containerOf(
        tester.element(find.byType(FileDragSource)),
        listen: false,
      );
      final subscription = scope.listen(transferHistoryProvider, (_, _) {});
      addTearDown(subscription.close);
      await tester.pumpAndSettle();
      final pointer = await tester.startGesture(
        const Offset(20, 20),
        kind: PointerDeviceKind.mouse,
      );
      await pointer.moveBy(const Offset(40, 40));
      await pointer.moveBy(const Offset(40, 40));
      await tester.pump();
      await pointer.up();
      expect(dragged, ['照片.jpg']);
      expect(transfers.plans, isEmpty);

      Object? failure;
      final written = callFromRunner(channel, 'write', {
        'id': requestId,
        'path': '/Users/me/Desktop/照片.jpg',
      }).then<void>((_) {}, onError: (Object error) => failure = error);
      await tester.pumpAndSettle();
      await written;

      final item = transfers.plans.single.items.single;
      expect(item.source, '/sdcard/DCIM/照片.jpg');
      expect(item.destination, '/Users/me/Desktop/照片.jpg');
      expect(failure, status == .completed ? isNull : isNotNull);
      await tester.pumpAndSettle(const Duration(seconds: 7));
    });
  }
}

class _Transfers implements FileTransfers {
  final plans = <FileTransferPlan>[];

  @override
  Future<FileTransferSubmission> startTransfer(
    FileTransferPlan plan, {
    String? shareId,
  }) async {
    plans.add(plan);
    return const FileTransferSubmission(
      batchId: 'batch',
      transferId: 'task',
      itemCount: 1,
      status: .queued,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

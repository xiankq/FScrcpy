import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/content/content_preview.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/pages/transfers/receive/receive_content_page.dart';
import 'package:fscrcpy/styles/theme.dart';

import '../../../support/fixed_state.dart';

const _task = FileTransferSnapshot(
  id: 'task',
  deviceId: 'phone',
  name: 'photo.jpg',
  direction: .pull,
  destinationScope: .privateCache,
  status: .completed,
  canExport: true,
  localPath: '/cache/photo.jpg',
);

void main() {
  testWidgets('暂存保护没取到时，点「刷新文件状态」会重新取，原件随即可用', (tester) async {
    // macOS：原件就绪后显示「交给系统分享」，且不会自动弹出分享面板。
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    var attempts = 0;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          runtimeEventsProvider.overrideWithValue(const Stream.empty()),
          deviceListProvider.overrideWith(FixedDeviceList.new),
          recoveryStateProvider.overrideWith(FixedRecovery.new),
          fileTransfersProvider.overrideWithValue(_Transfers()),
          contentReaderProvider.overrideWithValue(_Content()),
          transferCacheLeaseProvider.overrideWithValue((_) async {
            if (++attempts == 1) {
              throw const RequestFailure('busy', '暂存保护数量已满。');
            }
            return 'lease';
          }),
        ],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: const ReceiveContentPage(task: _task),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('交给系统分享'), findsNothing);

    await tester.tap(find.text('刷新文件状态'));
    await tester.pumpAndSettle();

    expect(attempts, 2);
    expect(find.text('交给系统分享'), findsOneWidget);
  });
}

class _Transfers implements FileTransfers {
  @override
  Future<FileTransferSnapshot> readTransfer(String id) async => _task;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Content implements ContentReader {
  @override
  Future<void> releaseLease(String leaseId) async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

import 'dart:async';

import 'package:fscrcpy/pages/transfers/details/widgets/conflict_panel.dart';
import 'package:fscrcpy/widgets/buttons.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/recovery/recovery_state_notifier.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/pages/transfers/widgets/transfer_history_row.dart';
import 'package:fscrcpy/pages/transfers/details/transfer_details_page.dart';
import 'package:fscrcpy/core/files/transfer_query_provider.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/file_transfer_labels.dart';

import '../../support/fixed_state.dart';

void main() {
  testWidgets('冲突按钮跟随所选动作，替换要再次确认', (tester) async {
    FileTransferConflict? submitted;
    await tester.pumpWidget(
      MaterialApp(
        theme: ConnectTokens.theme(Brightness.light),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ConflictPanel(
              transfer: const FileTransferSnapshot(
                id: 'task',
                name: 'lake.jpg',
                direction: .push,
                status: .conflict,
              ),
              onResolve: (policy, all) async {
                submitted = policy;
              },
            ),
          ),
        ),
      ),
    );
    Finder action(String label) => find.widgetWithText(AppButton, label);
    expect(action('保留两份'), findsOneWidget);
    await tester.tap(find.text('跳过此项'));
    await tester.pumpAndSettle();
    expect(action('跳过此项'), findsOneWidget);
    await tester.tap(find.text('替换手机上的文件'));
    await tester.pumpAndSettle();
    final next = action('下一步，确认替换');
    await tester.ensureVisible(next);
    await tester.pumpAndSettle();
    await tester.tap(next);
    await tester.pumpAndSettle();
    expect(find.text('取消'), findsOneWidget);
    expect(submitted, isNull);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(submitted, isNull);
  });

  Future<void> showDetails(
    WidgetTester tester,
    FileTransferSnapshot task,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          fileTransfersProvider.overrideWithValue(_Transfers()),
          deviceListProvider.overrideWith(FixedDeviceList.new),
          recoveryStateProvider.overrideWith(FixedRecovery.new),
          transferDetailsProvider(task.id).overrideWith((ref) async => task),
        ],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: TransferDetailsPage(task: task),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('单文件详情只展示一次文件名，不留空分组', (tester) async {
    await showDetails(
      tester,
      const FileTransferSnapshot(
        id: 'photo',
        name: 'lake.jpg',
        direction: .pull,
        source: '/DCIM/lake.jpg',
        status: .failed,
      ),
    );
    expect(find.text('lake.jpg'), findsOneWidget);
    expect(find.text('本次文件'), findsNothing);
    expect(find.text('/DCIM'), findsOneWidget);
  });

  testWidgets('手动跳过一项后，详情报告数量，不推断跳过原因', (tester) async {
    const task = FileTransferSnapshot(
      id: 'one',
      batchId: 'batch',
      itemCount: 2,
      name: 'one.txt',
      direction: .push,
      batch: FileTransferBatch(
        batchId: 'batch',
        itemCount: 2,
        status: .completedWithSkips,
        skipped: 1,
        completed: 1,
      ),
      items: [
        FileTransferSnapshot(id: 'one', name: 'one.txt', status: .skipped),
        FileTransferSnapshot(id: 'two', name: 'two.txt', status: .completed),
      ],
    );
    await showDetails(tester, task);
    expect(find.text('本次文件'), findsOneWidget);
    expect(find.text('跳过 1 项'), findsOneWidget);
    expect(find.textContaining('特殊文件无法复制'), findsNothing);
  });

  for (final batch in [false, true]) {
    testWidgets(batch ? '多文件冲突只进入详情，不自动处理后续文件' : '列表跳过仅处理当前文件', (tester) async {
      final transfers = _Transfers();
      var opened = 0;
      const task = FileTransferSnapshot(
        id: 'task',
        name: 'one.jpg',
        status: .conflict,
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            fileTransfersProvider.overrideWithValue(transfers),
            deviceListProvider.overrideWith(FixedDeviceList.new),
          ],
          child: MaterialApp(
            theme: ConnectTokens.theme(Brightness.light),
            home: Scaffold(
              body: TransferHistoryRow(
                row: (
                  id: 'task',
                  task: task,
                  members: [
                    task,
                    if (batch)
                      const FileTransferSnapshot(
                        id: 'two',
                        name: 'two.jpg',
                        status: .conflict,
                      ),
                  ],
                  batchId: batch ? 'batch' : null,
                ),
                onOpen: () => opened++,
                refresh: () {},
              ),
            ),
          ),
        ),
      );
      if (batch) expect(find.text('跳过此项'), findsNothing);
      await tester.tap(find.text(batch ? '处理同名文件' : '跳过此项'));
      await tester.pump();
      expect(opened, batch ? 1 : 0);
      expect(transfers.decisions, [
        if (!batch) ('task', FileTransferConflict.skip, false),
      ]);
    });
  }

  test('断线中断、等待重连的传输留在「传输中」并说明会自动继续', () {
    const waiting = FileTransferSnapshot(
      id: 'task',
      status: FileTransferStatus.interrupted,
      errorCode: transferDisconnectedCode,
      canCancel: true,
    );
    const row = (id: 'task', task: waiting, members: [waiting], batchId: null);
    expect(transferHistoryFinished(row), isFalse);
    expect(transferStatusDescription(waiting), '已中断，重连后自动继续');
    expect(transferIssueMessage(waiting), '手机连接断开，传输已中断。重新连上后会自动继续。');
  });

  testWidgets('停止期间替换传输能力，旧轮询不再移除记录或刷新新页面', (tester) async {
    final previous = _Transfers();
    final replacement = _Transfers();
    var refreshes = 0;
    final devices = deviceListProvider.overrideWith(FixedDeviceList.new);
    final container = ProviderContainer(
      overrides: [fileTransfersProvider.overrideWithValue(previous), devices],
    );
    addTearDown(container.dispose);
    const task = FileTransferSnapshot(
      id: 'task',
      name: 'Photo',
      status: FileTransferStatus.running,
      canCancel: true,
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: Scaffold(
            body: TransferHistoryRow(
              row: (
                id: 'task',
                task: task,
                members: const [task],
                batchId: null,
              ),
              refresh: () => refreshes++,
              onOpen: () {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.bySemanticsLabel('传输操作'));
    // 菜单由库逐帧液态展开，按帧推进。
    for (var frame = 0; frame < 30; frame++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.tap(find.text('停止并移除…'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text('停止并移除'));
    await tester.pump();
    expect(previous.cancelled, [const FileTransferTarget.task('task')]);
    expect(previous.reads, hasLength(1));
    container.updateOverrides([
      fileTransfersProvider.overrideWithValue(replacement),
      devices,
    ]);
    await tester.pump();
    previous.reads.single.complete(const FileTransferCollection());
    await tester.pump();
    expect(previous.removed, isEmpty);
    expect(replacement.cancelled, isEmpty);
    expect(replacement.removed, isEmpty);
    expect(refreshes, 0);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _Transfers implements FileTransfers {
  final decisions = <(String, FileTransferConflict, bool)>[];
  @override
  Future<FileTransferSnapshot> resolveConflict(
    String id,
    FileTransferConflict policy, {
    bool applyToAll = false,
  }) async {
    decisions.add((id, policy, applyToAll));
    return FileTransferSnapshot(id: id);
  }

  final cancelled = <FileTransferTarget>[];
  final removed = <FileTransferTarget>[];
  final reads = <Completer<FileTransferCollection>>[];
  @override
  Future<void> cancelTransfer(FileTransferTarget target) async {
    cancelled.add(target);
  }

  @override
  Future<FileTransferCollection> readTransfers() {
    final result = Completer<FileTransferCollection>();
    reads.add(result);
    return result.future;
  }

  @override
  Future<List<String>> removeTransfer(FileTransferTarget target) async {
    removed.add(target);
    return [];
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

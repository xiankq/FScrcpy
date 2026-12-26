import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/quit_confirmation.dart';

void main() {
  Future<({Future<bool> Function() quit, _Transfers transfers})> host(
    WidgetTester tester,
  ) async {
    final transfers = _Transfers();
    late BuildContext page;
    await tester.pumpWidget(
      ProviderScope(
        overrides: [fileTransfersProvider.overrideWithValue(transfers)],
        child: MaterialApp(
          theme: ConnectTokens.theme(Brightness.light),
          home: Builder(
            builder: (context) {
              page = context;
              return const Scaffold();
            },
          ),
        ),
      ),
    );
    return (
      quit: () => confirmQuit(page, ProviderScope.containerOf(page)),
      transfers: transfers,
    );
  }

  testWidgets('还有文件在传时先问，取消就不退出，确认才退出', (tester) async {
    final (:quit, :transfers) = await host(tester);
    transfers.history = const FileTransferCollection(
      batches: [
        FileTransferBatch(
          batchId: 'running',
          status: .running,
          itemCount: 5,
          completed: 2,
        ),
        FileTransferBatch(batchId: 'done', status: .completed, itemCount: 9),
      ],
      transfers: [FileTransferSnapshot(id: 'single', status: .queued)],
    );
    var result = quit();
    await tester.pumpAndSettle();
    expect(find.textContaining('还有 4 项在传输'), findsOneWidget);
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(await result, isFalse);

    // 问题还开着时再按一次退出，不叠第二个弹窗。
    result = quit();
    final again = quit();
    await tester.pumpAndSettle();
    await tester.tap(find.text('退出'));
    await tester.pumpAndSettle();
    expect(await result, isTrue);
    expect(await again, isTrue);
  });

  testWidgets('没有传输或读不到传输状态时直接退出', (tester) async {
    final (:quit, :transfers) = await host(tester);
    expect(await quit(), isTrue);
    transfers.history = null;
    expect(await quit(), isTrue);
    await tester.pump();
    expect(find.byType(AlertDialog), findsNothing);
  });
}

class _Transfers implements FileTransfers {
  FileTransferCollection? history = const FileTransferCollection();

  @override
  Future<FileTransferCollection> readTransfers() async =>
      history ?? (throw StateError('unreadable'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

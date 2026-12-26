import 'dart:async';

import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/queries/coalesced_query.dart';

import 'file_capabilities_provider.dart';
import 'file_changes_provider.dart';
import 'models/file_transfer_snapshot.dart';

import 'package:fscrcpy/core/settings/app_locale.dart';

part 'transfer_query_provider.g.dart';

Duration? _noRetry(int retryCount, Object error) => null;

CoalescedQuery<T> _observeChanges<T>(
  Ref ref,
  Future<T> Function() read, {
  bool Function(String)? tracks,
}) {
  final query = CoalescedQuery(
    read,
    invalidations: ref
        .watch(fileChangesProvider)
        .where(
          (event) =>
              event.kind != FileChangeKind.directory &&
              (event.progressId == null ||
                  (tracks?.call(event.progressId!) ?? false)),
        ),
  );
  ref.onDispose(() => unawaited(query.close()));
  return query;
}

// 查询 Future 可随事件失效，执行所有者持续到最后订阅释放，合并在途刷新。
final _historyReadProvider = Provider.autoDispose((ref) {
  final transfers = ref.watch(fileTransfersProvider);
  return _observeChanges(ref, transfers.readTransfers);
});

final _detailsReadProvider = Provider.autoDispose.family((ref, String id) {
  final transfers = ref.watch(fileTransfersProvider);
  Set<String>? members;
  return _observeChanges(ref, () async {
    final result = await transfers.readTransfer(id);
    if (result.id != id) {
      throw RequestFailure(
        'invalid_response',
        l10n.coreTransferReceiptWrongTask,
      );
    }
    members = {id, for (final item in result.items) item.id};
    return result;
  }, tracks: (task) => members?.contains(task) ?? true);
});

final _historyRevisionProvider = StreamProvider.autoDispose(
  (ref) => ref.watch(_historyReadProvider).changes,
);

final _detailsRevisionProvider = StreamProvider.autoDispose.family(
  (ref, String id) => ref.watch(_detailsReadProvider(id)).changes,
);

@Riverpod(retry: _noRetry)
Future<FileTransferCollection> transferHistory(Ref ref) {
  final query = ref.watch(_historyReadProvider);
  ref.watch(_historyRevisionProvider);
  return query.read();
}

/// 导航上的提醒：还有几批在传，其中有没有等用户决定的。
@riverpod
({int active, bool needsChoice}) transferActivity(Ref ref) {
  final history = ref.watch(transferHistoryProvider).value;
  final active = [
    for (final batch in history?.batches ?? const <FileTransferBatch>[])
      if (batch.status.isActive) batch,
  ];
  return (
    active: active.length,
    needsChoice: active.any((batch) => batch.status == .conflict),
  );
}

@Riverpod(retry: _noRetry)
Future<FileTransferSnapshot> transferDetails(Ref ref, String id) {
  final query = ref.watch(_detailsReadProvider(id));
  ref.watch(_detailsRevisionProvider(id));
  return query.read();
}

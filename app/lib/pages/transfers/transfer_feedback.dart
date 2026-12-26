import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/saved_copies.dart';
import 'package:fscrcpy/core/files/transfer_query_provider.dart';
import 'package:fscrcpy/pages/transfers/widgets/transfer_history_row.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/documents/open_prepared_file.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;

/// 小文件一闪而过时不出「正在传输」，直接说结果。
const _startNotice = Duration(milliseconds: 600);

String revealLabel(AppLocalizations l10n) => switch (defaultTargetPlatform) {
  .macOS => l10n.filesRevealMac,
  .windows => l10n.filesRevealWindows,
  _ => l10n.filesRevealFolder,
};

/// 发起传输的窗口。提交要等一会儿时先取好，页面关掉后提示仍有地方显示。
final class TransferNotices {
  TransferNotices.of(BuildContext context)
    : container = ProviderScope.containerOf(context, listen: false),
      _messenger = ScaffoldMessenger.of(context),
      _router = GoRouter.maybeOf(context);

  final ProviderContainer container;
  final ScaffoldMessengerState _messenger;
  final GoRouter? _router;

  /// 这一批结束时返回是否全部完成。省略 [folder] 时完成后不出提示，
  /// 用于由别的应用决定文件去处的情况。
  Future<bool> follow(
    FileTransferSubmission submission, {
    required FileTransferDirection direction,
    required int count,
    String? folder,
  }) {
    final push = direction == .push;
    final router = _router;
    final follower = _TransferFollower(
      container: container,
      messenger: _messenger,
      batchId: submission.batchId,
      started: push && folder != null
          ? l10n.filesSendingTo(count, folder)
          : l10n.filesRetrieving(count),
      push: push,
      folder: folder,
      review: router == null
          ? null
          : () => unawaited(
              router.push<void>(switch (submission.transferId) {
                final id? when id.isNotEmpty => TransferDetailsRoute(
                  taskId: id,
                ).location,
                _ => const TransferCenterRoute().location,
              }),
            ),
    )..start();
    return follower.completed;
  }
}

final class _TransferFollower {
  _TransferFollower({
    required this.container,
    required this.messenger,
    required this.batchId,
    required this.started,
    required this.push,
    required this.folder,
    required this.review,
  });

  final ProviderContainer container;
  final ScaffoldMessengerState messenger;
  final String batchId, started;
  final String? folder;
  final bool push;
  final VoidCallback? review;

  late final ProviderSubscription<AsyncValue<FileTransferCollection>> _history;
  Timer? _announce;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _notice;
  bool _askedConflict = false, _ended = false;
  final _outcome = Completer<bool>();
  Future<bool> get completed => _outcome.future;

  FeedbackAction? get _view => switch (review) {
    final open? => (label: l10n.filesViewTransfer, onPressed: open),
    null => null,
  };

  void start() {
    _announce = Timer(_startNotice, () {
      if (!_ended && messenger.mounted) {
        _notice = showFeedback(messenger, started, action: _view);
      }
    });
    _history = container.listen(
      transferHistoryProvider,
      (_, next) => _update(next.value),
    );
    // 已结束的批次可能在订阅时就有结果，先取得关闭句柄。
    _update(_history.read().value);
  }

  void _update(FileTransferCollection? history) {
    if (_ended || history == null) return;
    final tasks = [
      for (final task in history.transfers)
        if (task.batchId == batchId) task,
    ];
    if (tasks.isEmpty) return;
    if (!_askedConflict && tasks.any((task) => task.status == .conflict)) {
      _askedConflict = true;
      _say(
        l10n.filesTransferNeedsChoice,
        action: switch (review) {
          final open? => (label: l10n.filesHandle, onPressed: open),
          null => null,
        },
        tone: .warning,
      );
    }
    // 断线中断的任务会在重连后自动继续，还不算结束。
    if (tasks.any(
      (task) =>
          transferHistoryActive(task) ||
          (task.kind == .directory &&
              task.status == .completed &&
              !task.treeVerified) ||
          transferAwaitsReconnect(task.status, task.errorCode),
    )) {
      return;
    }
    _ended = true;
    // 监听回调里不能立即退订。
    scheduleMicrotask(_history.close);
    unawaited(
      _finish(tasks).then(_outcome.complete, onError: _outcome.completeError),
    );
  }

  Future<bool> _finish(List<FileTransferSnapshot> tasks) async {
    final done = [
      for (final task in tasks)
        if (task.parentId?.isNotEmpty != true &&
            task.status == .completed &&
            task.errorCode != 'result_unknown' &&
            (task.kind != .directory || task.treeComplete))
          task,
    ];
    final complete =
        done.isNotEmpty &&
        tasks.every(
          (task) =>
              task.status == .completed &&
              task.errorCode != 'result_unknown' &&
              (task.kind != .directory || task.treeComplete),
        );
    final folder = this.folder;
    if (folder == null) {
      _clear();
      return complete;
    }

    // 同批里其他条目失败或被跳过，也要交付已经完整取回的原件。
    final staged =
        !push &&
        done.isNotEmpty &&
        done.first.destinationScope == .privateCache;
    if (staged) {
      final saved = await SavedCopies.publishTransfers(
        done,
        acquire: container.read(transferCacheLeaseProvider),
        release: container.read(contentCacheControlProvider).release,
      );
      if (!saved) {
        _say(l10n.filesStagedNeedsSave, action: _view, tone: .warning);
        return false;
      }
    }
    if (!complete) {
      final skipped = tasks.where((task) => task.status == .skipped).length;
      final unfinished = tasks
          .where(
            (task) =>
                task.status != .completed || task.errorCode == 'result_unknown',
          )
          .length;
      if (tasks.any((task) => task.status == .cancelled)) {
        _clear();
      } else if (skipped > 0 && done.length + skipped == tasks.length) {
        _say(l10n.transfersSkippedCount(skipped), action: _view);
      } else {
        _say(
          l10n.filesTransferUnfinished(unfinished == 0 ? 1 : unfinished),
          action: _view,
          tone: .warning,
        );
      }
      return false;
    }
    if (push) {
      _say(l10n.filesSentTo(folder), tone: .success);
      return true;
    }
    final single = done.length == 1 && done.single.kind == .file
        ? done.single
        : null;
    final FeedbackAction? open = single == null
        ? null
        : (label: l10n.filesOpen, onPressed: () => _open(single.destination));
    _say(
      l10n.filesSavedTo(folder),
      tone: .success,
      action: staged
          ? open
          : (
              label: revealLabel(l10n),
              onPressed: () => _attempt(
                () => SavedCopies.reveal(done.last.destination),
                l10n.coreRevealFailed,
              ),
            ),
      secondary: staged ? null : open,
    );
    return true;
  }

  void _open(String path) => _attempt(
    () => openLocalFile(container.read(contentCacheControlProvider), path),
    l10n.filesOpenFailed,
  );

  Future<void> _attempt(Future<void> Function() action, String fallback) async {
    try {
      await action();
    } catch (error) {
      _say(failureMessage(error, fallback: fallback), tone: .error);
    }
  }

  void _clear() {
    _announce?.cancel();
    if (messenger.mounted) _notice?.close();
    _notice = null;
  }

  void _say(
    String message, {
    FeedbackAction? action,
    FeedbackAction? secondary,
    BannerTone tone = .info,
  }) {
    _clear();
    if (!messenger.mounted) return;
    showFeedback(
      messenger,
      message,
      action: action,
      secondary: secondary,
      tone: tone,
    );
  }
}

/// 目标目录在提示里的名字：桌面用真实文件夹名，手机和平板用系统里的叫法。
String savedFolderLabel(String directory) => SavedCopies.direct
    ? p.basename(directory)
    : defaultTargetPlatform == TargetPlatform.iOS
    ? l10n.filesFilesApp
    : l10n.filesDownloads;

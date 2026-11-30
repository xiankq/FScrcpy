import 'package:fscrcpy/core/files/models/file_transfer_record.dart';
import 'package:fscrcpy/core/files/models/file_transfer_outcome.dart';

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:path/path.dart' as p;
import 'package:fscrcpy/core/content/models/cache_status.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_reporter.dart';
import 'package:fscrcpy/core/files/file_cache_leases.dart';
import 'package:fscrcpy/core/files/models/file_cache_reservation.dart';
import 'package:fscrcpy/core/files/file_cancellation.dart';
import 'package:fscrcpy/core/files/file_directories.dart';
import 'package:fscrcpy/core/files/file_executor.dart';
import 'package:fscrcpy/core/files/file_failure.dart';
import 'package:fscrcpy/core/files/file_paths.dart';
import 'package:fscrcpy/core/files/file_publication_leases.dart';
import 'package:fscrcpy/core/files/file_transfer_journal.dart';
import 'package:fscrcpy/core/files/file_transfer_scheduler.dart';
import 'package:fscrcpy/core/files/file_transfer_publications.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/models/file_stamp.dart';
import 'package:fscrcpy/core/files/models/file_transfer_summary.dart';
import 'package:fscrcpy/core/files/models/file_transfer_event.dart';
import 'package:uuid/uuid.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/core/settings/app_text.dart';

/// 持有传输任务、日志、来源租约与精确执行回收；目录快照和文件变更各自独立。
class FileTransferService implements FileTransfers {
  FileTransferService._(
    this.executor,
    this._journal,
    this._tasks,
    this.cache,
    this.publication,
    this._diagnostics,
  );
  final DiagnosticReporter? _diagnostics;
  final FileExecutor executor;
  final FileCacheLeases? cache;
  final FilePublicationLeases? publication;
  late final _publications = FileTransferPublications(
    leases: publication,
    publish: (plan, {required shareId, required batchId}) =>
        _startTransfer(plan, shareId: shareId, publicationBatchId: batchId),
    readRecords: () => _tasks.values.map((task) => task.record),
    readWriteTail: () => _writes,
  );

  // 同 isolate 重新附着时旧租约持续保护未知结果；冷启动从持久任务重建保护。
  static final _leaseHandoffs =
      <String, List<({FileCacheLeases owner, Map<String, String> leases})>>{};
  String get _directoryKey => p.normalize(_journal.root.absolute.path);
  void _retainCacheLeases() {
    final leases = <String, String>{
      for (final entry in _batchStates.entries) entry.key: ?entry.value.lease,
    };
    if (cache == null || leases.isEmpty) return;
    final previous = _leaseHandoffs[_directoryKey] ?? const [];
    final same = previous
        .where((owner) => identical(owner.owner, cache))
        .firstOrNull;
    _leaseHandoffs[_directoryKey] = [
      for (final owner in previous)
        if (!identical(owner.owner, cache)) owner,
      (owner: cache!, leases: {...?same?.leases, ...leases}),
    ];
  }

  final FileTransferJournal _journal;
  final Map<String, _TransferTask> _tasks;
  final _events = StreamController<FileTransferEvent>.broadcast(sync: true);
  // worker 结算不等于执行资源退出；精确句柄只在 close 确认后撤销。
  final _transferCleanups = <String, _TransferCleanup>{};
  final _batchStates = <String, _TransferBatch>{};
  final _changedDirectories = <FileDirectoryTarget>{};
  final _deviceStops = <String, Future<void>>{};
  bool _closed = false;
  bool _closeConfirmed = false;
  Future<void>? _closing;
  final _scheduler = FileTransferScheduler();
  Future<void> _writes = Future.value();
  Stream<FileTransferEvent> get events => _events.stream;

  static Future<FileTransferService> open({
    required FileExecutor executor,
    required Directory dataDirectory,
    FileCacheLeases? cache,
    FilePublicationLeases? publication,
    DiagnosticReporter? diagnostics,
  }) async {
    final journal = FileTransferJournal(dataDirectory);
    final tasks = (await journal.load()).map(
      (id, record) =>
          MapEntry(id, _TransferTask(record, persistedStatus: record.status)),
    );
    final owner = FileTransferService._(
      executor,
      journal,
      tasks,
      cache,
      publication,
      diagnostics,
    );
    final retained = _leaseHandoffs[owner._directoryKey] ?? const [];
    if (retained.isNotEmpty && cache == null) {
      throw FileFailure(
        'cache_owner_changed',
        l10n.coreTransferCacheLeasesPending,
      );
    }
    for (final previous in retained) {
      if (identical(cache, previous.owner)) {
        for (final entry in previous.leases.entries) {
          owner._batchState(entry.key).lease = entry.value;
        }
      }
    }
    for (final task in tasks.values) {
      final status = task.record.status;
      if (const [
            FileTransferStatus.queued,
            FileTransferStatus.running,
            FileTransferStatus.finalizing,
            FileTransferStatus.cancelling,
            FileTransferStatus.conflict,
          ].contains(status) ||
          task.record.kind == FileTransferKind.directory &&
              status == FileTransferStatus.completed &&
              task.record.treeVerified != true) {
        final uncertain =
            status == FileTransferStatus.finalizing ||
            status == FileTransferStatus.cancelling;
        task.record = task.record.copyWith(
          status: FileTransferStatus.interrupted,
          errorCode: uncertain ? 'result_unknown' : task.record.errorCode,
          partialDestinationPossible:
              uncertain || task.record.partialDestinationPossible,
          error: uncertain
              ? l10n.coreTransferReceiptMissing
              : task.record.error,
        );
        await owner._save(task);
      }
      if (task.record.cleanupPending == true &&
          executor is ScopedFileExecutor) {
        final scope = executor as ScopedFileExecutor;
        if (scope.fileScopeKey.isNotEmpty &&
            scope.fileScopeId.isNotEmpty &&
            task.record.cleanupScopeKey == scope.fileScopeKey &&
            task.record.cleanupScopeId is String &&
            task.record.cleanupScopeId!.isNotEmpty &&
            task.record.cleanupScopeId != scope.fileScopeId) {
          // 同一技术域的新句柄已排空前代；这不证明提交结果，仍保持 result_unknown。
          task.record = task.record.copyWith(cleanupPending: false);
          await owner._save(task);
        }
      }
    }
    if (cache != null) {
      final protectedBatches = tasks.values
          .where(
            (t) =>
                t.record.direction == FileTransferDirection.pull &&
                t.record.destinationScope ==
                    FileTransferDestination.privateCache &&
                (t.record.partialDestinationPossible == true ||
                    t.record.errorCode == 'result_unknown' ||
                    t.record.kind == FileTransferKind.directory &&
                        t.record.treeVerified != true),
          )
          .map((t) => t.record.batchId)
          .toSet();
      for (final batch in protectedBatches) {
        if (owner._batchStates[batch]?.lease != null) continue;
        final records = tasks.values
            .where(
              (t) =>
                  (t.record.batchId) == batch &&
                  (t.record.parentId == null ||
                      !tasks.containsKey(t.record.parentId)),
            )
            .expand(
              (t) => [
                FileCacheReservation(t.record.destination, 0),
                if (t.record.temporaryPath is String)
                  FileCacheReservation(t.record.temporaryPath!, 0),
              ],
            )
            .toList();
        owner._batchState(batch).lease = await cache.reserve(records);
        owner._retainCacheLeases();
      }
      for (final entry in owner._batchStates.entries.toList()) {
        if (!protectedBatches.contains(entry.key) &&
            entry.value.lease != null) {
          await cache.release(entry.value.lease!);
          entry.value.lease = null;
          owner._forgetIdleBatch(entry.key, entry.value);
        }
      }
    }
    // 新所有者先为全部未确认结果建立保护；任何准入失败都会留下旧租约供重试。
    for (final previous in retained) {
      if (!identical(cache, previous.owner)) {
        for (final entry in previous.leases.entries.toList()) {
          await previous.owner.release(entry.value);
          // 成功回执逐项确认；后续释放失败时不会重放已确认释放的租约。
          previous.leases.remove(entry.key);
        }
      }
    }
    _leaseHandoffs.remove(owner._directoryKey);
    return owner;
  }

  void _check() {
    if (_closed) throw FileFailure('closed', l10n.coreTransferRuntimeClosed);
  }

  _TransferBatch _batchState(String batch, {String? device}) {
    final state = _batchStates.putIfAbsent(batch, _TransferBatch.new);
    state.device ??=
        device ??
        _tasks.values
            .where((task) => (task.record.batchId) == batch)
            .map((task) => task.record.deviceId)
            .firstOrNull;
    return state;
  }

  Future<void> _save(_TransferTask task) {
    final status = task.record.status;
    if (status != task.persistedStatus) {
      task.record = task.record.copyWith(
        endedAt: _terminal(status)
            ? DateTime.now().millisecondsSinceEpoch ~/ 1000
            : null,
      );
      task.persistedStatus = status;
    }
    final snapshot = task.record;
    final result = _writes.then((_) => _journal.upsert(snapshot));
    _writes = result;
    return result.then((_) {
      if (!_events.isClosed) {
        _events.add(FileTransferChanged(snapshot.id));
      }
    });
  }

  void _checkTransferAdmission(String device) {
    _check();
    if (_deviceStops.containsKey(device) ||
        _batchStates.values
            .map((state) => state.preparation)
            .whereType<_TransferPreparation>()
            .any(
              (preparation) =>
                  preparation.device == device &&
                  preparation.cancellation.isCancelled,
            )) {
      throw FileFailure('transfer_active', l10n.coreTransferPreviousStopping);
    }
  }

  Future<void> cancelDevice(String device) {
    if (_deviceStops[device] case final pending?) return pending;
    final result = Completer<void>();
    _deviceStops[device] = result.future;
    unawaited(
      _cancelDevice(device).then<void>(
        (_) {
          _deviceStops.remove(device);
          result.complete();
        },
        onError: (Object error, StackTrace stack) {
          _deviceStops.remove(device);
          result.completeError(error, stack);
        },
      ),
    );
    return result.future;
  }

  /// 设备断开或用户断开连接：停下这台设备的全部传输。被停下的任务不是用户取消，
  /// 记为「已中断」并等设备重新连上后自动继续（见 [resumeDevice]）。
  Future<void> _cancelDevice(String device) async {
    final stopped = <String>{
      for (final task in _tasks.values)
        if (task.record.deviceId == device && !_terminal(task.record.status))
          task.record.id,
    };
    try {
      await _stopDevice(device, stopped);
    } finally {
      await _markDisconnected(stopped);
    }
  }

  Future<void> _markDisconnected(Set<String> ids) async {
    for (final id in ids) {
      final task = _tasks[id];
      // 停止期间被用户取消的任务保留「已取消」。
      if (task == null ||
          task.stoppedByDisconnect == false ||
          task.record.status != FileTransferStatus.cancelled) {
        continue;
      }
      if (_interruptByDisconnect(task)) await _save(task);
    }
  }

  /// 记为「已中断」并等待重连；提交中或结果未知的任务仍按待核对处理，返回 false。
  bool _interruptByDisconnect(_TransferTask task) {
    if (task.record.cleanupPending == true ||
        task.record.errorCode == 'result_unknown' ||
        task.record.saveMode == 'committing') {
      task.record = task.record.copyWith(status: FileTransferStatus.cancelled);
      return false;
    }
    task.record = task.record.copyWith(
      status: FileTransferStatus.interrupted,
      errorCode: transferDisconnectedCode,
      error: l10n.coreTransferDeviceDisconnected,
    );
    _diagnostics?.transferInterrupted(task.record.deviceId, task.record.id);
    return true;
  }

  /// 设备重新连上：从头继续因断开而中断的任务（逐项重新核对来源和目标）。
  /// 某项无法继续时保留为失败结果和原因，由用户在任务详情里处理。
  Future<void> resumeDevice(String device) {
    if (_resuming[device] case final pending?) return pending;
    final work = _resumeDevice(device).whenComplete(() {
      _resuming.remove(device);
    });
    _resuming[device] = work;
    return work;
  }

  final _resuming = <String, Future<void>>{};

  Future<void> _resumeDevice(String device) async {
    if (_deviceStops[device] case final stopping?) {
      try {
        await stopping;
      } catch (_) {
        // 停止未确认的任务保留各自的待核对状态，不在这里继续。
      }
    }
    final waiting =
        _tasks.values
            .where(
              (t) =>
                  t.record.deviceId == device &&
                  transferAwaitsReconnect(t.record.status, t.record.errorCode),
            )
            .toList()
          ..sort((a, b) {
            final batch = a.record.batchId.compareTo(b.record.batchId);
            return batch != 0
                ? batch
                : a.record.itemIndex.compareTo(b.record.itemIndex);
          });
    for (final task in waiting) {
      if (_closed) return;
      if (!transferAwaitsReconnect(task.record.status, task.record.errorCode)) {
        continue;
      }
      try {
        await restartTransfer(task.record.id);
        _diagnostics?.transferResumed(device, task.record.id);
      } catch (error) {
        if (_closed ||
            !transferAwaitsReconnect(
              task.record.status,
              task.record.errorCode,
            )) {
          continue;
        }
        task.record = task.record.copyWith(
          status: FileTransferStatus.failed,
          errorCode: error is FileFailure ? error.code : 'transfer_failed',
          error: error is FileFailure ? error.message : '$error',
        );
        _diagnostics?.transferResumed(
          device,
          task.record.id,
          failureCode: task.record.errorCode,
        );
        await _save(task);
      }
    }
  }

  Future<void> _stopDevice(String device, Set<String> stopped) async {
    // 首次等待前封住新传输，并撤销本设备所有已受理准备。
    // 终态任务可能已从历史移除，worker 的设备归属仍由批次保留到真实收尾。
    final workers = _batchStates.values
        .where((state) => state.device == device)
        .map((state) => state.worker)
        .whereType<Future<void>>()
        .toList();
    final publications = _publications.cancelPending(deviceId: device);
    final preparing = _batchStates.values
        .map((state) => state.preparation)
        .whereType<_TransferPreparation>()
        .where((p) => p.device == device)
        .toList();
    for (final preparation in preparing) {
      preparation.cancellation.cancel();
    }
    final transfers = _interruptTasks(
      _tasks.values.where((t) => t.record.deviceId == device).toList(),
    );
    final prepared = (() async {
      await Future.wait(preparing.map(_closePreparation));
      final late = _tasks.values
          .where((t) => t.record.deviceId == device)
          .toList();
      stopped.addAll([
        for (final task in late)
          if (!_terminal(task.record.status)) task.record.id,
      ]);
      await _interruptTasks(late);
    })();
    await Future.wait([prepared, transfers, ...workers, publications]);
  }

  Future<void> close() {
    if (_closeConfirmed) return Future.value();
    _closed = true;
    _scheduler.close();
    return _closing ??= _close().whenComplete(() {
      _closing = null;
    });
  }

  Future<void> _close() async {
    final publications = _publications.cancelPending();
    final preparing = _batchStates.values
        .map((state) => state.preparation)
        .whereType<_TransferPreparation>()
        .toList();
    for (final preparation in preparing) {
      preparation.cancellation.cancel();
    }
    await _stopBatchEdits(
      _tasks.values.toList(),
      (_) async {},
      additionalBatches: _batchStates.keys.toList(),
    );
    await Future.wait(preparing.map(_closePreparation));
    // 准备阶段可能已提交首条日志；排空后再收束迟到登记的未启动任务。
    for (final task in _tasks.values.where(
      (t) => t.record.status == FileTransferStatus.queued,
    )) {
      task.record = task.record.copyWith(status: FileTransferStatus.cancelled);
      await _save(task);
    }
    for (final state in _batchStates.values) {
      state.activeTask?.cancellation.cancel();
    }
    try {
      await Future.wait([
        ..._batchStates.values
            .map((state) => state.worker)
            .whereType<Future<void>>(),
        publications,
      ]);
      await _retryTransferCleanups(_tasks.values, requireRecoverable: false);
      await _writes;
      await _events.close();
      _closeConfirmed = true;
    } finally {
      _retainCacheLeases();
    }
  }

  static bool _terminal(FileTransferStatus status) => switch (status) {
    .completed || .skipped || .failed || .cancelled || .interrupted => true,
    _ => false,
  };
  ({
    bool canRestart,
    bool canCancel,
    bool canExport,
    bool canExportPartial,
    bool cacheEvicted,
    String? localPath,
    String? partialLocalPath,
  })
  _projection(_TransferTask task) {
    final uncertain =
        task.record.errorCode == 'result_unknown' ||
        task.record.errorCode == 'source_changed' ||
        task.record.cleanupPending == true;
    final lifecycle = _batchStates[task.record.batchId];
    final changing =
        lifecycle != null &&
        (lifecycle.edit != null ||
            lifecycle.releasing != null ||
            lifecycle.stopping > 0);
    final canRestart =
        const [
          FileTransferStatus.failed,
          FileTransferStatus.cancelled,
          FileTransferStatus.interrupted,
        ].contains(task.record.status) &&
        !uncertain &&
        !changing;
    final canCancel =
        !_terminal(task.record.status) ||
        task.record.cleanupPending == true ||
        transferAwaitsReconnect(task.record.status, task.record.errorCode);
    final canExport =
        task.record.direction == FileTransferDirection.pull &&
        task.record.status == FileTransferStatus.completed &&
        !uncertain &&
        (task.record.kind == FileTransferKind.file ||
            task.record.treeVerified == true &&
                task.record.treeComplete == true);
    final canExportPartial =
        task.record.direction == FileTransferDirection.pull &&
        !uncertain &&
        task.record.kind == FileTransferKind.directory &&
        task.record.treeVerified == true &&
        task.record.treeComplete != true &&
        task.record.saveMode == 'directoryMerge';
    final evicted =
        task.record.direction == FileTransferDirection.pull &&
        task.record.destinationScope == FileTransferDestination.privateCache &&
        _terminal(task.record.status) &&
        FileSystemEntity.typeSync(
              task.record.destination,
              followLinks: false,
            ) ==
            FileSystemEntityType.notFound;
    return (
      canRestart: canRestart,
      canCancel: canCancel,
      canExport: canExport && !evicted,
      canExportPartial: canExportPartial && !evicted,
      cacheEvicted: evicted,
      localPath: canExport && !evicted ? task.record.destination : null,
      partialLocalPath: canExportPartial && !evicted
          ? task.record.destination
          : null,
    );
  }

  FileTransferSnapshot _snapshot(_TransferTask task) {
    final record = task.record;
    final projection = _projection(task);
    return FileTransferSnapshot(
      id: record.id,
      deviceId: record.deviceId,
      batchId: record.batchId,
      parentId: record.parentId,
      name: record.name,
      source: record.source,
      destination: record.destination,
      direction: record.direction,
      destinationScope: record.destinationScope,
      kind: record.kind,
      status: record.status,
      policy: record.policy,
      generation: record.generation,
      itemIndex: record.itemIndex,
      itemCount: record.itemCount,
      transferred: record.transferred,
      total: record.total,
      endedAt: record.endedAt,
      error: record.error,
      errorCode: record.errorCode,
      saveMode: record.saveMode,
      cleanupPending: record.cleanupPending,
      historyHidden: record.historyHidden,
      partialDestinationPossible: record.partialDestinationPossible,
      treeVerified: record.treeVerified,
      treeComplete: record.treeComplete,
      canRestart: projection.canRestart,
      canCancel: projection.canCancel,
      canExport: projection.canExport,
      canExportPartial: projection.canExportPartial,
      cacheEvicted: projection.cacheEvicted,
      localPath: projection.localPath,
      partialLocalPath: projection.partialLocalPath,
    );
  }

  @override
  Future<FileTransferCollection> readTransfers() async =>
      FileTransferCollection(
        transfers: _tasks.values.map(_snapshot).toList(),
        batches: summarizeTransferBatches(
          _tasks.values.map((task) => task.record),
        ),
      );

  @override
  Future<FileTransferSnapshot> readTransfer(String id) async {
    final task = _tasks[id];
    if (task == null) throw FileFailure('not_found', l10n.coreTransferNotFound);
    return _snapshot(task).copyWith(
      items:
          _tasks.values
              .where((item) => item.record.batchId == task.record.batchId)
              .map(_snapshot)
              .toList()
            ..sort((a, b) => a.itemIndex.compareTo(b.itemIndex)),
      batch: summarizeTransferBatches(_tasks.values.map((task) => task.record))
          .where((batch) => batch.batchId == task.record.batchId)
          .firstOrNull,
    );
  }

  void _retainExecution(_TransferTask task, Object error) {
    if (error is FileExecutionCleanupFailure) {
      final cleanup = _transferCleanups.putIfAbsent(
        task.record.id,
        _TransferCleanup.new,
      );
      cleanup.resources.add(error.execution);
    }
  }

  void _markCleanupPending(_TransferTask task, Object error) {
    task.record = task.record.copyWith(
      cleanupPending: true,
      status: FileTransferStatus.failed,
      errorCode: 'result_unknown',
      partialDestinationPossible: true,
      error: '$error',
    );
    if (executor case final ScopedFileExecutor scope) {
      task.record = task.record.copyWith(
        cleanupScopeKey: scope.fileScopeKey,
        cleanupScopeId: scope.fileScopeId,
      );
    }
  }

  Future<void> _retryTransferCleanups(
    Iterable<_TransferTask> tasks, {
    bool requireRecoverable = true,
  }) async {
    Object? failure;
    StackTrace? failureStack;
    final selected = tasks.toList();
    for (final task in selected) {
      final cleanup = _transferCleanups[task.record.id];
      if (cleanup == null) {
        if (requireRecoverable && task.record.cleanupPending == true) {
          failure ??= FileFailure(
            'result_unknown',
            l10n.coreTransferCleanupReceiptUnknown,
          );
          failureStack ??= StackTrace.current;
        }
        continue;
      }
      try {
        await (cleanup.closing ??= _retryTransferCleanup(
          task,
          cleanup,
        ).whenComplete(() => cleanup.closing = null));
      } catch (error, stack) {
        failure ??= error;
        failureStack ??= stack;
      }
    }
    for (final batch in selected.map((t) => t.record.batchId).toSet()) {
      await _releaseBatchLeaseIfSafe(batch);
    }
    if (failure != null) Error.throwWithStackTrace(failure, failureStack!);
  }

  Future<void> _retryTransferCleanup(
    _TransferTask task,
    _TransferCleanup cleanup,
  ) async {
    Object? failure;
    for (final resource in cleanup.resources.toList()) {
      try {
        await resource.close();
        cleanup.resources.remove(resource);
      } catch (error) {
        failure ??= error;
      }
    }
    // 原 reader 可能仍写入片段，不能抢先释放 part 或按路径删除。
    if ((failure, cleanup.partPath) case (null, final String path)) {
      try {
        await executor.mutate(
          task.record.deviceId,
          'releasePart',
          path,
          local: true,
          cancellation: FileCancellation(),
        );
        cleanup.partPath = null;
      } catch (error) {
        _retainExecution(task, error);
        failure = error;
      }
    }
    if (failure != null) {
      _markCleanupPending(
        task,
        cleanup.executionFailure == null
            ? failure
            : (execution: cleanup.executionFailure, cleanup: failure),
      );
      await _save(task);
      throw FileFailure(
        'file_cleanup_unconfirmed',
        l10n.coreTransferResourcesUnreleasedDetail('$failure'),
      );
    }
    // 只恢复当时已经明确的结果；提交回执未知不会因 close 成功变为取消成功。
    final outcome = cleanup.outcome!;
    task.record = task.record.copyWith(
      status: outcome.status,
      errorCode: outcome.errorCode,
      error: outcome.error,
      partialDestinationPossible: outcome.partialDestinationPossible,
      temporaryPath: outcome.clearTemporaryPath
          ? null
          : task.record.temporaryPath,
      cleanupPending: false,
    );
    await _save(task);
    _transferCleanups.remove(task.record.id);
  }

  Future<void> _releaseBatchLeaseIfSafe(String batch) async {
    final previous = _batchStates[batch];
    if (previous?.edit != null) return;
    if (previous?.releasing case final pending?) {
      await pending;
      return;
    }
    final tasks = _tasks.values.where((t) => t.record.batchId == batch);
    if (tasks.every(
      (t) =>
          _terminal(t.record.status) &&
          t.record.cleanupPending != true &&
          !_transferCleanups.containsKey(t.record.id) &&
          t.record.partialDestinationPossible != true &&
          t.record.errorCode != 'result_unknown',
    )) {
      final lease = previous?.lease;
      if (lease != null) {
        final lifecycle = _batchState(batch);
        // 释放旧预算同样占用准入，不能在 await 期间被重启复用。
        final result = (() async {
          await cache!.release(lease);
          if (lifecycle.lease == lease) lifecycle.lease = null;
        })();
        final releasing = result.whenComplete(() {
          lifecycle.releasing = null;
          _forgetIdleBatch(batch, lifecycle);
        });
        lifecycle.releasing = releasing;
        await releasing;
      }
    }
  }

  Future<void> _releasePreparationLease(_TransferPreparation preparation) {
    return preparation.releasing ??=
        (() async {
          final lease = preparation.lease;
          if (lease == null) return;
          try {
            await cache!.release(lease);
          } catch (error) {
            throw FileFailure(
              'file_cleanup_unconfirmed',
              l10n.coreTransferFirstBatchBudgetUnreleased(error),
            );
          }
          preparation.lease = null;
        })().whenComplete(() {
          preparation.releasing = null;
        });
  }

  Future<void> _closePreparation(_TransferPreparation preparation) async {
    preparation.cancellation.cancel();
    await preparation.finished.future;
    await _releasePreparationLease(preparation);
    final state = _batchStates[preparation.batch];
    if (identical(state?.preparation, preparation)) {
      state!.preparation = null;
      _forgetIdleBatch(preparation.batch, state);
    }
  }

  _BatchEdit _beginBatchEdit(String batch, _BatchEditKind kind) {
    _check();
    final lifecycle = _batchState(batch);
    if (lifecycle.stopping > 0 ||
        lifecycle.edit != null ||
        lifecycle.releasing != null) {
      throw FileFailure('transfer_active', l10n.coreTransferBatchBusy);
    }
    final edit = _BatchEdit(kind);
    lifecycle.edit = edit;
    return edit;
  }

  Map<String, _BatchEdit> _beginBatchEdits(
    Set<String> batches,
    _BatchEditKind kind,
  ) {
    _check();
    // 先检查全部受影响批次，再同步取得准入，不能留下部分已占用的子树。
    for (final batch in batches) {
      final lifecycle = _batchStates[batch];
      if (lifecycle != null &&
          (lifecycle.stopping > 0 ||
              lifecycle.edit != null ||
              lifecycle.releasing != null)) {
        throw FileFailure('transfer_active', l10n.coreTransferBatchBusy);
      }
    }
    return {for (final batch in batches) batch: _beginBatchEdit(batch, kind)};
  }

  Future<void> _releaseEditLease(String batch, _BatchEdit edit) {
    return edit.releasing ??=
        (() async {
          if (edit.lease case final lease?) {
            try {
              await cache!.release(lease);
            } catch (error) {
              throw FileFailure(
                'file_cleanup_unconfirmed',
                l10n.coreTransferBatchBudgetUnreleased(error),
              );
            }
            final state = _batchStates[batch];
            if (state?.lease == lease) state!.lease = null;
            edit.lease = null;
          }
        })().whenComplete(() {
          edit.releasing = null;
        });
  }

  void _forgetBatchEdit(String batch, _BatchEdit edit) {
    final lifecycle = _batchStates[batch];
    if (identical(lifecycle?.edit, edit)) lifecycle!.edit = null;
    if (lifecycle != null) _forgetIdleBatch(batch, lifecycle);
  }

  void _forgetIdleBatch(String batch, _TransferBatch state) {
    if (state.isIdle && identical(_batchStates[batch], state)) {
      _batchStates.remove(batch);
    }
  }

  Future<void> _endBatchEdit(String batch, _BatchEdit edit) async {
    try {
      await _releaseEditLease(batch, edit);
      _forgetBatchEdit(batch, edit);
    } finally {
      // 完成只表示原异步操作已交接；清理失败时 edit 及精确 lease 仍登记着。
      edit.finished.complete();
    }
  }

  Future<void> _stopBatchEdits(
    List<_TransferTask> tasks,
    Future<void> Function(List<_TransferTask>) action, {
    Iterable<String> additionalBatches = const [],
  }) async {
    final batches = tasks.map((task) => task.record.batchId).toSet()
      ..addAll(additionalBatches);
    final held = <String, _TransferBatch>{};
    for (final batch in batches) {
      final lifecycle = _batchState(batch);
      lifecycle.stopping++;
      held[batch] = lifecycle;
      if (lifecycle.edit?.kind == _BatchEditKind.restart) {
        lifecycle.edit!.cancellation.cancel();
      }
    }
    try {
      Object? failure;
      StackTrace? failureStack;
      for (final entry in held.entries) {
        final edit = entry.value.edit;
        final releasing = entry.value.releasing;
        try {
          if (edit != null) {
            await edit.finished.future;
            await _releaseEditLease(entry.key, edit);
            _forgetBatchEdit(entry.key, edit);
          }
          await releasing;
        } catch (error, stack) {
          failure ??= error;
          failureStack ??= stack;
        }
      }
      if (failure != null) Error.throwWithStackTrace(failure, failureStack!);
      // 删除可能已在原编辑中确认，不能拿脱离任务表的旧任务对象再追加日志。
      await action(
        tasks.where((task) => identical(_tasks[task.record.id], task)).toList(),
      );
    } finally {
      for (final entry in held.entries) {
        entry.value.stopping--;
        _forgetIdleBatch(entry.key, entry.value);
      }
    }
  }

  /// 用户取消：包括放弃等待重连的任务，结果是「已取消」，不再随重连继续。
  Future<void> _cancelTasks(List<_TransferTask> tasks) => _stopBatchEdits(
    tasks,
    (settled) => _cancelSettledTasks(settled, disconnected: false),
  );

  /// 设备连接断开：停下在途和排队的任务并记为「已中断」；已在等待重连的任务原样保留。
  Future<void> _interruptTasks(List<_TransferTask> tasks) => _stopBatchEdits(
    tasks,
    (settled) => _cancelSettledTasks(settled, disconnected: true),
  );

  Future<void> _cancelSettledTasks(
    List<_TransferTask> tasks, {
    required bool disconnected,
  }) async {
    final active = tasks
        .where(
          (t) =>
              !_terminal(t.record.status) ||
              !disconnected &&
                  transferAwaitsReconnect(t.record.status, t.record.errorCode),
        )
        .toList();
    for (final task in active) {
      final running = _batchStates[task.record.batchId]?.activeTask;
      final token = running?.taskId == task.record.id
          ? running?.cancellation
          : null;
      // 用户的停止优先于同时发生的断线：先断线、后被用户停止的任务不再继续。
      task.stoppedByDisconnect = disconnected;
      if (token != null) {
        task.record = task.record.copyWith(
          status: FileTransferStatus.cancelling,
        );
      } else if (disconnected) {
        _interruptByDisconnect(task);
      } else {
        // 放弃等待重连的任务：结果是用户取消，不再随重连继续。
        final abandoned = transferAwaitsReconnect(
          task.record.status,
          task.record.errorCode,
        );
        task.record = task.record.copyWith(
          status: FileTransferStatus.cancelled,
          errorCode: abandoned ? 'cancelled' : task.record.errorCode,
          error: abandoned ? l10n.coreTransferCancelled : task.record.error,
        );
      }
      token?.cancel();
    }
    for (final task in active) {
      await _save(task);
    }
    // 排队批次不必等其他设备释放名额；在途 worker 仍须真实收尾。
    final batches = tasks.map((t) => t.record.batchId).toSet();
    for (final batch in batches) {
      if (!_tasks.values.any(
        (task) =>
            task.record.batchId == batch &&
            task.record.status == FileTransferStatus.queued,
      )) {
        _scheduler.cancelQueued(batch);
      }
    }
    await Future.wait(
      batches.map((b) => _batchStates[b]?.worker).whereType<Future<void>>(),
    );
    await _retryTransferCleanups(tasks);
    for (final task in active.where(
      (t) => t.record.status == FileTransferStatus.cancelling,
    )) {
      if (disconnected && task.record.saveMode != 'committing') {
        _interruptByDisconnect(task);
        await _save(task);
        continue;
      }
      task.record = task.record.copyWith(status: FileTransferStatus.cancelled);
      if (task.record.saveMode == 'committing') {
        task.record = task.record.copyWith(errorCode: 'result_unknown');
        task.record = task.record.copyWith(partialDestinationPossible: true);
      }
      await _save(task);
    }
  }

  Future<void> _cancelBatch(String batch) async {
    final tasks = _tasks.values
        .where((t) => t.record.batchId == batch)
        .toList();
    if (tasks.isEmpty) {
      throw FileFailure('not_found', l10n.coreTransferBatchNotFound);
    }
    await _cancelTasks(tasks);
  }

  /// 暂存呈现只读取现有任务，不改变其进度、授权或保护寿命。
  List<CacheProtection> get cacheSources => [
    for (final task in _tasks.values)
      if (task.record.direction == FileTransferDirection.pull &&
          task.record.destinationScope == FileTransferDestination.privateCache)
        CacheProtection(
          path: task.record.destination,
          name: task.record.name,
          sourceDeviceId: task.record.deviceId,
          sourcePath: task.record.source,
          transferId: task.record.id,
          canExport: _projection(task).canExport,
          reason:
              task.record.errorCode == 'result_unknown' ||
                  task.record.partialDestinationPossible == true
              ? AppText(
                  'coreTransferPullResultPending',
                  (l10n) => l10n.coreTransferPullResultPending,
                )
              : AppText('coreTransferInUse', (l10n) => l10n.coreTransferInUse),
        ),
  ];

  @override
  Future<FileTransferSubmission> startTransfer(
    FileTransferPlan plan, {
    String? shareId,
  }) async {
    if (shareId != null && plan.direction == FileTransferDirection.push) {
      _checkTransferAdmission(plan.deviceId);
      return _publications.submit(plan, shareId: shareId);
    }
    return _startTransfer(plan, shareId: shareId);
  }

  Future<FileTransferSubmission> _startTransfer(
    FileTransferPlan plan, {
    String? shareId,
    String? publicationBatchId,
  }) async {
    final device = plan.deviceId;
    final push = plan.direction == FileTransferDirection.push;
    final selections = plan.items;
    final policy = plan.conflict;
    final destinationScope = plan.destination;
    _checkTransferAdmission(device);
    if (selections.isEmpty || selections.length > 1000) {
      throw FileFailure('invalid_argument', l10n.coreTransferSelectionInvalid);
    }
    if (plan.destination == FileTransferDestination.privateCache &&
        cache == null) {
      throw FileFailure(
        'cache_unavailable',
        l10n.coreTransferPrivateCacheNotConfigured,
      );
    }
    if (publicationBatchId != null &&
        (shareId == null ||
            _batchStates.containsKey(publicationBatchId) ||
            _tasks.values.any(
              (task) => task.record.batchId == publicationBatchId,
            ))) {
      throw FileFailure(
        'invalid_argument',
        l10n.coreTransferPublishNeedsNewBatch,
      );
    }
    final batch = publicationBatchId ?? const Uuid().v4(),
        token = FileCancellation();
    final pending =
        Queue<
          ({String source, String destination, String? parent, int depth})
        >();
    final selected = <_TransferTask>[];
    final destinations = <String>{};
    var pathBytes = 0;
    void enqueue(String source, String destination, String? parent, int depth) {
      final bytes =
          utf8.encode(source).length + utf8.encode(destination).length;
      if (selected.length + pending.length >= 10000 ||
          depth > 64 ||
          bytes > 16 * 1024 * 1024 - pathBytes) {
        throw FileFailure('tree_limit', l10n.coreTransferTreeLimit);
      }
      if (!destinations.add(destination)) {
        throw FileFailure(
          'duplicate_destination',
          l10n.coreTransferDuplicateDestination,
        );
      }
      pathBytes += bytes;
      pending.add((
        source: source,
        destination: destination,
        parent: parent,
        depth: depth,
      ));
    }

    for (final item in selections) {
      final source = item.source, destination = item.destination;
      if (push) {
        if (!p.isAbsolute(source)) {
          throw FileFailure('invalid_path', l10n.coreTransferSourceNotAbsolute);
        }
        FilePaths.remote(destination);
      } else {
        FilePaths.remote(source);
        if (!p.isAbsolute(destination)) {
          throw FileFailure(
            'invalid_path',
            l10n.coreTransferDestinationNotAbsolute,
          );
        }
      }
      enqueue(source, destination, null, 0);
    }
    final timer = Timer(const Duration(seconds: 120), token.cancel);
    final preparation = _TransferPreparation(batch, device, token);
    final state = _batchState(batch, device: device);
    state.preparation = preparation;
    try {
      // Source lookup is admitted preparation too: stop/close must cancel it
      // and await its actual exit before allowing a successor connection.
      if (push &&
          shareId == null &&
          publication is ManagedFilePublicationLeases) {
        final owner = await (publication! as ManagedFilePublicationLeases)
            .ownerForSources(selections.map((item) => item.source).toList());
        token.check();
        _check();
        if (owner != null) {
          timer.cancel();
          _checkTransferAdmission(plan.deviceId);
          return await _publications.submit(plan, shareId: owner);
        }
      }
      while (pending.isNotEmpty) {
        token.check();
        final (:source, :destination, :parent, :depth) = pending.removeFirst();
        final stamp = await executor.stat(
          device,
          source,
          local: push,
          followStorageAlias: !push && parent == null,
          cancellation: token,
        );
        final id = const Uuid().v4();
        final task = _TransferTask(
          FileTransferRecord(
            id: id,
            shareId: shareId,
            deviceId: device,
            direction: plan.direction,
            source: source,
            destination: destination,
            name: push ? p.basename(source) : p.posix.basename(source),
            status: stamp.isFile || stamp.isDirectory
                ? FileTransferStatus.queued
                : FileTransferStatus.skipped,
            total: stamp.isFile ? stamp.size : 0,
            policy: policy,
            createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
            batchId: batch,
            itemIndex: selected.length,
            sourceStamp: stamp,
            kind: FileTransferKind.values.byName(stamp.kind),
            parentId: parent,
            destinationScope: destinationScope,
          ),
        );
        selected.add(task);
        if (stamp.isDirectory) {
          final remaining = 10000 - selected.length - pending.length;
          final children = await executor.list(
            device,
            source,
            local: push,
            // At capacity one entry distinguishes an empty directory from an
            // overflowing tree without an unbounded enumeration.
            limit: max(1, remaining),
            cancellation: token,
          );
          if (children.truncated || children.entries.length > remaining) {
            throw FileFailure('tree_limit', l10n.coreTransferFolderTooLarge);
          }
          for (final child in children.entries) {
            final name = child.pathName;
            if (name == null || child.error != null) {
              throw child.error ??
                  FileFailure(
                    'invalid_filename',
                    l10n.coreTransferUnsafeFileName,
                  );
            }
            enqueue(
              push ? p.join(source, name) : p.posix.join(source, name),
              push
                  ? p.posix.join(destination, name)
                  : p.join(destination, name),
              id,
              depth + 1,
            );
          }
        }
      }
      if (!push && destinationScope == FileTransferDestination.privateCache) {
        final reservations = <FileCacheReservation>[];
        final totals = <String, int>{};
        for (final task in selected.reversed) {
          final id = task.record.id;
          final size = (totals[id] ?? 0) + (task.record.total ?? 0);
          totals[id] = size;
          final parent = task.record.parentId;
          if (parent is String) totals[parent] = (totals[parent] ?? 0) + size;
        }
        for (final root in selected.where((t) => t.record.parentId == null)) {
          final size = totals[root.record.id]!;
          reservations.add(
            FileCacheReservation(
              root.record.destination,
              root.record.kind == FileTransferKind.file ? 0 : size,
            ),
          );
          if (root.record.kind == FileTransferKind.file) {
            reservations.add(
              FileCacheReservation(
                p.join(
                  p.dirname(root.record.destination),
                  '.interop-${root.record.id}-${root.record.generation}.part',
                ),
                size,
              ),
            );
          }
        }
        token.check();
        _check();
        final lease = await cache!.reserve(reservations);
        preparation.lease = lease;
        token.check();
        _check();
        state.lease = lease;
      }
      token.check();
      _check();
      // 首个日志提交后可能结果未知，预算转交批次，不能再按未发布释放。
      preparation.lease = null;
      for (final task in selected) {
        task.record = task.record.copyWith(itemCount: selected.length);
        _tasks[task.record.id] = task;
        await _save(task);
      }
    } finally {
      timer.cancel();
      try {
        await _releasePreparationLease(preparation);
        state.preparation = null;
        _forgetIdleBatch(batch, state);
      } finally {
        preparation.finished.complete();
      }
    }
    token.check();
    _check();
    _schedule(batch);
    return FileTransferSubmission(
      batchId: batch,
      transferId: selected.first.record.id,
      status: FileTransferAdmission.queued,
      itemCount: selected.length,
    );
  }

  void _schedule(String batch) {
    if (_closed) return;
    final state = _batchState(batch);
    if (state.worker != null) return;
    // 在执行前固定归属；结束前删除历史也不能丢掉目录变更通知。
    state.directories = {
      for (final task in _tasks.values)
        if (task.record.batchId == batch &&
            task.record.direction == FileTransferDirection.push)
          (
            deviceId: task.record.deviceId,
            path: p.posix.dirname(task.record.destination),
          ),
    };
    final job = _scheduler
        .schedule(batch, () => _runBatch(batch, state))
        .whenComplete(() => _finishBatch(batch));
    state.worker = job;
    unawaited(
      job.then<void>(
        (_) {
          state.worker = null;
          _changedDirectories.addAll(state.directories);
          if (!_closed &&
              _tasks.values.any(
                (t) =>
                    t.record.batchId == batch &&
                    t.record.status == FileTransferStatus.queued,
              ) &&
              !_tasks.values.any(
                (t) =>
                    t.record.batchId == batch &&
                    t.record.status == FileTransferStatus.conflict,
              )) {
            _schedule(batch);
          }
          _forgetIdleBatch(batch, state);
          _notifyChangedDirectories();
        },
        onError: (Object error, StackTrace stack) {
          state.worker = null;
          _changedDirectories.addAll(state.directories);
          _forgetIdleBatch(batch, state);
          _notifyChangedDirectories();
          if (!_events.isClosed) {
            _events.add(FileTransferFailed(batch, error));
          }
        },
      ),
    );
  }

  void _notifyChangedDirectories() {
    if (_closed || _events.isClosed) return;
    final writing = {
      for (final state in _batchStates.values)
        if (state.worker != null) ...state.directories,
    };
    for (final target in _changedDirectories.toList()) {
      // 两个批次并发写同一目录时，等最后一个执行者收尾再通知。
      if (writing.contains(target)) continue;
      _changedDirectories.remove(target);
      _events.add(FileTransferDirectoryChanged(target.deviceId, target.path));
    }
  }

  Future<void> _runBatch(String batch, _TransferBatch state) async {
    // 名额由调度队列交付，每个批次内顺序执行并完成原执行资源的收尾。
    if (_closed) return;
    final tasks = _tasks.values.where((t) => t.record.batchId == batch).toList()
      ..sort((a, b) => a.record.itemIndex.compareTo(b.record.itemIndex));
    for (final task in tasks) {
      if (_closed || task.record.status == FileTransferStatus.conflict) break;
      if (task.record.status != FileTransferStatus.queued) continue;
      final token = FileCancellation();
      state.activeTask = (taskId: task.record.id, cancellation: token);
      task.stoppedByDisconnect = null;
      try {
        await _runTask(task, token);
      } on FileFailure catch (e) {
        _retainExecution(task, e);
        final unknown =
            task.record.saveMode == 'committing' &&
            e.code != 'atomic_save_unavailable' &&
            e.code != 'conflict';
        // 复制途中连接断开，或设备停止因断线停下了执行：记为可续传的中断，
        // 不当作失败，也不当作用户取消。
        final disconnected =
            !unknown &&
            (isDeviceDisconnectFailure(e.code) ||
                e.code == 'cancelled' && task.stoppedByDisconnect == true);
        final status = switch (e.code) {
          _ when disconnected => FileTransferStatus.interrupted,
          'conflict' => FileTransferStatus.conflict,
          'cancelled' => FileTransferStatus.cancelled,
          _ => FileTransferStatus.failed,
        };
        final errorCode = disconnected
            ? transferDisconnectedCode
            : (status == FileTransferStatus.failed ||
                      status == FileTransferStatus.cancelled) &&
                  unknown
            ? 'result_unknown'
            : e.code;
        task.record = task.record.copyWith(
          status: status,
          errorCode: errorCode,
          partialDestinationPossible: errorCode == 'result_unknown',
          error: disconnected ? l10n.coreTransferDeviceDisconnected : e.message,
        );
        if (disconnected) {
          _diagnostics?.transferInterrupted(
            task.record.deviceId,
            task.record.id,
            cause: e.code,
          );
        }
        _retainFailedTaskOutcome(task, token);
        await _save(task);
      } catch (e) {
        final unknown = task.record.saveMode == 'committing';
        task.record = task.record.copyWith(
          status: FileTransferStatus.failed,
          errorCode: unknown ? 'result_unknown' : 'transfer_failed',
          partialDestinationPossible: unknown,
          error: '$e',
        );
        _retainFailedTaskOutcome(task, token);
        await _save(task);
      } finally {
        state.activeTask = null;
      }
      if (task.record.status == FileTransferStatus.conflict) break;
    }
    final children = _children(tasks);
    for (final task in tasks.reversed.where(
      (t) =>
          t.record.kind == FileTransferKind.directory &&
          t.record.status == FileTransferStatus.completed,
    )) {
      task.record = task.record.copyWith(
        treeVerified: true,
        treeComplete: (children[task.record.id] ?? const []).every(
          (child) =>
              child.record.status == FileTransferStatus.completed &&
              (child.record.kind != FileTransferKind.directory ||
                  child.record.treeVerified == true &&
                      child.record.treeComplete == true),
        ),
      );
      await _save(task);
    }
  }

  Future<void> _finishBatch(String batch) async {
    await _releaseBatchLeaseIfSafe(batch);
    try {
      await reconcileShares();
    } catch (_) {
      // 无法取得持久证明时继续保留来源租约。
    }
  }

  void _retainFailedTaskOutcome(
    _TransferTask task,
    FileCancellation cancellation,
  ) {
    final cleanup = _transferCleanups[task.record.id];
    if (cleanup == null) return;
    if (cleanup.outcome == null) {
      // 提交前取消且原资源真正排空后，可以确认取消；提交阶段继续保留未知结果。
      // 断线停下的执行在资源排空后恢复为「已中断」，随重连继续。
      if (transferAwaitsReconnect(task.record.status, task.record.errorCode)) {
        cleanup.outcome = FileTransferOutcome.fromRecord(task.record);
      } else if (cancellation.isCancelled &&
          task.record.saveMode != 'committing') {
        cleanup.outcome = FileTransferOutcome(
          status: FileTransferStatus.cancelled,
          errorCode: 'cancelled',
          error: l10n.coreTransferCancelled,
          partialDestinationPossible: false,
        );
      } else {
        cleanup.outcome = FileTransferOutcome.fromRecord(task.record);
        if (cleanup.executionFailure case final FileFailure original) {
          final unknown =
              task.record.saveMode == 'committing' &&
                  original.code != 'atomic_save_unavailable' ||
              original.code == 'result_unknown';
          cleanup.outcome = FileTransferOutcome(
            status: original.code == 'cancelled'
                ? FileTransferStatus.cancelled
                : FileTransferStatus.failed,
            errorCode: unknown ? 'result_unknown' : original.code,
            error: original.message,
            partialDestinationPossible: unknown,
          );
        }
      }
    }
    _markCleanupPending(
      task,
      task.record.error ?? l10n.coreTransferResourcesUnreleased,
    );
  }

  Future<FileStamp?> _destination(
    _TransferTask task,
    FileCancellation token,
  ) async {
    try {
      return await executor.stat(
        task.record.deviceId,
        task.record.destination,
        local: task.record.direction == FileTransferDirection.pull,
        cancellation: token,
      );
    } on FileFailure catch (e) {
      if (e.code == 'not_found') return null;
      rethrow;
    }
  }

  Future<void> _runTask(_TransferTask task, FileCancellation token) async {
    final device = task.record.deviceId, source = task.record.source;
    final push = task.record.direction == FileTransferDirection.push;
    final parent = _tasks[task.record.parentId];
    if (parent != null &&
        parent.record.status != FileTransferStatus.completed) {
      task.record = task.record.copyWith(
        status: FileTransferStatus.skipped,
        errorCode: 'parent_incomplete',
      );
      await _save(task);
      return;
    }
    final expected = task.record.sourceStamp;
    if (expected == null) {
      throw FileFailure(
        'source_changed',
        l10n.coreTransferSourceIdentityMissing,
      );
    }
    if (await executor.stat(
          device,
          source,
          local: push,
          followStorageAlias: !push && parent == null,
          cancellation: token,
        ) !=
        expected) {
      throw FileFailure('source_changed', l10n.coreTransferSourceChanged);
    }
    var ancestor = parent;
    for (var depth = 0; ancestor != null && depth < 64; depth++) {
      final state = await executor.stat(
        device,
        ancestor.record.destination,
        local: !push,
        cancellation: token,
      );
      if (!state.isDirectory) {
        throw FileFailure(
          'source_changed',
          l10n.coreTransferDestinationParentChanged,
        );
      }
      ancestor = _tasks[ancestor.record.parentId];
    }
    var existing = await _destination(task, token);
    if (existing != null && !(expected.isDirectory && existing.isDirectory)) {
      switch (task.record.policy) {
        case FileTransferConflict.skip:
          task.record = task.record.copyWith(
            status: FileTransferStatus.skipped,
          );
          await _save(task);
          return;
        case FileTransferConflict.ask:
          throw FileFailure('conflict', l10n.coreTransferConflictAsk);
        case FileTransferConflict.replace:
          if (expected.isDirectory || !existing.isFile) {
            throw FileFailure('conflict', l10n.coreTransferCantReplace);
          }
        case FileTransferConflict.keepBoth:
          final original = task.record.destination;
          var found = false;
          for (var i = 1; i <= 10000; i++) {
            final context = push ? p.posix : p.context;
            task.record = task.record.copyWith(
              destination: context.join(
                context.dirname(original),
                '${context.basenameWithoutExtension(original)} ($i)${context.extension(original)}',
              ),
            );
            if (await _destination(task, token) == null) {
              found = true;
              existing = null;
              break;
            }
          }
          if (!found) {
            throw FileFailure('conflict', l10n.coreTransferNoFreeName);
          }
          if (expected.isDirectory) {
            final replacement = task.record.destination;
            final context = push ? p.posix : p.context;
            for (final child in _subtree([task]).skip(1)) {
              child.record = child.record.copyWith(
                destination: context.join(
                  replacement,
                  context.relative(child.record.destination, from: original),
                ),
              );
              await _save(child);
            }
          }
      }
    }
    token.check();
    final destination = task.record.destination;
    if (expected.isDirectory) {
      task.record = task.record.copyWith(
        status: FileTransferStatus.finalizing,
        saveMode: 'committing',
      );
      await _save(task);
      if (existing == null) {
        await executor.mutate(
          device,
          'mkdir',
          destination,
          local: !push,
          cancellation: token,
        );
      }
      task.record = task.record.copyWith(
        saveMode: 'directoryMerge',
        status: FileTransferStatus.completed,
      );
      await _save(task);
      return;
    }
    final temporary = push
        ? '$destination.interop-${task.record.id}-${task.record.generation}.part'
        : p.join(
            p.dirname(destination),
            '.interop-${task.record.id}-${task.record.generation}.part',
          );
    task.record = task.record.copyWith(
      temporaryPath: temporary,
      status: FileTransferStatus.running,
    );
    await _save(task);
    Object? executionFailure;
    var committed = false;
    try {
      final count = await executor.copy(
        device,
        source,
        temporary,
        push: push,
        expected: expected,
        cancellation: token,
        onProgress: (bytes) {
          task.record = task.record.copyWith(transferred: bytes);
          if (!_events.isClosed) {
            _events.add(FileTransferProgress(task.record.id, bytes));
          }
        },
      );
      task.record = task.record.copyWith(
        transferred: count,
        status: FileTransferStatus.finalizing,
        saveMode: 'committing',
      );
      await _save(task);
      token.check();
      final saveMode = await executor.mutate(
        device,
        'commit',
        temporary,
        destination: destination,
        local: !push,
        replace: task.record.policy == FileTransferConflict.replace,
        cancellation: token,
      );
      task.record = task.record.copyWith(saveMode: saveMode);
      committed = true;
    } catch (error) {
      executionFailure = error;
      _retainExecution(task, error);
      _transferCleanups[task.record.id]?.executionFailure = error;
      rethrow;
    } finally {
      if (!push) {
        final retained = _transferCleanups[task.record.id];
        if (retained != null) {
          retained.partPath = temporary;
        } else {
          try {
            await executor.mutate(
              device,
              'releasePart',
              temporary,
              local: true,
              cancellation: FileCancellation(),
            );
          } catch (error) {
            _retainExecution(task, error);
            final cleanup = _transferCleanups.putIfAbsent(
              task.record.id,
              _TransferCleanup.new,
            );
            cleanup.partPath = temporary;
            cleanup.executionFailure = executionFailure;
            if (committed) {
              cleanup.outcome = const FileTransferOutcome(
                status: FileTransferStatus.completed,
                errorCode: null,
                error: null,
                partialDestinationPossible: false,
                clearTemporaryPath: true,
              );
            }
            throw FileFailure(
              'file_cleanup_unconfirmed',
              executionFailure == null
                  ? l10n.coreTransferCleanupFailed(error)
                  : l10n.coreTransferExecutionAndCleanupFailed(
                      '$executionFailure',
                      error,
                    ),
            );
          }
        }
      }
    }
    task.record = task.record.copyWith(
      status: FileTransferStatus.completed,
      temporaryPath: null,
    );
    await _save(task);
  }

  static Map<String, List<_TransferTask>> _children(
    Iterable<_TransferTask> tasks,
  ) {
    final children = <String, List<_TransferTask>>{};
    for (final task in tasks) {
      final parent = task.record.parentId;
      if (parent is String) children.putIfAbsent(parent, () => []).add(task);
    }
    return children;
  }

  List<_TransferTask> _subtree(Iterable<_TransferTask> roots) {
    final children = _children(_tasks.values);
    final pending = Queue<_TransferTask>()..addAll(roots);
    final selected = <_TransferTask>[];
    final seen = <String>{};
    while (pending.isNotEmpty) {
      final task = pending.removeFirst();
      if (!seen.add(task.record.id)) continue;
      selected.add(task);
      pending.addAll(children[task.record.id] ?? const []);
    }
    return selected;
  }

  @override
  Future<void> cancelTransfer(FileTransferTarget target) => switch (target) {
    FileTransferTaskTarget(:final id) => _cancelTask(id),
    FileTransferBatchTarget(:final id) => _cancelBatch(id),
  };

  Future<void> _cancelTask(String id) async {
    final task = _tasks[id];
    if (task == null) throw FileFailure('not_found', l10n.coreTransferNotFound);
    await _cancelTasks(_subtree([task]));
  }

  @override
  Future<FileTransferSnapshot> resolveConflict(
    String id,
    FileTransferConflict policy, {
    bool applyToAll = false,
  }) => _resolveTransfer(id, policy: policy, applyToAll: applyToAll);

  @override
  Future<FileTransferSnapshot> restartTransfer(
    String id, {
    FileTransferConflict? policy,
    bool applyToAll = false,
  }) => _resolveTransfer(
    id,
    policy: policy,
    restart: true,
    applyToAll: applyToAll,
  );

  Future<FileTransferSnapshot> _resolveTransfer(
    String id, {
    FileTransferConflict? policy,
    bool restart = false,
    bool applyToAll = false,
  }) async {
    _check();
    final task = _tasks[id];
    if (task == null) throw FileFailure('not_found', l10n.coreTransferNotFound);
    _checkTransferAdmission(task.record.deviceId);
    if (task.record.cleanupPending == true) {
      throw FileFailure(
        'restart_unavailable',
        l10n.coreTransferRestartUnreleased,
      );
    }
    if (task.record.status != FileTransferStatus.conflict &&
        (!restart || !_projection(task).canRestart)) {
      throw FileFailure('restart_unavailable', l10n.coreTransferRestartUnsafe);
    }
    final selectedPolicy = policy ?? task.record.policy;
    final batch = task.record.batchId;
    final edit = _beginBatchEdit(batch, _BatchEditKind.restart);
    try {
      if (task.record.direction == FileTransferDirection.pull &&
          task.record.destinationScope ==
              FileTransferDestination.privateCache &&
          _batchStates[batch]?.lease == null) {
        final next = (task.record.generation) + 1;
        final lease = await cache!.reserve([
          FileCacheReservation(
            task.record.destination,
            task.record.kind == FileTransferKind.directory
                ? task.record.total ?? 0
                : 0,
          ),
          if (task.record.kind == FileTransferKind.file)
            FileCacheReservation(
              p.join(
                p.dirname(task.record.destination),
                '.interop-${task.record.id}-$next.part',
              ),
              task.record.total ?? 0,
            ),
        ]);
        edit.lease = lease;
        _batchStates[batch]!.lease = lease;
      }
      edit.cancellation.check();
      _check();
      task.record = task.record.copyWith(
        policy: selectedPolicy,
        generation: task.record.generation + 1,
        historyHidden: false,
        status: FileTransferStatus.queued,
        error: null,
        errorCode: null,
        transferred: 0,
      );
      // 排队状态开始提交后，预算归持久批次保护，不再属于可撤回的准备阶段。
      edit.lease = null;
      await _save(task);
      edit.cancellation.check();
      _check();
      if (applyToAll) {
        for (final candidate in _tasks.values.where(
          (t) =>
              t.record.batchId == task.record.batchId &&
              t.record.status == FileTransferStatus.queued,
        )) {
          candidate.record = candidate.record.copyWith(policy: selectedPolicy);
          await _save(candidate);
        }
      }
      edit.cancellation.check();
      _check();
      _schedule(task.record.batchId);
      return _snapshot(task);
    } finally {
      await _endBatchEdit(batch, edit);
    }
  }

  @override
  Future<List<String>> removeTransfer(FileTransferTarget target) async {
    _check();
    final (id: id, :batch) = switch (target) {
      FileTransferTaskTarget(:final id) => (id: id, batch: false),
      FileTransferBatchTarget(:final id) => (id: id, batch: true),
    };
    final root = _tasks[id];
    final selected = _subtree(
      batch
          ? _tasks.values.where((t) => t.record.batchId == id)
          : root == null
          ? const <_TransferTask>[]
          : [root],
    );
    final ids = selected.map((t) => t.record.id).toSet();
    final batches = selected.map((t) => t.record.batchId).toSet();
    final edits = _beginBatchEdits(batches, _BatchEditKind.remove);
    try {
      if (_tasks.values.any(
        (t) =>
            batches.contains(t.record.batchId) &&
            (t.record.cleanupPending == true ||
                _transferCleanups.containsKey(t.record.id)),
      )) {
        throw FileFailure(
          'file_cleanup_unconfirmed',
          l10n.coreTransferRemoveUnreleased,
        );
      }
      if (_tasks.values.any(
        (t) =>
            batches.contains(t.record.batchId) && !_terminal(t.record.status),
      )) {
        throw FileFailure('transfer_active', l10n.coreTransferStopBatchFirst);
      }
      await _writes;
      await _journal.removeMany(ids.toList());
      for (final taskId in ids) {
        _tasks.remove(taskId);
      }
      for (final batchId in batches) {
        if (!_tasks.values.any((t) => t.record.batchId == batchId)) {
          final lease = _batchStates[batchId]?.lease;
          if (lease != null) {
            final edit = edits[batchId]!;
            edit.lease = lease;
            await _releaseEditLease(batchId, edit);
          }
        }
      }
      return List.unmodifiable(ids);
    } finally {
      Object? failure;
      StackTrace? failureStack;
      for (final entry in edits.entries) {
        try {
          await _endBatchEdit(entry.key, entry.value);
        } catch (error, stack) {
          failure ??= error;
          failureStack ??= stack;
        }
      }
      if (failure != null) Error.throwWithStackTrace(failure, failureStack!);
    }
  }

  @override
  Future<void> clearTransferHistory(List<FileTransferTarget> targets) async {
    _check();
    final ids = <String>{};
    final batches = <String>{};
    for (final target in targets) {
      switch (target) {
        case FileTransferBatchTarget(:final id):
          batches.add(id);
        case FileTransferTaskTarget(:final id):
          ids.add(id);
      }
    }
    final candidates = _tasks.values.where(
      (task) =>
          batches.contains(task.record.batchId) || ids.contains(task.record.id),
    );
    final unsettled = {
      for (final task in _tasks.values)
        if (!_terminal(task.record.status) ||
            task.record.errorCode == 'result_unknown' ||
            task.record.cleanupPending ||
            _transferCleanups.containsKey(task.record.id))
          task.record.batchId,
    };
    final settled = candidates
        .where(
          (task) =>
              !task.record.historyHidden &&
              !unsettled.contains(task.record.batchId),
        )
        .toList();
    if (settled.isEmpty) return;
    final edits = _beginBatchEdits(
      settled.map((task) => task.record.batchId).toSet(),
      _BatchEditKind.hideHistory,
    );
    try {
      final committed = _writes.then(
        (_) => _journal.hideHistory(
          settled.map((task) => task.record.id).toList(),
        ),
      );
      _writes = committed;
      await committed;
      for (final task in settled) {
        task.record = task.record.copyWith(historyHidden: true);
        if (!_events.isClosed) _events.add(FileTransferChanged(task.record.id));
      }
    } finally {
      for (final entry in edits.entries) {
        await _endBatchEdit(entry.key, entry.value);
      }
    }
  }

  /// 保护受管取回内容及未发布片段；租约由实际消费者显式释放。
  Future<String> acquireCacheLease(String transferId) async {
    _check();
    final task = _tasks[transferId];
    if (task == null ||
        task.record.direction != FileTransferDirection.pull ||
        task.record.destinationScope != FileTransferDestination.privateCache ||
        cache == null) {
      throw FileFailure(
        'invalid_argument',
        l10n.coreTransferHoldPrivateCacheOnly,
      );
    }
    if (_projection(task).cacheEvicted) {
      throw FileFailure('cache_evicted', l10n.coreTransferCacheCleared);
    }
    return cache!.reserve([
      FileCacheReservation(task.record.destination, 0),
      if (task.record.temporaryPath is String)
        FileCacheReservation(task.record.temporaryPath!, 0),
    ]);
  }

  Future<FilePublicationReconciliation> reconcileShares() =>
      _publications.reconcile();
}

/// 仅当前 isolate 的精确清理权；持久日志只保存未知事实，不序列化资源句柄。
final class _TransferCleanup {
  final resources = Set<FileExecutionResource>.identity();
  String? partPath;
  FileTransferOutcome? outcome;
  Object? executionFailure;
  Future<void>? closing;
}

/// 同一批次的准备、worker、当前执行、缓存租约与变更准入共用唯一登记。
final class _TransferBatch {
  Set<FileDirectoryTarget> directories = {};
  String? device;
  _TransferPreparation? preparation;
  Future<void>? worker;
  ({String taskId, FileCancellation cancellation})? activeTask;
  String? lease;
  _BatchEdit? edit;
  Future<void>? releasing;
  int stopping = 0;

  bool get isIdle =>
      preparation == null &&
      worker == null &&
      activeTask == null &&
      lease == null &&
      edit == null &&
      releasing == null &&
      stopping == 0;
}

enum _BatchEditKind { restart, remove, hideHistory }

/// reserve 的迟到租约在交给批次前由本对象持有，清理失败后不能撤销登记。
final class _BatchEdit {
  _BatchEdit(this.kind);
  final _BatchEditKind kind;
  final cancellation = FileCancellation();
  final finished = Completer<void>();
  String? lease;
  Future<void>? releasing;
}

/// 首次批次规划在日志接管前持有迟到预算，失败时保留同一精确租约。
final class _TransferPreparation {
  _TransferPreparation(this.batch, this.device, this.cancellation);
  final String batch;
  final String device;
  final FileCancellation cancellation;
  final finished = Completer<void>();
  String? lease;
  Future<void>? releasing;
}

/// worker 和取消持有稳定身份，状态更新替换不可变记录；旧任务不能重新写回任务表。
final class _TransferTask {
  _TransferTask(this.record, {this.persistedStatus});
  FileTransferStatus? persistedStatus;
  FileTransferRecord record;

  /// 谁停下了这个任务：true 是设备连接断开，false 是用户取消，null 是没有人停止。
  /// 断线停下的执行以取消结束时记为「已中断」，不是「已取消」。
  bool? stoppedByDisconnect;
}

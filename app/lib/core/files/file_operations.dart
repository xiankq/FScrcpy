import 'package:adb/adb.dart';
import 'package:scrcpy_connect/core/devices/device_record_storage.dart';
import 'package:scrcpy_connect/core/diagnostics/diagnostic_reporter.dart';
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/files/file_cancellation.dart';
import 'package:scrcpy_connect/core/files/file_directories.dart';
import 'package:scrcpy_connect/core/files/file_failure.dart';
import 'package:scrcpy_connect/core/files/file_mutations.dart';
import 'package:scrcpy_connect/core/files/file_search.dart';
import 'package:scrcpy_connect/core/files/file_transfers.dart';
import 'package:scrcpy_connect/core/files/incoming_shares.dart';
import 'package:scrcpy_connect/core/files/models/file_catalog_entry.dart';
import 'package:scrcpy_connect/core/gallery/gallery_library.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 文件能力入口：核验操作准入并转换执行失败；任务与资源仍由各自所有者管理。
final class FileOperations
    implements
        FileSearch,
        GalleryLibrary,
        FileDirectories,
        FileMutations,
        FileTransfers,
        IncomingShares {
  FileOperations({
    required FileSearch Function() search,
    required GalleryLibrary Function() gallery,
    required FileDirectories Function() directories,
    required FileMutations Function() mutations,
    required this._transfers,
    this._sharing,
    required this.isDisposed,
    required this.isStateUnverified,
    required this._diagnostics,
  }) : _createSearch = search,
       _createGallery = gallery,
       _createDirectories = directories,
       _createMutations = mutations;

  final FileSearch Function() _createSearch;
  FileSearch get _search => _createSearch();
  final GalleryLibrary Function() _createGallery;
  GalleryLibrary get _gallery => _createGallery();
  final FileDirectories Function() _createDirectories;
  FileDirectories get _directories => _createDirectories();
  final FileMutations Function() _createMutations;
  FileMutations get _mutations => _createMutations();
  final FileTransfers _transfers;
  final IncomingShares? _sharing;
  final bool Function() isDisposed;
  final bool Function() isStateUnverified;
  final DiagnosticReporter _diagnostics;

  @override
  Stream<List<FileCatalogEntry>> readMedia(String deviceId) async* {
    final watch = Stopwatch()..start();
    final media = await _fileOperation(
      'media.list',
      deviceId,
      () async => _gallery.readMedia(deviceId),
    );
    try {
      // yield* 会把错误直接转发出去，不经过这里的 catch，所以逐批转发。
      await for (final batch in media) {
        yield batch;
      }
    } catch (error, stack) {
      final failure = _requestFailure(error);
      _diagnostics.fileOperationFailed(
        'media.list',
        deviceId,
        failure,
        watch.elapsedMilliseconds,
      );
      Error.throwWithStackTrace(failure, stack);
    }
  }

  @override
  Future<FileDirectorySnapshot> readDirectory(
    FileDirectoryTarget target, {
    FileCatalogFilter filter = .all,
    FileDirectorySort sort = .name,
    bool descending = false,
    int offset = 0,
    int limit = 10000,
    FileCancellation? cancellation,
  }) => _fileOperation(
    'files.list',
    target.deviceId,
    () => _directories.readDirectory(
      target,
      filter: filter,
      sort: sort,
      descending: descending,
      offset: offset,
      limit: limit,
      cancellation: cancellation,
    ),
  );

  @override
  Future<FileTransferCollection> readTransfers() =>
      _fileOperation('transfers.list', null, _transfers.readTransfers);

  @override
  Future<FileTransferSnapshot> readTransfer(String id) => _fileOperation(
    'transfers.get',
    null,
    () => _transfers.readTransfer(id),
    transferId: id,
  );

  @override
  Future<FileTransferSubmission> startTransfer(
    FileTransferPlan plan, {
    String? shareId,
  }) => _fileOperation(
    'files.${plan.direction.name}',
    plan.deviceId,
    () => _transfers.startTransfer(plan, shareId: shareId),
    requiresVerifiedState: true,
  );

  @override
  Future<void> cancelTransfer(FileTransferTarget target) => _fileOperation(
    'transfers.cancel',
    null,
    () => _transfers.cancelTransfer(target),
    transferId: target.id,
  );

  @override
  Future<FileTransferSnapshot> resolveConflict(
    String id,
    FileTransferConflict policy, {
    bool applyToAll = false,
  }) => _fileOperation(
    'transfers.resolve',
    null,
    () => _transfers.resolveConflict(id, policy, applyToAll: applyToAll),
    transferId: id,
    requiresVerifiedState: true,
  );

  @override
  Future<FileTransferSnapshot> restartTransfer(
    String id, {
    FileTransferConflict? policy,
    bool applyToAll = false,
  }) => _fileOperation(
    'transfers.resume',
    null,
    () =>
        _transfers.restartTransfer(id, policy: policy, applyToAll: applyToAll),
    transferId: id,
    requiresVerifiedState: true,
  );

  @override
  Future<List<String>> removeTransfer(FileTransferTarget target) =>
      _fileOperation(
        'transfers.remove',
        null,
        () => _transfers.removeTransfer(target),
        transferId: target.id,
      );

  @override
  Future<void> clearTransferHistory(List<FileTransferTarget> targets) =>
      _fileOperation(
        'files.transfer.history.clear',
        null,
        () => _transfers.clearTransferHistory(targets),
      );

  @override
  Future<List<IncomingShare>> readIncomingShares() => _fileOperation(
    'sharing.pending',
    null,
    () async => await _sharing?.readIncomingShares() ?? [],
  );

  @override
  Future<void> consumeShare(String id) =>
      _fileOperation('sharing.consume', null, () async {
        final sharing = _sharing;
        if (sharing == null) {
          throw RequestFailure(
            'platform_unavailable',
            l10n.coreShareHostUnsupported,
          );
        }
        await sharing.consumeShare(id);
      });

  @override
  Future<void> createDirectory(String deviceId, String path) => _fileOperation(
    'files.mkdir',
    deviceId,
    () => _mutations.createDirectory(deviceId, path),
    requiresVerifiedState: true,
  );

  @override
  Future<void> rename(
    String deviceId,
    FileMutationSelection source, {
    required String destination,
  }) => _fileOperation(
    'files.rename',
    deviceId,
    () => _mutations.rename(deviceId, source, destination: destination),
    requiresVerifiedState: true,
  );

  @override
  Future<void> delete(String deviceId, List<FileMutationSelection> sources) =>
      _fileOperation(
        'files.delete',
        deviceId,
        () => _mutations.delete(deviceId, sources),
        requiresVerifiedState: true,
      );

  @override
  Future<FileSearchSnapshot> startSearch(
    String deviceId, {
    required String path,
    required String query,
    FileCatalogFilter filter = .all,
  }) => _fileOperation(
    'files.search.start',
    deviceId,
    () =>
        _search.startSearch(deviceId, path: path, query: query, filter: filter),
  );

  @override
  Future<FileSearchSnapshot> readSearch(
    FileSearchTarget target, {
    int offset = 0,
    int limit = 500,
  }) => _fileOperation(
    'files.search.get',
    target.deviceId,
    () => _search.readSearch(target, offset: offset, limit: limit),
  );

  @override
  Future<void> cancelSearch(FileSearchTarget target) => _fileOperation(
    'files.search.cancel',
    target.deviceId,
    () => _search.cancelSearch(target),
  );

  static Object _requestFailure(Object error) => switch (error) {
    FileFailure(:final code, :final message) ||
    AdbException(:final code, :final message) => RequestFailure(code, message),
    DeviceRecordsFailure(:final code, :final message, :final details) =>
      RequestFailure(code, message, details),
    _ => error,
  };

  Future<T> _fileOperation<T>(
    String label,
    String? deviceId,
    Future<T> Function() action, {
    bool requiresVerifiedState = false,
    String? transferId,
  }) async {
    if (isDisposed()) {
      throw RequestFailure('disposed', l10n.coreFileOpsConnectionClosed);
    }
    if (deviceId != null && (deviceId.isEmpty || deviceId.contains('\u0000'))) {
      throw RequestFailure('invalid_argument', l10n.coreFileOpsDeviceRequired);
    }
    if (transferId != null &&
        (transferId.isEmpty || transferId.contains('\u0000'))) {
      throw RequestFailure('invalid_argument', l10n.coreTransferRequired);
    }
    if (requiresVerifiedState && isStateUnverified()) {
      throw RequestFailure('state_unverified', l10n.coreFileOpsStateVerifying);
    }
    final watch = Stopwatch()..start();
    try {
      return await action();
    } catch (error, stack) {
      final failure = _requestFailure(error);
      _diagnostics.fileOperationFailed(
        label,
        deviceId,
        failure,
        watch.elapsedMilliseconds,
      );
      Error.throwWithStackTrace(failure, stack);
    }
  }
}

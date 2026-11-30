import 'dart:async';
import 'dart:io';

import 'package:adb/adb.dart' show NativeAdbLocalFileApi;
import 'package:scrcpy/scrcpy.dart'
    show createNativeScrcpyLocalFiles, readNativeScrcpyLocalStorageFreeBytes;
import 'package:fscrcpy/core/files/models/platform_share_notice.dart';
import 'package:fscrcpy/core/content/content_cache.dart';
import 'package:fscrcpy/core/content/content_cache_gate.dart';
import 'package:fscrcpy/core/content/content_preview.dart';
import 'package:fscrcpy/core/content/thumbnail_job_service.dart';
import 'package:fscrcpy/core/content/models/content_cache_changed.dart';
import 'package:fscrcpy/core/devices/device_connection.dart';
import 'package:fscrcpy/core/devices/device_record_storage.dart';
import 'package:fscrcpy/core/devices/models/device_list_changed.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/diagnostics/diagnostic_reporter.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/events/models/app_event.dart';
import 'package:fscrcpy/core/files/adb_file_executor.dart';
import 'package:fscrcpy/core/files/file_catalog.dart';
import 'package:fscrcpy/core/files/file_delivery_journal.dart';
import 'package:fscrcpy/core/files/file_document_cache.dart';
import 'package:fscrcpy/core/files/file_document_scope.dart';
import 'package:fscrcpy/core/files/file_document_platform.dart';
import 'package:fscrcpy/core/files/file_mutation_service.dart';
import 'package:fscrcpy/core/files/file_operations.dart';
import 'package:fscrcpy/core/files/file_publication_lease_pool.dart';
import 'package:fscrcpy/core/files/file_share_service.dart';
import 'package:fscrcpy/core/files/file_transfer_service.dart';
import 'package:fscrcpy/core/files/system_document_service.dart';
import 'package:fscrcpy/core/files/models/share_failed.dart';
import 'package:fscrcpy/core/gallery/media_store_gallery.dart';
import 'package:fscrcpy/utils/ordered_disposal.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

/// 文件、缓存、分享和远端缩略图任务的资源所有者。
/// 恢复持久任务是启动工作；目录、搜索、预览在第一次使用时创建。
final class FileResources {
  FileResources._({
    required this.transfers,
    required this.cache,
    required this.deliveries,
    required this.sharing,
    required this.documentSources,
    required this.documents,
    required this._documentPlatform,
    required this._executor,
    required this.isDisposed,
    required this.isStateUnverified,
    required this.diagnostics,
    required this.requireConnection,
    required this.request,
    required this.onChanged,
    required this.attachCatalogEvents,
  });

  final FileTransferService transfers;
  final ContentCache cache;
  final FileDeliveryJournal deliveries;
  final FileShareService? sharing;
  final FileDocumentCache? documentSources;
  final SystemDocumentService documents;
  final FileDocumentPlatform _documentPlatform;
  final AdbFileExecutor _executor;
  final bool Function() isDisposed;
  final bool Function() isStateUnverified;
  final DiagnosticReporter diagnostics;
  final DeviceConnection Function(String) requireConnection;
  final ThumbnailJobRequest Function() request;
  final void Function(AppEvent) onChanged;
  final void Function(Stream<AppEvent>) attachCatalogEvents;
  bool _closed = false;
  FileCatalog? _catalog;
  FileMutationService? _mutations;
  ContentPreview? _content;
  ThumbnailJobService? _jobs;
  FileOperations? _operations;
  MediaStoreGallery? _gallery;

  void _checkOpen() {
    if (_closed || isDisposed()) {
      throw RequestFailure('disposed', l10n.coreFileOpsClosed);
    }
  }

  FileCatalog get _fileCatalog {
    _checkOpen();
    if (_catalog case final existing?) return existing;
    final catalog = FileCatalog(_executor);
    _catalog = catalog;
    attachCatalogEvents(catalog.events);
    return catalog;
  }

  ThumbnailJobService get jobs {
    _checkOpen();
    return _jobs ??= ThumbnailJobService(
      requireConnection: requireConnection,
      request: request(),
    );
  }

  ContentPreview get content {
    _checkOpen();
    return _content ??= ContentPreview(
      cache: cache,
      executor: _executor,
      jobs: jobs,
      isDisposed: () => _closed || isDisposed(),
    );
  }

  FileOperations get operations {
    _checkOpen();
    return _operations ??= FileOperations(
      search: () => _fileCatalog,
      gallery: () => _gallery ??= MediaStoreGallery(requireConnection),
      directories: () => _fileCatalog,
      mutations: () => _mutations ??= FileMutationService(_executor),
      transfers: transfers,
      sharing: sharing,
      isDisposed: () => _closed || isDisposed(),
      isStateUnverified: isStateUnverified,
      diagnostics: diagnostics,
    );
  }

  static Future<FileResources> open({
    required String fileScopeId,
    required String fileScopeKey,
    required FileDocumentPlatform documentPlatform,
    required NativeAdbLocalFileApi localFiles,
    required String dataDirectory,
    required DeviceRecordStorage records,
    required DeviceConnection Function(String) requireConnection,
    required ThumbnailJobRequest Function() request,
    required bool Function() isDisposed,
    required bool Function() isStateUnverified,
    required DiagnosticReporter diagnostics,
    required void Function(AppEvent) onChanged,
    required void Function(Stream<AppEvent>) attachCatalogEvents,
    required void Function(FileShareService?) onSharingOpened,
  }) async {
    // 读取或清理缓存前先排空旧 isolate 的文档复制，避免与恢复产生并发写入。
    await documentPlatform.recover();
    final documentSources = Platform.isAndroid
        ? await FileDocumentCache.open(
            cacheDirectory: Directory(
              (await FileDocumentScope.fromEnvironment(
                await documentPlatform.request(
                  'documents.platform.environment',
                  const {},
                ),
              )).cacheDirectory,
            ),
          )
        : null;
    final sharing = Platform.isAndroid
        ? await FileShareService.open(
            files: createNativeScrcpyLocalFiles,
            platform: documentPlatform.request,
          )
        : null;
    onSharingOpened(sharing);
    final gate = ContentCacheGate();
    late final ContentCache cache;
    FileTransferService? cacheTransfers;
    FileResources? owner;
    final deliveries = await FileDeliveryJournal.open(
      Directory(dataDirectory),
      cacheGate: gate,
      validateSource: (path) => cache.validateDeliveryLocked(path),
    );
    cache = await ContentCache.open(
      root: Directory(dataDirectory),
      gate: gate,
      protectedPaths: () => deliveries.protectedPaths,
      freeBytes: _cacheStorageFreeBytes,
      isDisposed: () => owner?.isDisposed() ?? false,
      onChanged: () {
        final current = owner;
        if (current != null && !current._closed && !current.isDisposed()) {
          onChanged(const ContentCacheChanged());
        }
      },
      // 来源设备的名称由界面按设备列表显示，改名后跟着换。
      protectionDetails: () async => [
        ...?cacheTransfers?.cacheSources,
        ...await deliveries.protectedSources,
      ],
    );
    final fileExecutor = AdbFileExecutor(
      localFiles: localFiles,
      resolveConnection: (id) async => requireConnection(id),
      fileScopeId: fileScopeId,
      fileScopeKey: fileScopeKey,
    );
    final transfers = await FileTransferService.open(
      executor: fileExecutor,
      cache: cache,
      publication: documentSources == null
          ? sharing
          : FilePublicationLeasePool(
              sharing: sharing,
              documents: documentSources,
            ),
      dataDirectory: Directory(dataDirectory),
      diagnostics: diagnostics,
    );

    cacheTransfers = transfers;
    return owner = FileResources._(
      transfers: transfers,
      cache: cache,
      deliveries: deliveries,
      sharing: sharing,
      documentSources: documentSources,
      documents: SystemDocumentService(
        deliveries: deliveries,
        createBackend: documentPlatform.available
            ? (selections) => documentPlatform.createBackend(
                selections: selections,
                sources: documentSources,
                conflictChanged: (data) {
                  if (owner?._closed != true && !isDisposed()) {
                    onChanged(data);
                  }
                },
              )
            : null,
        allowImport: documentPlatform.allowImport,
        isDisposed: () => owner?._closed == true || isDisposed(),
        onChanged: onChanged,
      ),
      documentPlatform: documentPlatform,
      executor: fileExecutor,
      isDisposed: isDisposed,
      isStateUnverified: isStateUnverified,
      diagnostics: diagnostics,
      requireConnection: requireConnection,
      request: request,
      onChanged: onChanged,
      attachCatalogEvents: attachCatalogEvents,
    );
  }

  Future<void> cancelFiles(String deviceId) async {
    await Future.wait([
      if (_catalog case final catalog?) catalog.cancelDevice(deviceId),
      if (_mutations case final mutations?) mutations.cancelDevice(deviceId),
      transfers.cancelDevice(deviceId),
    ]);
  }

  Future<void> cancelContent(String deviceId) async =>
      await _content?.cancelDevice(deviceId);

  Future<void> stopForConnection(
    String deviceId,
    DeviceConnection connection, {
    required bool accepted,
  }) async {
    await Future.wait([
      if (accepted) cancelFiles(deviceId),
      if (accepted) cancelContent(deviceId),
      if (_jobs case final jobs?) jobs.stopForConnection(deviceId, connection),
      _executor.stopForConnection(connection),
    ], eagerError: true);
  }

  /// 设备重新连上（设备列表显示已连接且当前连接可用）时，继续因断开而中断的传输。
  void handleApplicationEvent(RuntimeEvent event) {
    if (_closed || isDisposed()) return;
    if (event.data case DeviceListChanged(:final devices)) {
      for (final device in devices) {
        if (device.status != DeviceConnectionStatus.connected) continue;
        try {
          requireConnection(device.id);
        } catch (_) {
          continue; // 列表先于连接登记更新；连接就绪后的下一次变更再继续。
        }
        final watch = Stopwatch()..start();
        unawaited(
          transfers.resumeDevice(device.id).catchError((Object error) {
            diagnostics.fileOperationFailed(
              'transfers.resume',
              device.id,
              error,
              watch.elapsedMilliseconds,
            );
          }),
        );
      }
    }
  }

  Future<String> acquireTransferCacheLease(String transferId) {
    _checkOpen();
    return transfers.acquireCacheLease(transferId);
  }

  void stopAdmission() {
    _closed = true;
    documents.stopAdmission();
    sharing?.stopIntake();
  }

  Future<void> attachSharing() async {
    _checkOpen();
    await sharing?.configure();
    _checkOpen();
    unawaited(
      (sharing?.attach() ?? Future<void>.value()).catchError(_sharingFailed),
    );
  }

  /// 平台分享仍由原文件所有者接收；失败不改变其资源回收与重试责任。
  Future<void> receiveShare(PlatformShareNotice data) async {
    if (_closed || isDisposed()) return;
    try {
      await sharing?.receive(data);
    } catch (error) {
      _sharingFailed(error);
    }
  }

  void _sharingFailed(Object error) {
    if (!_closed && !isDisposed()) {
      onChanged(ShareFailed('$error'));
    }
  }

  OrderedDisposal? _disposal;
  Future<void> close() {
    stopAdmission();
    _disposal ??= OrderedDisposal([
      documents.close,
      _documentPlatform.close,
      () async => await _content?.close(),
      () async => await Future.wait([
        transfers.close(),
        if (_catalog case final catalog?) catalog.close(),
        if (_mutations case final mutations?) mutations.close(),
        _executor.close(),
      ], eagerError: true),
      () async => await sharing?.close(),
      () async => await _jobs?.close(),
    ]);
    return _disposal!.run();
  }
}

/// 只读查询暂存所在存储的实际可用量，不申请文件复制作用域。
Future<int?> _cacheStorageFreeBytes(String root) async {
  final value = await readNativeScrcpyLocalStorageFreeBytes(root);
  if (value < BigInt.zero || value > BigInt.from(0x7fffffffffffffff)) {
    return null;
  }
  return value.toInt();
}

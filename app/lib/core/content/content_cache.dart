import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:adb/adb.dart' show LocalFileException;
import 'package:path/path.dart' as p;
import 'package:fscrcpy/core/content/content_cache_failure.dart';
import 'package:fscrcpy/core/content/content_cache_gate.dart';
import 'package:fscrcpy/core/content/models/cache_configuration.dart';
import 'package:fscrcpy/core/content/models/cache_inventory.dart';
import 'package:fscrcpy/core/content/models/cache_status.dart';
import 'package:fscrcpy/core/files/file_cache_leases.dart';
import 'package:fscrcpy/core/files/models/file_cache_reservation.dart';
import 'package:uuid/uuid.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:fscrcpy/utils/stored_json.dart';
import 'package:fscrcpy/core/settings/app_text.dart';

export 'package:fscrcpy/core/content/models/cache_configuration.dart'
    show defaultMediaCacheBudget;
export 'package:fscrcpy/core/content/models/cache_status.dart';

const _maximumConfigurationBytes = 1024 * 1024;
final _random = Random.secure();

typedef CacheProtectedPaths = FutureOr<Iterable<String>> Function();
typedef CacheProtectionDetails = FutureOr<List<CacheProtection>> Function();
typedef CacheFreeBytes = Future<int?> Function(String root);
typedef CacheConfigurationCommit = Future<void> Function(
  File temporary,
  File destination,
);

/// 页面只能管理已登记的缓存，不取得底层写入预算和所有者关闭权。
abstract interface class ContentCacheControl {
  Future<CacheStatus> status();
  Future<void> configure({int? budgetBytes, String? outgoingDirectory});
  Future<int> clear();
  Future<bool> retain(String path, {bool ifManaged = false});
  Future<void> release(String leaseId);
}

/// 明确持有写入路径及剩余字节预算；本机任务的 finally 中关闭，不用 GC 决定租约寿命。
final class _CacheWriter implements CacheWriter {
  _CacheWriter._(this._owner, this.leaseId);
  final ContentCache _owner;
  @override
  final String leaseId;
  bool _closed = false;
  @override
  Future<void> close() async {
    if (_closed) return;
    await _owner.release(leaseId);
    _closed = true;
  }
}

/// 受管缓存的应用所有者；配置提交结果未知时只允许释放已有租约。
/// 恢复存储后应结束旧任务、释放租约，再重新打开；旧实例不会自行解除封锁。
final class ContentCache implements FileCacheLeases, ContentCacheControl {
  ContentCache._(
    this.root,
    this.gate,
    this._protectedPaths,
    this._commitConfiguration,
    this._freeBytes,
    this._protectionDetails,
    this._onChanged,
    this._isDisposed,
  );
  final Directory root;
  final ContentCacheGate gate;
  final CacheProtectedPaths _protectedPaths;
  final CacheConfigurationCommit _commitConfiguration;
  final CacheFreeBytes? _freeBytes;
  final CacheProtectionDetails? _protectionDetails;
  final void Function()? _onChanged;
  final bool Function()? _isDisposed;
  late CacheConfiguration _configuration;
  List<int>? _storedConfigurationBytes;
  bool _storageUnknown = false;
  static final _unknownStorage = ContentCacheFailure(
    'cache_storage_unknown',
    l10n.coreCacheConfigUnconfirmed,
  );
  final _leases = <String, List<_Reservation>>{};
  File get _configurationFile => File(p.join(root.path, 'media-cache.json'));

  static Future<ContentCache> open({
    required Directory root,
    ContentCacheGate? gate,
    CacheProtectedPaths? protectedPaths,
    CacheConfigurationCommit? commitConfiguration,
    CacheFreeBytes? freeBytes,
    CacheProtectionDetails? protectionDetails,
    void Function()? onChanged,
    bool Function()? isDisposed,
  }) async {
    await _plainPath(root.path);
    await root.create(recursive: true);
    final owner = ContentCache._(
      Directory(p.normalize(root.path)),
      gate ?? ContentCacheGate(),
      protectedPaths ?? () => const <String>[],
      commitConfiguration ??
          (temporary, destination) async {
            await temporary.rename(destination.path);
          },
      freeBytes,
      protectionDetails,
      onChanged,
      isDisposed,
    );
    await owner.gate.runExclusive(() async {
      final file = owner._configurationFile;
      await _plainPath(file.path);
      if (await file.exists()) {
        try {
          final bytes = await _boundedRead(file);
          final document = await decodeStoredJson(bytes);
          owner._configuration = CacheConfiguration.fromJson(document);
          owner._storedConfigurationBytes = bytes;
        } on FormatException {
          throw ContentCacheFailure(
            'cache_storage_invalid',
            l10n.coreCacheOwnershipCorrupt,
          );
        }
      } else {
        // 失效链接不应被当成缺少配置并在之后覆盖。
        if (await FileSystemEntity.type(file.path, followLinks: false) !=
            FileSystemEntityType.notFound) {
          throw ContentCacheFailure(
            'cache_storage_invalid',
            l10n.coreCacheConfigNotFile,
          );
        }
        owner._configuration = CacheConfiguration();
      }
      await _plainPath(file.path);
      await owner._validateConfiguration(owner._configuration);
    });
    return owner;
  }

  @override
  Future<CacheStatus> status() => gate.runExclusive(() {
    _requireActive();
    return _statusLocked();
  });

  void _requireActive() {
    if (_isDisposed?.call() == true) {
      throw ContentCacheFailure('disposed', l10n.coreCacheOwnerClosed);
    }
  }

  @override
  Future<void> configure({int? budgetBytes, String? outgoingDirectory}) async {
    await gate.runExclusive(() async {
      _requireActive();
      _requireConfirmedStorage();
      final next = CacheConfiguration(
        budgetBytes: budgetBytes ?? _configuration.budgetBytes,
        outgoingDirectory:
            outgoingDirectory ?? _configuration.outgoingDirectory,
        retainedShares: _configuration.retainedShares,
      );
      await _validateConfiguration(next);
      if (_configuration.outgoingDirectory != null &&
          next.outgoingDirectory != _configuration.outgoingDirectory &&
          !await _canReplaceMissingOutgoingDirectory(
            _configuration.outgoingDirectory!,
          )) {
        throw ContentCacheFailure(
          'cache_configuration_conflict',
          l10n.coreCacheDirectoryLocked,
        );
      }
      if (next.outgoingDirectory != null) {
        await Directory(next.outgoingDirectory!).create(recursive: true);
      }
      await _writeConfiguration(next);
      _configuration = next;
    });
    _onChanged?.call();
  }

  @override
  Future<int> clear() async {
    final deleted = await gate.runExclusive(() async {
      _requireActive();
      final snapshot = await _snapshot();
      return _delete(snapshot, maximumCacheBytes);
    });
    _onChanged?.call();
    return deleted;
  }

  @override
  Future<bool> retain(String path, {bool ifManaged = false}) async {
    final retained = await gate.runExclusive(() async {
      _requireActive();
      _requireConfirmedStorage();
      await _plainPath(path);
      if (!_managed(path)) {
        if (ifManaged) return false;
        throw ContentCacheFailure(
          'invalid_argument',
          l10n.coreCacheKeepRegisteredOnly,
        );
      }
      final type = await FileSystemEntity.type(path, followLinks: false);
      if (type == FileSystemEntityType.notFound) {
        throw ContentCacheFailure('cache_evicted', l10n.coreCacheEvicted);
      }
      if (type != FileSystemEntityType.file &&
          type != FileSystemEntityType.directory) {
        throw ContentCacheFailure(
          'invalid_argument',
          l10n.coreCacheKeepFileOrFolderOnly,
        );
      }
      final next = CacheConfiguration(
        budgetBytes: _configuration.budgetBytes,
        outgoingDirectory: _configuration.outgoingDirectory,
        retainedShares: {..._configuration.retainedShares, p.normalize(path)},
      );
      await _writeConfiguration(next);
      _configuration = next;
      return true;
    });
    if (retained) _onChanged?.call();
    return retained;
  }

  @override
  Future<String> reserve(List<FileCacheReservation> reservations) {
    // 调用方仍拥有原列表；入队前固定本次请求，不能在异步核验途中改变其身份或预算。
    final captured = List<FileCacheReservation>.unmodifiable(reservations);
    return gate.runExclusive(() async {
      _requireConfirmedStorage();
      if (captured.isEmpty || captured.length > 2000) {
        throw ContentCacheFailure(
          'invalid_argument',
          l10n.coreCacheKeepPathCount,
        );
      }
      if (_leases.length >= 1024) {
        throw ContentCacheFailure('busy', l10n.coreCacheLeaseLimit);
      }
      final records = <_Reservation>[];
      var requested = 0;
      final protected = await _protections();
      final fresh = captured.any((reservation) => reservation.bytes > 0);
      for (final reservation in captured) {
        _size(reservation.bytes);
        await _plainPath(reservation.path);
        final path = p.normalize(reservation.path);
        if (!_managed(path)) {
          throw ContentCacheFailure(
            'invalid_argument',
            l10n.coreCacheTargetOutside,
          );
        }
        if (fresh && protected.any((other) => _overlaps(path, other))) {
          throw ContentCacheFailure('cache_in_use', l10n.coreCacheTargetBusy);
        }
        if (reservation.bytes > 0 &&
            records.any(
              (record) => record.bytes > 0 && _overlaps(path, record.path),
            )) {
          throw ContentCacheFailure(
            'invalid_argument',
            l10n.coreCacheBudgetOverlap,
          );
        }
        requested = addCacheBytes(requested, reservation.bytes);
        records.add(
          _Reservation(
            path,
            reservation.bytes,
            reservation.name,
            reservation.sourceLabel,
            reservation.sourcePath,
          ),
        );
      }
      final snapshot = requested > 0 ? await _snapshot() : null;
      // 读取已有内容只检查选中子树，不为了建立只读租约遍历和驱逐全部缓存。
      final selectedFiles =
          snapshot?.files ??
          await _scanSelected(records.map((record) => record.path).toList());
      final baselines = _bytesUnderPaths(
        selectedFiles,
        records.map((record) => record.path),
      );
      for (final record in records) {
        record.baseline = baselines[record.path]!;
      }
      // 选中的现存原件在准入驱逐前就受到保护，不能为新字节腾挪而删除本次目标。
      if (snapshot != null) {
        final admission = CacheInventory(snapshot.files, {
          ...snapshot.protectedPaths,
          for (final record in records) record.path,
        }, snapshot.reservedBytes);
        await _admit(admission, requested);
      }
      final id = const Uuid().v4();
      _leases[id] = records;
      return id;
    });
  }

  @override
  Future<void> release(String lease) => gate.runExclusive(() {
    _releaseLocked(lease);
  });
  void _releaseLocked(String lease) {
    if (!RegExp(
      r'^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$',
    ).hasMatch(lease)) {
      throw ContentCacheFailure(
        'invalid_argument',
        l10n.coreCacheLeaseIdInvalid,
      );
    }
    _leases.remove(lease);
  }

  Future<CacheWriter> writer(
    String path,
    int bytes, {
    String? name,
    String? sourceLabel,
    String? sourcePath,
  }) async => _CacheWriter._(
    this,
    await reserve([
      FileCacheReservation(
        path,
        bytes,
        name: name,
        sourceLabel: sourceLabel,
        sourcePath: sourcePath,
      ),
    ]),
  );

  /// FileDeliveryJournal 持有同一个 gate 后调用，再在 gate 内提交 pending 记录。
  /// 此方法不排队；protectedPaths 回调也必须遵循 gate → journal 的锁顺序。
  Future<void> validateDeliveryLocked(String path) async {
    _requireConfirmedStorage();
    if (!_managed(path)) return;
    await _plainPath(path);
    final type = await FileSystemEntity.type(path, followLinks: false);
    if (type != FileSystemEntityType.file &&
        type != FileSystemEntityType.directory) {
      throw ContentCacheFailure('cache_evicted', l10n.coreCacheEvicted);
    }
  }

  List<String> get _roots => [
    p.join(root.path, 'media'),
    ?_configuration.outgoingDirectory,
  ];
  bool _managed(String path) =>
      _roots.any((root) => cacheContainsPath(root, path));
  Future<void> _validateConfiguration(CacheConfiguration configuration) async {
    _size(configuration.budgetBytes);
    if (configuration.budgetBytes == 0) {
      throw ContentCacheFailure(
        'invalid_argument',
        l10n.coreCacheBudgetPositive,
      );
    }
    final outgoing = configuration.outgoingDirectory;
    if (outgoing != null) {
      await _plainPath(outgoing);
      if (p.basename(outgoing) != 'outgoing' ||
          cacheContainsPath(outgoing, root.path) ||
          cacheContainsPath(p.join(root.path, 'media'), outgoing)) {
        throw ContentCacheFailure(
          'invalid_argument',
          l10n.coreCacheOutgoingOnly,
        );
      }
    }
    for (final retained in configuration.retainedShares) {
      await _plainPath(retained);
      if (![
        p.join(root.path, 'media'),
        ?outgoing,
      ].any((root) => cacheContainsPath(root, retained))) {
        throw ContentCacheFailure(
          'cache_storage_invalid',
          l10n.coreCacheKeepPathOutside,
        );
      }
    }
    await _plainPath(p.join(root.path, 'media'));
  }

  Future<bool> _canReplaceMissingOutgoingDirectory(String previous) async {
    if (_configuration.retainedShares.isNotEmpty || _leases.isNotEmpty) {
      return false;
    }
    final protected = await _protectedPaths();
    if (protected.any((path) => _overlaps(previous, path))) {
      return false;
    }
    final missing =
        await FileSystemEntity.type(previous, followLinks: false) ==
        FileSystemEntityType.notFound;
    return missing;
  }

  Future<Set<String>> _protections() async => {
    ..._configuration.retainedShares,
    ..._leases.values.expand((records) => records.map((record) => record.path)),
    for (final path in await _protectedPaths()) p.normalize(path),
  };
  Future<CacheInventory> _snapshot() async {
    _requireConfirmedStorage();
    for (final root in _roots) {
      await _plainPath(root);
    }
    final files = await _scanSelected(_roots);
    final protected = await _protections();
    final records = _leases.values.expand((records) => records).toList();
    final totals = _bytesUnderPaths(
      files,
      records.map((record) => record.path),
    );
    var reserved = 0;
    for (final record in records) {
      final growth = max(0, totals[record.path]! - record.baseline);
      reserved = addCacheBytes(reserved, max(0, record.bytes - growth));
    }
    return CacheInventory(files, protected, reserved);
  }

  Future<int?> _readFreeBytes() async {
    if (_freeBytes == null) return null;
    try {
      final free = await _freeBytes(root.path);
      return free != null && free >= 0 ? free : null;
    } on LocalFileException {
      return null;
    }
  }

  Future<CacheStatus> _statusLocked() async {
    final snapshot = await _snapshot();
    final details = [
      ...?await _protectionDetails?.call(),
      for (final record in _leases.values.expand((records) => records))
        if (record.name != null)
          CacheProtection(
            path: record.path,
            name: record.name,
            sourceDeviceId: record.sourceLabel,
            sourcePath: record.sourcePath,
          ),
    ];
    final free = await _readFreeBytes();
    final budgetAvailable = max(
      0,
      _configuration.budgetBytes -
          snapshot.protectedBytes -
          snapshot.reservedBytes,
    );
    final roots = snapshot.protectedPaths.toList()
      ..sort((a, b) => a.length.compareTo(b.length));
    final groups = <String>[];
    for (final path in roots) {
      if (!groups.any((parent) => cacheContainsPath(parent, path))) {
        groups.add(path);
      }
    }
    final items = <ProtectedCacheItem>[];
    for (final path in groups) {
      final files = snapshot.files
          .where((file) => cacheContainsPath(path, file.path))
          .toList();
      if (files.isEmpty) continue;
      final matching = details
          .where(
            (detail) =>
                cacheContainsPath(path, detail.path) ||
                cacheContainsPath(detail.path, path),
          )
          .toList();
      final source = matching.firstOrNull;
      final external = _configuration.retainedShares.any(
        (retained) => _overlaps(retained, path),
      );
      final reasons = matching
          .map((item) => item.reason)
          .whereType<AppText>()
          .toSet()
          .toList();
      items.add(
        ProtectedCacheItem(
          localPath: path,
          name: source?.name ?? p.basename(path),
          sourceDeviceId: source?.sourceDeviceId,
          sourceLabel:
              source?.sourceLabel ??
              AppText(
                'coreCacheSourceUnverified',
                (l10n) => l10n.coreCacheSourceUnverified,
              ),
          sourcePath: source?.sourcePath,
          transferId: source?.transferId,
          bytes: files.fold<int>(
            0,
            (total, file) => addCacheBytes(total, file.bytes),
          ),
          reason: external
              ? AppText(
                  'coreCacheSharedInUse',
                  (l10n) => l10n.coreCacheSharedInUse,
                )
              : reasons.length == 1
              ? reasons.single
              : reasons.isNotEmpty
              ? AppText(
                  'coreCacheReasons',
                  (l10n) => reasons.map((reason) => reason.of(l10n)).join('；'),
                  reasons,
                )
              : AppText('coreCacheInUse', (l10n) => l10n.coreCacheInUse),
          canExport: source?.canExport ?? false,
          canShare:
              source?.canExport == true &&
              FileSystemEntity.typeSync(path, followLinks: false) ==
                  FileSystemEntityType.file,
          externalLifetimeUnknown: external,
        ),
      );
    }
    return CacheStatus(
      budgetBytes: _configuration.budgetBytes,
      usedBytes: snapshot.usedBytes,
      protectedBytes: snapshot.protectedBytes,
      reclaimableBytes: snapshot.usedBytes - snapshot.protectedBytes,
      reservedBytes: snapshot.reservedBytes,
      freeBytes: free,
      availableBytes: free == null
          ? budgetAvailable
          : min(
              budgetAvailable,
              max(
                0,
                free +
                    snapshot.usedBytes -
                    snapshot.protectedBytes -
                    snapshot.reservedBytes,
              ),
            ),
      spaceVerified: _freeBytes == null || free != null,
      protectedItems: items,
      retainedShareCount: _configuration.retainedShares.length,
      retentionReason: _configuration.retainedShares.isEmpty
          ? null
          : l10n.coreCacheShareNoReceipt,
    );
  }

  Future<void> _admit(CacheInventory snapshot, int bytes) async {
    final budgetAvailable = max(
      0,
      _configuration.budgetBytes -
          snapshot.protectedBytes -
          snapshot.reservedBytes,
    );
    final free = await _readFreeBytes();
    if (_freeBytes != null && free == null) {
      throw ContentCacheFailure(
        'cache_space_unknown',
        l10n.coreCacheSpaceUnknown(_storageSize(bytes)),
      );
    }
    final reclaimable = snapshot.usedBytes - snapshot.protectedBytes;
    final available = free == null
        ? budgetAvailable
        : min(
            budgetAvailable,
            max(0, free + reclaimable - snapshot.reservedBytes),
          );
    if (bytes > available) {
      throw ContentCacheFailure(
        'cache_budget_exceeded',
        l10n.coreCacheBudgetExceeded(
          _storageSize(bytes),
          _storageSize(available),
          reclaimable > 0
              ? l10n.coreCacheBudgetReclaimable(_storageSize(reclaimable))
              : l10n.coreCacheBudgetNothingReclaimable,
        ),
      );
    }
    final required = addCacheBytes(
      addCacheBytes(snapshot.usedBytes, snapshot.reservedBytes),
      bytes,
    );
    final needed = max(
      0,
      max(
        required - _configuration.budgetBytes,
        free == null ? 0 : bytes + snapshot.reservedBytes - free,
      ),
    );
    // 缓存独占准入期间只有驱逐会改变这次盘点。
    if (needed == 0) return;
    await _delete(snapshot, needed);
    final after = await _snapshot();
    final remainingFree = await _readFreeBytes();
    if (_freeBytes != null && remainingFree == null) {
      throw ContentCacheFailure(
        'cache_space_unknown',
        l10n.coreCacheSpaceUnknown(_storageSize(bytes)),
      );
    }
    if (addCacheBytes(
              addCacheBytes(after.usedBytes, after.reservedBytes),
              bytes,
            ) >
            _configuration.budgetBytes ||
        _freeBytes != null &&
            (remainingFree == null ||
                bytes + after.reservedBytes > remainingFree)) {
      final remaining = min(
        max(
          0,
          _configuration.budgetBytes - after.usedBytes - after.reservedBytes,
        ),
        remainingFree == null ? 0 : max(0, remainingFree - after.reservedBytes),
      );
      throw ContentCacheFailure(
        'cache_budget_exceeded',
        l10n.coreCacheSpaceChanged(
          _storageSize(bytes),
          _storageSize(remaining),
        ),
      );
    }
  }

  Future<int> _delete(CacheInventory snapshot, int wanted) async {
    final files = snapshot.files.toList()
      ..sort((a, b) {
        final byTime = a.modified.compareTo(b.modified);
        return byTime == 0 ? a.path.compareTo(b.path) : byTime;
      });
    var deleted = 0;
    for (final file in files) {
      if (deleted >= wanted) break;
      if (snapshot.protectedPaths.any(
        (path) => cacheContainsPath(path, file.path),
      )) {
        continue;
      }
      await _plainPath(file.path);
      if (await FileSystemEntity.type(file.path, followLinks: false) !=
          FileSystemEntityType.file) {
        continue;
      }
      try {
        final length = await File(file.path).length();
        await File(file.path).delete();
        deleted = addCacheBytes(deleted, length);
      } on PathNotFoundException {
        /* 并发消失不计入本次实际删除量。 */
      }
    }
    return deleted;
  }

  Future<void> _writeConfiguration(CacheConfiguration configuration) async {
    _requireConfirmedStorage();
    final bytes = utf8.encode(jsonEncode(configuration.toJson()));
    if (bytes.length > _maximumConfigurationBytes) {
      throw ContentCacheFailure(
        'cache_capacity',
        l10n.coreCacheShareRecordsFull,
      );
    }
    await _plainPath(_configurationFile.path);
    if (_equalBytes(bytes, _storedConfigurationBytes)) return;
    final temporary = File(
      p.join(root.path, '.media-cache-$pid-${_random.nextInt(0x7fffffff)}.tmp'),
    );
    try {
      final output = await temporary.open(mode: FileMode.writeOnly);
      try {
        await output.writeFrom(bytes);
        await output.flush();
      } finally {
        await output.close();
      }
      try {
        await _commitConfiguration(temporary, _configurationFile);
      } on Object {
        final outcome = await _verifyConfiguration(bytes);
        if (outcome == _CommitOutcome.unchanged) rethrow;
        if (outcome == _CommitOutcome.unknown) {
          _storageUnknown = true;
          throw _unknownStorage;
        }
      }
      _storedConfigurationBytes = bytes;
    } finally {
      try {
        if (await temporary.exists()) await temporary.delete();
      } on FileSystemException {
        /* 清理失败不改写已完成的提交。 */
      }
    }
  }

  void _requireConfirmedStorage() {
    if (_storageUnknown) throw _unknownStorage;
  }

  Future<_CommitOutcome> _verifyConfiguration(List<int> proposed) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      try {
        await _plainPath(_configurationFile.path);
        final actual = await _readConfigurationOrMissing(_configurationFile);
        if (_equalBytes(actual, proposed)) return _CommitOutcome.committed;
        if (_equalBytes(actual, _storedConfigurationBytes)) {
          return _CommitOutcome.unchanged;
        }
        return _CommitOutcome.unknown;
      } on FileSystemException {
        // 回执和一次回读可以同时失败；再核验一次，仍无法读取时不能猜测提交结果。
      } on ContentCacheFailure {
        // 路径变成链接、配置超限等也不能证明旧配置仍在原处。
      }
    }
    return _CommitOutcome.unknown;
  }
}

enum _CommitOutcome { committed, unchanged, unknown }

final class _Reservation {
  _Reservation(
    this.path,
    this.bytes,
    this.name,
    this.sourceLabel,
    this.sourcePath,
  );
  final String path;
  final int bytes;
  final String? name, sourceLabel, sourcePath;
  int baseline = 0;
}

Future<void> _plainPath(String path) async {
  if (!p.isAbsolute(path) ||
      path.contains('\u0000') ||
      path.split(RegExp(r'[/\\]')).any((part) => part == '.' || part == '..')) {
    throw ContentCacheFailure('invalid_argument', l10n.coreCachePathAbsolute);
  }
  var current = '';
  final parts = p.split(path);
  for (var index = 0; index < parts.length; index++) {
    current = p.join(current, parts[index]);
    final type = await FileSystemEntity.type(current, followLinks: false);
    if (type == FileSystemEntityType.link ||
        index < parts.length - 1 && type == FileSystemEntityType.file) {
      throw ContentCacheFailure('invalid_argument', l10n.coreCachePathNoLinks);
    }
  }
}

bool _overlaps(String first, String second) =>
    cacheContainsPath(first, second) || cacheContainsPath(second, first);
// 每个文件只遍历祖先组件一次，避免每条租约重复扫描完整缓存。
Map<String, int> _bytesUnderPaths(
  List<CacheFileUsage> files,
  Iterable<String> paths,
) {
  final totals = {for (final path in paths) path: 0};
  if (totals.isEmpty) return totals;
  for (final file in files) {
    var ancestor = file.path;
    while (true) {
      if (totals.containsKey(ancestor)) {
        totals[ancestor] = addCacheBytes(totals[ancestor]!, file.bytes);
      }
      final parent = p.dirname(ancestor);
      if (parent == ancestor) break;
      ancestor = parent;
    }
  }
  return totals;
}

Future<List<CacheFileUsage>> _scanSelected(List<String> roots) =>
    Isolate.run(() => _scan(roots));

// 盘点使用后台 isolate，避免为每个目录项往返文件系统事件队列。
List<CacheFileUsage> _scan(List<String> roots) {
  final unique = roots.toSet();
  final pending = unique
      .where(
        (path) => !unique.any(
          (other) => other != path && cacheContainsPath(other, path),
        ),
      )
      .toList();
  final files = <CacheFileUsage>[];
  for (final path in pending) {
    final type = FileSystemEntity.typeSync(path, followLinks: false);
    final entries = type == FileSystemEntityType.directory
        ? Directory(path)
              .listSync(recursive: true, followLinks: false)
              .whereType<File>()
        : type == FileSystemEntityType.file
        ? [File(path)]
        : const <File>[];
    for (final file in entries) {
      final stat = file.statSync();
      files.add((path: file.path, bytes: stat.size, modified: stat.modified));
    }
  }
  return files;
}

void _size(int bytes) {
  if (bytes < 0 || bytes > maximumCacheBytes) {
    throw ContentCacheFailure(
      'invalid_argument',
      l10n.coreCacheBytesNonNegative,
    );
  }
}

Future<List<int>> _boundedRead(File file) async {
  if (await file.length() > _maximumConfigurationBytes) {
    throw ContentCacheFailure(
      'cache_storage_invalid',
      l10n.coreCacheOwnershipTooLarge,
    );
  }
  final bytes = await file
      .openRead(0, _maximumConfigurationBytes + 1)
      .fold<List<int>>([], (bytes, part) => bytes..addAll(part));
  if (bytes.length > _maximumConfigurationBytes) {
    throw ContentCacheFailure(
      'cache_storage_invalid',
      l10n.coreCacheOwnershipTooLarge,
    );
  }
  return bytes;
}

Future<List<int>?> _readConfigurationOrMissing(File file) async {
  try {
    return await _boundedRead(file);
  } on FileSystemException catch (error) {
    if (error.osError?.errorCode == 2 ||
        Platform.isWindows && error.osError?.errorCode == 3) {
      return null;
    }
    rethrow;
  }
}

bool _equalBytes(List<int>? first, List<int>? second) {
  if (first == null || second == null) return first == second;
  if (first.length != second.length) return false;
  for (var i = 0; i < first.length; i++) {
    if (first[i] != second[i]) return false;
  }
  return true;
}

String _storageSize(int bytes) => bytes >= 1024 * 1024
    ? '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MiB'
    : bytes >= 1024
    ? '${(bytes / 1024).toStringAsFixed(2)} KiB'
    : '$bytes B';

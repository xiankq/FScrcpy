import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:isolate';

import 'package:path/path.dart' as p;
import 'package:fscrcpy/core/events/models/app_event.dart';
import 'package:fscrcpy/core/files/file_cancellation.dart';
import 'package:fscrcpy/core/files/file_directories.dart';
import 'package:fscrcpy/core/files/file_executor.dart';
import 'package:fscrcpy/core/files/file_failure.dart';
import 'package:fscrcpy/core/files/models/file_kind.dart';
import 'package:fscrcpy/core/files/file_paths.dart';
import 'package:fscrcpy/core/files/file_search.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/files/models/file_directory_facts.dart';
import 'package:fscrcpy/core/files/models/file_entry_fact.dart';
import 'package:fscrcpy/core/files/models/file_search_changed.dart';
import 'package:uuid/uuid.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

/// 拥有目录浏览与搜索快照；不持有持久传输状态。
final class FileCatalog implements FileSearch, FileDirectories {
  FileCatalog(this.executor);
  final FileExecutor executor;
  final _events = StreamController<AppEvent>.broadcast(sync: true);
  Stream<AppEvent> get events => _events.stream;
  final Map<String, _Scan> _scans = {};
  bool _closed = false;
  void _check() {
    if (_closed) throw FileFailure('closed', l10n.coreCatalogClosed);
  }

  static String mime(String path) => FileKind.mimeForPath(path);

  static bool _matches(FileCatalogEntry entry, FileCatalogFilter filter) =>
      switch (filter) {
        .all => true,
        .folders => entry.kind == 'directory',
        .images || .videos || .audio || .documents || .archives =>
          FileKind.classify(name: entry.name, mime: entry.mime).name ==
              filter.name,
      };

  static FileCatalogEntry _entry(String root, FileEntryFact fact) {
    final name = fact.pathName;
    return FileCatalogEntry(
      name: fact.displayName,
      path: name == null ? null : p.posix.join(root, name),
      kind: fact.stamp?.kind ?? 'failed',
      isDirectory: fact.stamp?.isDirectory ?? false,
      isSymlink: fact.stamp?.isLink ?? false,
      nameIsUtf8: name != null,
      canOpen: name != null && fact.error == null,
      canManage: name != null && fact.error == null,
      size: fact.stamp?.size,
      modified: fact.stamp?.modifiedSeconds,
      modifiedSeconds: fact.stamp?.modifiedSeconds ?? 0,
      mime: mime(fact.displayName),
      mode: fact.stamp?.mode ?? 0,
      sourceIdentity: fact.stamp?.identity,
      sourceStamp: fact.stamp,
      selectable:
          name != null &&
          fact.error == null &&
          (fact.stamp?.isFile == true || fact.stamp?.isDirectory == true),
      errorCode: fact.error?.code ?? (name == null ? 'invalid_filename' : null),
    );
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
  }) async {
    _check();
    final path = FilePaths.remote(target.path);
    if (offset < 0 || limit < 1 || limit > 10000) {
      throw FileFailure('invalid_argument', l10n.coreCatalogInvalidPaging);
    }
    final token = cancellation ?? FileCancellation();
    token.check();
    final facts = await executor.list(
      target.deviceId,
      path,
      local: false,
      limit: 10000,
      cancellation: token,
    );
    token.check();
    // 文件属性映射和全目录排序都在后台完成，只把请求的分页交给界面。
    final snapshot = await Isolate.run(() {
      final entries = facts.entries
          .map((e) => _entry(path, e))
          .where((e) => _matches(e, filter))
          .toList();
      entries.sort((a, b) {
        final directory = (a.kind == 'directory' ? 0 : 1).compareTo(
          b.kind == 'directory' ? 0 : 1,
        );
        if (directory != 0) return directory;
        final int result = switch (sort) {
          .size => (a.size ?? 0).compareTo(b.size ?? 0),
          .modified => (a.modified ?? 0).compareTo(b.modified ?? 0),
          .type => a.mime.compareTo(b.mime),
          .name => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
        };
        return (descending ? -result : result) != 0
            ? (descending ? -result : result)
            : a.name.compareTo(b.name);
      });
      return FileDirectorySnapshot(
        deviceId: target.deviceId,
        path: path,
        entries: List.unmodifiable(entries.skip(offset).take(limit)),
        total: entries.length,
        offset: offset,
        hasMore: offset + limit < entries.length,
        truncated: facts.truncated,
      );
    });
    token.check();
    return snapshot;
  }

  _Scan _startScan(
    String device,
    String root, {
    required String query,
    FileCatalogFilter filter = .all,
  }) {
    _check();
    root = FilePaths.remote(root);
    if (utf8.encode(query).length > 256 ||
        query.contains('\u0000') ||
        (query.trim().isEmpty && filter == .all)) {
      throw FileFailure(
        'invalid_argument',
        l10n.coreCatalogSearchQueryRequired,
      );
    }
    _matches(const FileCatalogEntry(mime: '', kind: ''), filter);
    if (_scans.values.where((s) => s.status == .running).length >= 4) {
      throw FileFailure('busy', l10n.coreCatalogSearchLimit);
    }
    while (_scans.length >= 16) {
      final old = _scans.entries
          .where((e) => e.value.status != .running)
          .firstOrNull;
      if (old == null) break;
      _scans.remove(old.key);
    }
    final scan = _Scan(const Uuid().v4(), device, root, query, filter);
    _scans[scan.id] = scan;
    scan.worker = _walk(scan);
    return scan;
  }

  @override
  Future<FileSearchSnapshot> startSearch(
    String deviceId, {
    required String path,
    required String query,
    FileCatalogFilter filter = .all,
  }) async =>
      _startScan(deviceId, path, query: query, filter: filter).searchSnapshot();

  @override
  Future<FileSearchSnapshot> readSearch(
    FileSearchTarget target, {
    int offset = 0,
    int limit = 500,
  }) async {
    _check();
    final scan = _search(target);
    _checkPage(offset, limit);
    return scan.searchSnapshot(offset: offset, limit: limit);
  }

  @override
  Future<void> cancelSearch(FileSearchTarget target) async {
    _check();
    final scan = _search(target);
    scan.cancellation.cancel();
    await scan.worker;
  }

  _Scan _search(FileSearchTarget target) {
    if (target.searchId.isEmpty || target.searchId.contains('\u0000')) {
      throw FileFailure('invalid_argument', l10n.coreCatalogSearchIdInvalid);
    }
    final scan = _findScan(target.deviceId, target.searchId);
    if (scan.root != target.path) {
      throw FileFailure(
        'search_scope_mismatch',
        l10n.coreCatalogSearchScopeMismatch,
      );
    }
    return scan;
  }

  Future<void> _walk(_Scan scan) async {
    final timer = Timer(const Duration(seconds: 30), () {
      scan.timedOut = true;
      scan.cancellation.cancel();
    });
    final queue = Queue<(String, int)>()..add((scan.root, 0));
    var directories = 0, bytes = 0;
    try {
      final root = await executor.stat(
        scan.device,
        scan.root,
        local: false,
        followStorageAlias: true,
        cancellation: scan.cancellation,
      );
      if (!root.isDirectory) {
        throw FileFailure('not_directory', l10n.coreCatalogSearchRootNotFolder);
      }
      while (queue.isNotEmpty) {
        scan.cancellation.check();
        final (path, depth) = queue.removeFirst();
        scan.currentDirectory = path;
        scan.visitedDirectories = directories + 1;
        if (++directories > 2048) {
          scan.limited = true;
          break;
        }
        FileDirectoryFacts facts;
        try {
          facts = await executor.list(
            scan.device,
            path,
            local: false,
            limit: 4096,
            cancellation: scan.cancellation,
          );
        } on FileFailure catch (e) {
          if (e.code == 'cancelled') rethrow;
          // 连接断开时剩下的目录都会失败，不把它们逐个记成读取问题。
          if (isDeviceDisconnectFailure(e.code)) rethrow;
          scan.issue(path, e.code, e.message);
          continue;
        }
        if (facts.truncated) {
          scan.issue(path, 'directory_limit', l10n.coreCatalogFolderOverLimit);
          scan.limited = true;
        }
        for (final fact in facts.entries) {
          scan.cancellation.check();
          if (++scan.visited > 50000) {
            scan.limited = true;
            break;
          }
          final entry = _entry(path, fact);
          final child = entry.path;
          if (child == null || fact.error != null) {
            scan.issue(
              path,
              fact.error?.code ?? 'invalid_filename',
              fact.error?.message ?? l10n.coreCatalogInvalidFileName,
            );
            continue;
          }
          if (fact.stamp?.isDirectory == true) {
            if (depth < 32) {
              queue.add((child, depth + 1));
            } else {
              scan.limited = true;
              scan.issue(child, 'depth_limit', l10n.coreCatalogDepthLimit);
            }
          }
          if (entry.name.toLowerCase().contains(scan.query.toLowerCase()) &&
              _matches(entry, scan.filter)) {
            bytes += utf8.encode(child).length + 256;
            if (scan.entries.length >= 500 || bytes > 8 * 1024 * 1024) {
              scan.limited = true;
              break;
            }
            scan.entries.add(entry);
          }
        }
        if (!_closed &&
            DateTime.now().difference(scan.lastProgress).inMilliseconds >=
                200) {
          scan.lastProgress = DateTime.now();
          _changed(scan);
        }
        if (scan.visited > 50000 ||
            scan.entries.length >= 500 ||
            bytes > 8 * 1024 * 1024) {
          break;
        }
      }
      scan.status = scan.limited || scan.issues.isNotEmpty
          ? .partial
          : .completed;
    } on FileFailure catch (e) {
      if (scan.interrupted || isDeviceDisconnectFailure(e.code)) {
        scan.status = .interrupted;
      } else if (e.code == 'cancelled') {
        scan.status = scan.timedOut ? .partial : .cancelled;
      } else {
        scan.issue(scan.root, e.code, e.message);
        scan.status = .failed;
      }
    } catch (e) {
      scan.issue(scan.root, 'scan_failed', '$e');
      scan.status = .failed;
    } finally {
      timer.cancel();
      scan.checkedAt = DateTime.now();
      if (!_closed) {
        _changed(scan);
      }
    }
  }

  void _changed(_Scan scan) => _events.add(
    FileSearchChanged((
      deviceId: scan.device,
      searchId: scan.id,
      path: scan.root,
    )),
  );

  _Scan _findScan(String device, String id) {
    final scan = _scans[id];
    if (scan == null) {
      throw FileFailure('search_not_found', l10n.coreCatalogSearchExpired);
    }
    if (scan.device != device) {
      throw FileFailure(
        'search_device_mismatch',
        l10n.coreCatalogSearchDeviceMismatch,
      );
    }
    return scan;
  }

  void _checkPage(int offset, int limit) {
    if (offset < 0 || limit < 1 || limit > 500) {
      throw FileFailure('invalid_argument', l10n.coreCatalogInvalidPage);
    }
  }

  /// 设备断开：停下它的搜索，结果记为「已中断」而不是用户停止。
  Future<void> cancelDevice(String device) async {
    final scans = _scans.values.where((s) => s.device == device).toList();
    for (final scan in scans) {
      if (scan.status == .running) scan.interrupted = true;
      scan.cancellation.cancel();
    }
    await Future.wait(scans.map((s) => s.worker));
  }

  Future<void> close() async {
    _closed = true;
    for (final scan in _scans.values) {
      scan.cancellation.cancel();
    }
    await Future.wait(_scans.values.map((s) => s.worker));
    await _events.close();
  }
}

class _Scan {
  _Scan(this.id, this.device, this.root, this.query, this.filter);
  final String id, device, root, query;
  final FileCatalogFilter filter;
  final cancellation = FileCancellation();
  final entries = <FileCatalogEntry>[];
  final issues = <FileCatalogIssue>[];
  final startedAt = DateTime.now();
  DateTime lastProgress = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime? checkedAt;
  FileSearchStatus status = .running;
  int visited = 0, visitedDirectories = 0;
  String currentDirectory = '';
  bool limited = false, timedOut = false, interrupted = false;
  Future<void> worker = Future.value();
  void issue(String path, String code, String reason) {
    if (issues.length < 128) {
      issues.add(FileCatalogIssue(path: path, code: code, reason: reason));
    }
  }

  FileSearchSnapshot searchSnapshot({int offset = 0, int limit = 500}) =>
      FileSearchSnapshot(
        deviceId: device,
        searchId: id,
        path: root,
        query: query,
        filter: filter,
        status: status,
        startedAt: startedAt,
        checkedAt: checkedAt,
        entries: List.unmodifiable(entries.skip(offset).take(limit)),
        issues: List.unmodifiable(issues),
        visitedEntries: visited,
        visitedDirectories: visitedDirectories,
        currentDirectory: currentDirectory,
        total: entries.length,
        hasMore: offset + limit < entries.length,
        limited: limited || timedOut,
      );
}

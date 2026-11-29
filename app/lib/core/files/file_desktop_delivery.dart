import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:adb/adb.dart';
import 'package:path/path.dart' as p;
import 'package:scrcpy_connect/core/errors/request_failure.dart';
import 'package:scrcpy_connect/core/files/document_limits.dart';
import 'package:scrcpy_connect/core/files/file_selection_requests.dart';
import 'package:scrcpy_connect/core/files/models/document_selection.dart';
import 'package:scrcpy_connect/core/files/models/document_event.dart';
import 'package:scrcpy_connect/core/files/system_documents.dart';
import 'package:scrcpy_connect/core/files/system_document_backend.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 桌面位置选择后的写入端；持久准入及未知结果仍由 FileExportService 统一拥有。
final class FileDesktopDelivery implements SystemDocumentBackend {
  static const scopeKey = 'scrcpy-connect-desktop-documents';
  static LocalFiles? _recoveringFiles;
  static Future<LocalFileScope>? _recoveringScope;
  static Future<void>? _recovery;

  /// 同 owner 重开先让原生排空旧 isolate 的复制；仅在关闭确认后移交新操作。
  static Future<void> recover(
    Future<LocalFiles> Function() files,
    String recoveryRoot,
  ) => _recovery ??= Future<void>.microtask(() async {
    _recoveringFiles ??= await files();
    _recoveringScope ??= _recoveringFiles!
        .openScope(scopeKey: scopeKey, allowedRoots: [_bytes(recoveryRoot)])
        .catchError((Object error, StackTrace stack) {
          _recoveringScope = null;
          Error.throwWithStackTrace(error, stack);
        });
    final scope = await _recoveringScope!;
    await scope.close();
    _recoveringScope = null;
    await _recoveringFiles!.close();
    _recoveringFiles = null;
  }).whenComplete(() => _recovery = null);

  FileDesktopDelivery({
    required this.files,
    required this.onConflictChanged,
    required this.selections,
    this.limits = const DocumentLimits(),
  });
  final Future<LocalFiles> Function() files;
  final void Function(DocumentConflictChanged) onConflictChanged;
  final FileSelectionRequests selections;
  final DocumentLimits limits;
  _DesktopSave? _active;
  bool _closed = false;

  @override
  Future<DocumentConflict?> readConflict(String operationId) async {
    final active = _active;
    final pending = active?.pending;
    return active?.id == operationId && pending != null ? pending : null;
  }

  @override
  Future<bool> resolveConflict(
    String operationId,
    String conflictId,
    DocumentConflictDecision decision, {
    bool applyToRemaining = false,
  }) async {
    final active = _active;
    if (active?.id != operationId ||
        active?.pending?.conflictId != conflictId ||
        active?.reply == null) {
      return false;
    }
    if (applyToRemaining && decision != .cancel) {
      active!.policy = switch (decision) {
        .keepBoth => DocumentConflictPolicy.keepBoth,
        .skip => DocumentConflictPolicy.skip,
        .cancel => throw StateError('取消决定不复用'),
      };
    }
    active!.reply!.complete(decision);
    active.reply = null;
    return true;
  }

  @override
  Future<void> cancel(String operationId) async {
    final active = _active;
    if (active == null || active.id != operationId) return;
    selections.cancel(active.id);
    active.cancel();
    if (active.finished.isCompleted) await _finish(active);
  }

  @override
  Future<DocumentOutcome> exportDocument(DocumentExportPlan plan) =>
      _write(plan);

  @override
  Future<DocumentOutcome> importDocuments(
    String operationId,
    DocumentImportKind kind,
  ) => throw RequestFailure(
    'platform_unavailable',
    l10n.coreDeliveryDesktopOriginalsOnly,
  );

  @override
  Future<void> releaseSource(String managedSourceId) => throw RequestFailure(
    'platform_unavailable',
    l10n.coreDeliveryDesktopNoImportSource,
  );

  Future<DocumentOutcome> _write(DocumentExportPlan plan) async {
    final previous = _active;
    if (!_closed && previous != null && previous.finished.isCompleted) {
      await _finish(previous);
    }
    if (_closed || _active != null) {
      throw RequestFailure('documents_busy', l10n.coreDeliveryDesktopBusy);
    }
    final op = _DesktopSave(plan.operationId);
    _active = op;
    DocumentOutcomeStatus status = .failed;
    try {
      final source = _absolute(plan.source.localPath);
      final name = plan.name;
      final kind = plan.source.kind.name;
      if (!['file', 'directory'].contains(kind) || !_safeName(name)) {
        throw RequestFailure(
          'invalid_argument',
          l10n.coreDeliveryOriginalInvalid,
        );
      }
      final selection = await Future.any([
        selections.request(
          DocumentSelectionRequest(
            operationId: op.id,
            mode: .desktopExport,
            name: name,
          ),
        ),
        op.cancelled.future.then<DocumentSelectionResult>(
          (_) => const DocumentSelectionCancelled(),
        ),
      ]);
      op.check();
      if (selection is DocumentSelectionCancelled) {
        return op.result(.cancelled);
      }
      if (selection is! DocumentDestinationSelected) {
        throw RequestFailure('invalid_path', l10n.coreDeliveryNoLocalLocation);
      }
      final chosen = selection.path;
      var destination = _absolute(chosen);
      if (destination == source || p.isWithin(source, destination)) {
        throw RequestFailure(
          'invalid_argument',
          l10n.coreDeliveryLocationInsideOriginal,
        );
      }
      op.destination = destination;
      op.scope = await (await files()).openScope(
        scopeKey: scopeKey,
        allowedRoots: [
          _bytes(p.dirname(source)),
          _bytes(p.dirname(destination)),
        ],
      );
      op.timer = Timer(limits.timeout, op.cancel);
      op.check();
      final stat = await op.scope!.stat(_bytes(source));
      if (stat.identity.kind.name != kind) {
        throw RequestFailure(
          'source_changed',
          l10n.coreDeliveryOriginalKindChanged,
        );
      }
      destination = await _copyNode(op, source, destination, 0) ?? destination;
      op.destination = destination;
      op.check();
      status = op.skipped > 0 ? .partial : .saved;
    } catch (error) {
      final uncertain =
          op.publishing ||
          error is LocalFileException &&
              [
                LocalFileErrorCode.resultUnknown,
                LocalFileErrorCode.cleanupUnconfirmed,
              ].contains(error.code);
      final cancelled =
          op.cancelled.isCompleted ||
          error is RequestFailure && error.code == 'cancelled';
      status = uncertain
          ? .resultUnknown
          : cancelled
          ? .cancelled
          : op.written
          ? .partial
          : .failed;
      op.errors.add(DocumentIssue(message: '$error'));
    } finally {
      selections.cancel(op.id);
      op.timer?.cancel();
      op.reply?.complete(.cancel);
      op.reply = null;
      op.pending = null;
      onConflictChanged(DocumentConflictChanged(op.id, null));
      try {
        await _finish(op);
      } catch (error) {
        status = .resultUnknown;
        op.errors.add(
          DocumentIssue(
            message: l10n.coreDeliveryDesktopCopyCloseUnconfirmed(error),
          ),
        );
      }
      op.finished.complete();
    }
    return op.result(status);
  }

  Future<String?> _target(_DesktopSave op, String destination) async {
    op.check();
    try {
      await op.scope!.stat(_bytes(destination));
    } on LocalFileException catch (error) {
      if (error.code == LocalFileErrorCode.notFound) return destination;
      rethrow;
    }
    var decision = switch (op.policy) {
      .ask => null,
      .skip => DocumentConflictDecision.skip,
      .keepBoth => DocumentConflictDecision.keepBoth,
    };
    if (decision == null) {
      final reply = Completer<DocumentConflictDecision>();
      op.reply = reply;
      op.pending = DocumentConflict(
        operationId: op.id,
        conflictId: _nonce(),
        name: p.basename(destination),
      );
      onConflictChanged(DocumentConflictChanged(op.id, op.pending));
      try {
        decision = await Future.any([
          reply.future,
          op.cancelled.future.then((_) => DocumentConflictDecision.cancel),
        ]);
      } finally {
        op.pending = null;
        op.reply = null;
        onConflictChanged(DocumentConflictChanged(op.id, null));
      }
    }
    op.check();
    if (decision == DocumentConflictDecision.cancel) {
      throw RequestFailure('cancelled', l10n.coreDeliverySaveCancelledKept);
    }
    if (decision == DocumentConflictDecision.skip) {
      op.skipped++;
      return null;
    }
    if (decision != DocumentConflictDecision.keepBoth) {
      throw RequestFailure(
        'invalid_decision',
        l10n.coreDocumentConflictUnresolved,
      );
    }
    final extension = p.extension(destination);
    return p.join(
      p.dirname(destination),
      '${p.basenameWithoutExtension(destination)} (${_nonce()})$extension',
    );
  }

  Future<String?> _copyNode(
    _DesktopSave op,
    String source,
    String requested,
    int depth,
  ) async {
    op.check();
    op.entries++;
    op.pathBytes += utf8.encode(source).length + utf8.encode(requested).length;
    if (depth > limits.maxDepth ||
        op.entries > limits.maxEntries ||
        op.pathBytes > limits.maxPathBytes) {
      throw RequestFailure('tree_limit', l10n.coreDeliveryTreeLimit);
    }
    final scope = op.scope!;
    final before = (await scope.stat(_bytes(source))).identity;
    var destination = await _target(op, requested);
    if (destination == null) return null;
    if (before.kind == LocalFileKind.directory) {
      op.check();
      op.publishing = true;
      await scope.mkdir(_bytes(destination), exclusive: true);
      op.publishing = false;
      op.directories++;
      op.written = true;
      final children = await scope.list(
        _bytes(source),
        maxEntries: limits.maxEntries - op.entries + 1,
      );
      for (final child in children.entries) {
        final name = utf8.decode(child.name);
        if (!_safeName(name)) {
          throw RequestFailure('invalid_path', l10n.coreDeliveryUnsafeName);
        }
        await _copyNode(
          op,
          p.join(source, name),
          p.join(destination, name),
          depth + 1,
        );
      }
    } else if (before.kind == LocalFileKind.file) {
      if (before.size > BigInt.from(limits.maxBytes - op.bytes)) {
        throw RequestFailure('byte_limit', l10n.coreDeliveryByteLimit);
      }
      final free = (await scope.stat(_bytes(p.dirname(destination)))).freeBytes;
      if (free == null ||
          free < before.size + BigInt.from(limits.reserveBytes)) {
        throw RequestFailure('storage_full', l10n.coreDeliveryStorageFull);
      }
      op.check();
      final copy = await scope.copy(
        source: LocalFileEndpoint.path(_bytes(source)),
        target: LocalFileEndpoint.part(
          _bytes(p.join(p.dirname(destination), '.interop-${_nonce()}.part')),
        ),
        maxBytes: limits.maxBytes - op.bytes,
        timeout: limits.timeout,
        expectedSource: before,
        cancellation: op.cancellation,
      );
      try {
        op.check();
        for (var attempt = 0; ; attempt++) {
          op.publishing = true;
          try {
            await scope.commit(
              copy,
              _bytes(destination!),
              expectedIdentity: copy.identity,
            );
            op.publishing = false;
            break;
          } on LocalFileException catch (error) {
            if (error.code != LocalFileErrorCode.conflict) rethrow;
            op.publishing = false;
            if (attempt >= 15) rethrow;
            destination = await _target(op, destination!);
            if (destination == null) return null;
          }
        }
        op.files++;
        op.bytes += copy.bytes;
        op.written = true;
      } finally {
        await copy.close();
      }
    } else {
      throw RequestFailure(
        'unsupported_source',
        l10n.coreDeliverySymlinksNotSaved,
      );
    }
    final after = (await scope.stat(_bytes(source))).identity;
    if (before.device != after.device ||
        before.inode != after.inode ||
        before.size != after.size ||
        before.modifiedSeconds != after.modifiedSeconds ||
        before.modifiedNanos != after.modifiedNanos ||
        before.kind != after.kind) {
      throw RequestFailure(
        'source_changed',
        l10n.coreDeliveryOriginalChangedDuringCopy,
      );
    }
    return destination;
  }

  Future<void> _finish(_DesktopSave op) async {
    await op.scope?.close();
    if (identical(_active, op)) _active = null;
  }

  @override
  Future<void> dispose() async {
    _closed = true;
    final op = _active;
    if (op == null) return;
    op.cancel();
    await op.finished.future;
    await _finish(op);
  }
}

String _nonce() => List.generate(
  12,
  (_) => Random.secure().nextInt(256).toRadixString(16).padLeft(2, '0'),
).join();
Uint8List _bytes(String path) => Uint8List.fromList(utf8.encode(path));
String _absolute(Object? path) {
  if (path is! String ||
      !p.isAbsolute(path) ||
      path.contains('\u0000') ||
      p.split(path).any((part) => part == '.' || part == '..')) {
    throw RequestFailure(
      'invalid_argument',
      l10n.coreDeliveryInvalidAbsoluteLocation,
    );
  }
  return p.normalize(path);
}

bool _safeName(String name) =>
    name.isNotEmpty &&
    name != '.' &&
    name != '..' &&
    !name.contains(RegExp(r'[/\\\x00\r\n]'));

final class _DesktopSave {
  _DesktopSave(this.id);
  final String id;
  final cancelled = Completer<void>(), finished = Completer<void>();
  final cancellation = AdbCancellation();
  LocalFileScope? scope;
  Timer? timer;
  DocumentConflict? pending;
  Completer<DocumentConflictDecision>? reply;
  DocumentConflictPolicy policy = .ask;
  String? destination;
  bool publishing = false, written = false;
  int bytes = 0,
      files = 0,
      directories = 0,
      skipped = 0,
      entries = 0,
      pathBytes = 0;
  final errors = <DocumentIssue>[];
  void cancel() {
    if (!cancelled.isCompleted) cancelled.complete();
    cancellation.cancel();
  }

  void check() {
    if (cancelled.isCompleted) {
      throw RequestFailure('cancelled', l10n.coreDeliveryDesktopCancelled);
    }
  }

  DocumentOutcome result(DocumentOutcomeStatus status) => DocumentOutcome(
    status: status,
    operationId: id,
    name: destination == null ? null : p.basename(destination!),
    localPath: destination,
    bytes: bytes,
    files: files,
    directories: directories,
    skipped: skipped,
    errors: List.unmodifiable(errors),
    partialDestinationPossible:
        status == DocumentOutcomeStatus.resultUnknown ||
        written && status != DocumentOutcomeStatus.saved,
    cacheRetained: true,
  );
}

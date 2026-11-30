import 'dart:async';

import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/settings/app_text.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:fscrcpy/core/devices/device_readiness_provider.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_directories.dart';
import 'package:fscrcpy/core/files/file_directory_notifier.dart';
import 'package:fscrcpy/core/files/file_mutations.dart';
import 'package:fscrcpy/core/files/file_paths.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';

import 'models/file_action_state.dart';

import 'package:fscrcpy/styles/locale.dart';

part 'file_actions_notifier.g.dart';

/// 单个文件页面的操作编排；离页撤销回执交付，不取消已登记的核心操作。
@riverpod
class FileActionsNotifier extends _$FileActionsNotifier {
  int _generation = 0;
  late FileMutations _mutations;
  late FileTransfers _transfers;
  late FileDirectories _directories;
  late DeviceReadiness _readiness;

  @override
  FileActionState build(FileDirectoryTarget target, {required Object scope}) {
    final generation = ++_generation;
    _mutations = ref.watch(fileMutationsProvider);
    _transfers = ref.watch(fileTransfersProvider);
    _directories = ref.watch(fileDirectoriesProvider);
    _readiness = ref.watch(deviceReadinessProvider(target.deviceId));
    ref.onDispose(() {
      if (_generation == generation) _generation++;
    });
    // 发送登记跨越连接换代时仍保持忙碌，避免再次点击造成重复传输。
    return FileActionState(busy: _sending);
  }

  bool _sending = false;

  bool _current(int generation) =>
      ref.mounted &&
      generation == _generation &&
      ref.read(deviceReadinessProvider(target.deviceId)) == _readiness &&
      identical(ref.read(fileMutationsProvider), _mutations) &&
      identical(ref.read(fileTransfersProvider), _transfers) &&
      identical(ref.read(fileDirectoriesProvider), _directories);

  Future<bool> createDirectory(String name) => _run(
    () => _mutations.createDirectory(
      target.deviceId,
      p.posix.join(target.path, FilePaths.name(name)),
    ),
  );

  Future<bool> rename(FileMutationSelection source, String name) => _run(
    () => _mutations.rename(
      target.deviceId,
      source,
      destination: p.posix.join(
        p.posix.dirname(source.path),
        FilePaths.name(name),
      ),
    ),
  );

  Future<bool> delete(List<FileMutationSelection> sources) =>
      _run(() => _mutations.delete(target.deviceId, sources));

  /// 传输一旦登记就算已发送：登记期间连接换代也返回成功，页面不会让用户再发一次；
  /// 传输本身的中断和继续由传输任务负责。
  Future<bool> send(List<FileTransferSelection> items) async {
    if (!ref.mounted || state.busy || _sending) return false;
    if (!ref.read(deviceReadinessProvider(target.deviceId)).ready ||
        !ref.read(fileDirectoryProvider(target)).verified) {
      state = FileActionState(
        error: AppText(
          'filesRefreshNeedsConnection',
          (l10n) => l10n.filesRefreshNeedsConnection,
        ),
      );
      return false;
    }
    _sending = true;
    state = const FileActionState(busy: true);
    try {
      await _transfers.startTransfer(
        FileTransferPlan(
          deviceId: target.deviceId,
          direction: .push,
          items: items,
        ),
      );
      return ref.mounted;
    } catch (error) {
      if (ref.mounted) {
        state = FileActionState(
          error: failureText(
            error,
            fallback: AppText(
              'filesActionUnconfirmed',
              (l10n) => l10n.filesActionUnconfirmed,
            ),
          ),
        );
      }
      return false;
    } finally {
      _sending = false;
      if (ref.mounted && state.busy) state = const FileActionState();
    }
  }

  Future<bool> _run(Future<void> Function() action) async {
    if (!ref.mounted || state.busy || _sending) return false;
    final generation = _generation;
    if (!ref.read(deviceReadinessProvider(target.deviceId)).ready ||
        !ref.read(fileDirectoryProvider(target)).verified) {
      state = FileActionState(
        error: AppText(
          'filesRefreshNeedsConnection',
          (l10n) => l10n.filesRefreshNeedsConnection,
        ),
      );
      return false;
    }
    state = const FileActionState(busy: true);
    try {
      if (!_current(generation)) return false;
      await action();
      if (!_current(generation)) return false;
      unawaited(ref.read(fileDirectoryProvider(target).notifier).refresh());
      final path = FilePaths.remote(target.path);
      final parent = p.posix.dirname(path);
      if (parent != path) {
        final parentQuery = fileDirectoryProvider((
          deviceId: target.deviceId,
          path: parent,
        ));
        if (ref.read(parentQuery.exists)) {
          unawaited(ref.read(parentQuery.notifier).refresh());
        }
      }
      return true;
    } catch (error) {
      if (_current(generation)) {
        state = FileActionState(
          error: failureText(
            error,
            fallback: AppText(
              'filesActionUnconfirmed',
              (l10n) => l10n.filesActionUnconfirmed,
            ),
          ),
        );
      }
      return false;
    } finally {
      if (_current(generation) && state.busy) state = const FileActionState();
    }
  }
}

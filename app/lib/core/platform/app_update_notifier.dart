import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import 'app_release.dart';
import 'app_update_download.dart';
import 'app_update_installer.dart';
import 'app_update_provider.dart';
import 'models/app_update_state.dart';

part 'app_update_notifier.g.dart';

/// 更新任务归主窗口所有，关闭弹窗或离开设置页不影响下载。
@Riverpod(keepAlive: true)
class AppUpdateNotifier extends _$AppUpdateNotifier {
  AppUpdateDownload? _download;

  @override
  AppUpdateState? build() {
    ref.onDispose(() => _download?.cancel());
    return null;
  }

  void cancel() => _download?.cancel();

  void clear() {
    if (state?.stage.busy != true) state = null;
  }

  Future<void> download(AppRelease release, {String? source}) async {
    if (state?.stage.busy == true) return;
    final task = _download = AppUpdateDownload(release.package!);
    void publish(
      AppUpdateStage stage, {
      String? source,
      int received = 0,
      File? file,
    }) {
      if (!ref.mounted) return;
      state = AppUpdateState(
        release,
        stage,
        source: source,
        received: received,
        file: file,
      );
    }

    publish(AppUpdateStage.downloading);
    try {
      final file = await task.run(
        source: source,
        progress: (name, received) => publish(
          AppUpdateStage.downloading,
          source: name,
          received: received,
        ),
        verifying: () => publish(AppUpdateStage.verifying),
      );
      if (!ref.mounted) return;
      if (file == null) {
        state = null;
      } else {
        publish(AppUpdateStage.ready, file: file);
      }
    } on Object catch (error) {
      if (error is UpdateMismatch) {
        publish(AppUpdateStage.verificationFailed);
      } else if (error is FileSystemException ||
          error is MissingPlatformDirectoryException ||
          error is PlatformException) {
        publish(AppUpdateStage.storageFailed);
      } else {
        publish(AppUpdateStage.downloadFailed);
        if (!isUpdateSourceError(error)) rethrow;
      }
    } finally {
      _download = null;
    }
  }

  Future<void> install() async {
    final current = state;
    final file = current?.file;
    if (current == null || file == null || current.stage.busy) return;
    final release = current.release;
    state = AppUpdateState(release, AppUpdateStage.opening);
    var result = AppUpdateStage.openFailed;
    try {
      await verifyUpdate(file, release.package!);
      if (!ref.mounted) return;
      final outcome = await ref.read(updateInstallerProvider)(
        file,
        release.package!.target,
      );
      if (outcome != AppInstallResult.failed) {
        result = AppUpdateStage.ready;
      }
    } on UpdateMismatch {
      result = AppUpdateStage.verificationFailed;
    } on FileSystemException {
      result = AppUpdateStage.storageFailed;
    } on ProcessException {
      result = AppUpdateStage.openFailed;
    } on PlatformException {
      result = AppUpdateStage.openFailed;
    } finally {
      if (ref.mounted) {
        state = AppUpdateState(
          release,
          result,
          file:
              result == AppUpdateStage.ready ||
                  result == AppUpdateStage.openFailed
              ? file
              : null,
        );
      }
    }
  }
}

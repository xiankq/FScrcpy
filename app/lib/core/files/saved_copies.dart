import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:fscrcpy/core/content/content_cache_failure.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/files/file_failure.dart';
import 'package:fscrcpy/core/files/models/file_transfer_snapshot.dart';
import 'package:fscrcpy/core/platform/platform_channels.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// 取回的原件和截图默认落在本机的「下载」：不用每次选位置，也知道去哪里找。
abstract final class SavedCopies {
  /// 桌面可以直接写进用户目录。手机和平板先取到私有暂存，再用 [publish] 交给系统。
  static final bool direct =
      Platform.isMacOS || Platform.isWindows || Platform.isLinux;

  /// 桌面的保存目录：[preferred] 是用户在设置里改过的位置，被移走时退回系统「下载」。
  static Future<String> directory([String? preferred]) async {
    if (preferred != null && await Directory(preferred).exists()) {
      return preferred;
    }
    final downloads = await getDownloadsDirectory();
    if (downloads != null && await downloads.exists()) return downloads.path;
    throw RequestFailure(
      'save_location_unavailable',
      l10n.coreSaveLocationUnavailable,
    );
  }

  /// 导出期间持有临时读租约。只有把暂存路径交给外部应用时才需长期保留。
  static Future<bool> publishTransfers(
    List<FileTransferSnapshot> tasks, {
    required Future<String> Function(String) acquire,
    required Future<void> Function(String) release,
  }) async {
    var saved = true;
    for (final task in tasks) {
      final path = task.localPath;
      if (path == null) {
        saved = false;
        continue;
      }
      try {
        final lease = await acquire(task.id);
        try {
          await publish(path, task.name);
        } finally {
          try {
            await release(lease);
          } catch (error, stack) {
            // 保留保存本身的结果，清理失败单独交付诊断。
            Zone.current.handleUncaughtError(error, stack);
          }
        }
      } on FileFailure {
        saved = false;
      } on ContentCacheFailure {
        saved = false;
      } on PlatformException {
        saved = false;
      } on MissingPlatformDirectoryException {
        saved = false;
      } on FileSystemException {
        saved = false;
      } on RequestFailure {
        saved = false;
      }
    }
    return saved;
  }

  /// 把暂存的文件或文件夹另存到系统「下载」。截图在 Android 进入「图片」。
  static Future<void> publish(
    String source,
    String name, {
    bool image = false,
  }) async {
    if (!Platform.isAndroid) {
      final target = direct
          ? await directory()
          : (await getApplicationDocumentsDirectory()).path;
      await copyInto(source, target, name);
      return;
    }
    await _publishAndroid(source, name, '', image);
  }

  static Future<void> _publishAndroid(
    String source,
    String name,
    String folder,
    bool image,
  ) async {
    final directory = await FileSystemEntity.isDirectory(source);
    if (directory) {
      var empty = true;
      await for (final entity in Directory(source).list(followLinks: false)) {
        if (entity is Link) {
          throw FileFailure('source_changed', l10n.coreTransferSourceChanged);
        }
        empty = false;
        await _publishAndroid(
          entity.path,
          p.basename(entity.path),
          p.join(folder, name),
          false,
        );
      }
      // 普通目录由 MediaStore 写入文件时创建，只有空目录要显式创建。
      if (!empty) return;
    }
    await const PlatformChannels().request('documents.platform.publish', {
      'path': source,
      'name': name,
      'folder': folder,
      'image': image,
      'directory': directory,
    });
  }

  /// 复制到 [directory]，不覆盖已有文件，返回实际路径。
  static Future<String> copyInto(
    String source,
    String directory,
    String name,
  ) async {
    await Directory(directory).create(recursive: true);
    if (await FileSystemEntity.isDirectory(source)) {
      // “文件”中可能已有同名目录。保留两份，避免把新旧内容合并。
      var target = Directory(p.join(directory, name));
      for (
        var index = 1;
        await FileSystemEntity.type(target.path, followLinks: false) !=
            FileSystemEntityType.notFound;
        index++
      ) {
        target = Directory(p.join(directory, '$name ($index)'));
      }
      await target.create();
      await for (final entity in Directory(source).list(followLinks: false)) {
        if (entity is Link) {
          throw FileFailure('source_changed', l10n.coreTransferSourceChanged);
        }
        await copyInto(entity.path, target.path, p.basename(entity.path));
      }
      return target.path;
    }
    final stem = p.basenameWithoutExtension(name);
    final extension = p.extension(name);
    for (var index = 0; ; index++) {
      final target = File(
        p.join(directory, index == 0 ? name : '$stem ($index)$extension'),
      );
      try {
        // 先独占创建再写入，两次保存同时进行时也不会互相覆盖。
        await target.create(exclusive: true);
      } on FileSystemException {
        if (index < 1000 && await target.exists()) continue;
        rethrow;
      }
      try {
        await File(source).openRead().pipe(target.openWrite());
        return target.path;
      } catch (_) {
        try {
          await target.delete();
        } on FileSystemException catch (cleanup, stack) {
          Zone.current.handleUncaughtError(cleanup, stack);
        }
        rethrow;
      }
    }
  }

  /// 在系统的文件管理器里选中 [path]。
  static Future<void> reveal(String path) async {
    final folder = p.dirname(path);
    final (program, arguments) = Platform.isMacOS
        ? ('open', ['-R', path])
        : Platform.isWindows
        ? ('explorer.exe', ['/select,', path])
        : ('xdg-open', [folder]);
    final result = await Process.run(program, arguments);
    // explorer.exe 打开成功也返回 1。
    if (result.exitCode != 0 && !Platform.isWindows) {
      throw RequestFailure('open_failed', l10n.coreRevealFailed);
    }
  }
}

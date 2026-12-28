import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' show AppExitResponse, AppExitType;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path/path.dart' as p;

import 'app_update_target.dart';
import 'desktop_update_worker.dart';

enum AppInstallResult { started, cancelled, failed }

/// 只在准备工作完成且接手的进程已就绪后，才通过应用已有的退出确认和清理流程。
Future<AppInstallResult> installAppUpdate(
  File file,
  AppUpdateTarget target,
) async {
  if (!target.restarts) return _openPackage(file);
  final worker = AppUpdateInstaller(
    target,
    processId: pid,
    requestExit: () async =>
        await ServicesBinding.instance.exitApplication(
          AppExitType.cancelable,
        ) ==
        AppExitResponse.exit,
  );
  return worker.install(file);
}

Future<AppInstallResult> _openPackage(File file) async {
  final result = await OpenFilex.open(file.path);
  return result.type == ResultType.done
      ? AppInstallResult.started
      : AppInstallResult.failed;
}

final class AppUpdateInstaller {
  const AppUpdateInstaller(
    this.target, {
    required this.processId,
    required this.requestExit,
  });

  final AppUpdateTarget target;
  final int processId;
  final Future<bool> Function() requestExit;

  Future<AppInstallResult> install(File file) async {
    final format = target.format;
    if (target.path.contains('\n') || target.path.contains('\r')) {
      return AppInstallResult.failed;
    }
    final directory = switch (format) {
      AppUpdateFormat.dmg ||
      AppUpdateFormat.appImage => Directory(p.dirname(target.path)),
      AppUpdateFormat.portable ||
      AppUpdateFormat.bundle => Directory(target.path),
      _ => file.parent,
    };
    Directory? stage;
    var handedOff = false;
    try {
      stage = await directory.createTemp('.fscrcpy-update-');
      final payload = Directory(p.join(stage.path, 'new'));
      await payload.create();
      switch (format) {
        case AppUpdateFormat.dmg:
          await _stageMac(file, stage, payload);
        case AppUpdateFormat.appImage:
          final image = await file.copy(
            p.join(payload.path, p.basename(target.path)),
          );
          await _run('/bin/chmod', ['755', image.path]);
        case AppUpdateFormat.bundle || AppUpdateFormat.portable:
          await _stageArchive(file, payload);
        case AppUpdateFormat.setup:
          await file.copy(p.join(stage.path, 'setup.exe'));
        case AppUpdateFormat.deb || AppUpdateFormat.rpm:
          // 由 PackageKit 和桌面的授权代理处理系统安装，应用不自行写入 /opt。
          await _run('/usr/bin/pkcon', [
            '--noninteractive',
            '--allow-reinstall',
            'install-local',
            file.path,
          ]);
        case AppUpdateFormat.apk:
          throw StateError('Android installs through the system installer.');
      }
      final worker = await startDesktopUpdateWorker(
        stage: stage,
        target: target,
        processId: processId,
      );
      try {
        final ready = await worker.stdout
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .firstWhere((line) => line == 'ready', orElse: () => '')
            .timeout(const Duration(seconds: 15));
        if (ready.isEmpty) return AppInstallResult.failed;
        handedOff = await requestExit();
        return handedOff
            ? AppInstallResult.started
            : AppInstallResult.cancelled;
      } finally {
        if (!handedOff) worker.kill();
      }
    } on TimeoutException {
      return AppInstallResult.failed;
    } on ProcessException {
      return AppInstallResult.failed;
    } on FileSystemException {
      return AppInstallResult.failed;
    } finally {
      if (!handedOff && stage != null) {
        try {
          await stage.delete(recursive: true);
        } on FileSystemException catch (error, stack) {
          _reportCleanup(error, stack);
        }
      }
    }
  }

  Future<void> _stageMac(File file, Directory stage, Directory payload) async {
    final mount = p.join(stage.path, 'mount');
    final copy = p.join(payload.path, p.basename(target.path));
    await _run('/usr/bin/hdiutil', [
      'attach',
      '-readonly',
      '-nobrowse',
      '-noautoopen',
      '-mountpoint',
      mount,
      file.path,
    ]);
    try {
      final app = p.join(mount, 'FScrcpy.app');
      final id = await _run('/usr/bin/plutil', [
        '-extract',
        'CFBundleIdentifier',
        'raw',
        '-o',
        '-',
        p.join(app, 'Contents/Info.plist'),
      ]);
      if (id.trim() != 'com.fscrcpy.app' ||
          !await File(p.join(app, 'Contents/MacOS/FScrcpy')).exists()) {
        throw const FileSystemException('Invalid FScrcpy bundle');
      }
      await _run('/usr/bin/ditto', [app, copy]);
    } finally {
      try {
        await _run('/usr/bin/hdiutil', ['detach', mount]);
      } on ProcessException catch (error, stack) {
        _reportCleanup(error, stack);
      }
    }
  }

  Future<void> _stageArchive(File file, Directory payload) async {
    final windows = target.format == AppUpdateFormat.portable;
    final tar = windows
        ? p.join(Platform.environment['SystemRoot']!, 'System32', 'tar.exe')
        : '/usr/bin/tar';
    await _run(tar, [
      '-xf',
      file.path,
      '-C',
      payload.path,
      if (!windows) '--strip-components=1',
    ]);
    final launcher = windows ? 'FScrcpy.exe' : 'fscrcpy';
    for (final name in [
      launcher,
      'data/flutter_assets/AssetManifest.bin',
      if (windows) 'flutter_windows.dll' else 'lib/libflutter_linux_gtk.so',
    ]) {
      if (!await File(p.join(payload.path, name)).exists()) {
        throw FileSystemException('Missing update file', name);
      }
    }
    // 便携目录可能也存放着用户文件。只替换发行包中的路径，不整体删除原目录。
    final entries = <String>[];
    await for (final item in payload.list(
      recursive: true,
      followLinks: false,
    )) {
      final relative = p.relative(item.path, from: payload.path);
      final destination = p.join(target.path, relative);
      final type = await FileSystemEntity.type(destination, followLinks: false);
      if (relative.contains('\n') ||
          relative.contains('\r') ||
          (type != FileSystemEntityType.notFound &&
              type !=
                  (item is Directory
                      ? FileSystemEntityType.directory
                      : FileSystemEntityType.file))) {
        throw FileSystemException('Invalid update path', relative);
      }
      if (item is! Directory) entries.add(relative);
    }
    await File(p.join(payload.parent.path, 'files'))
        .writeAsString('${entries.join("\n")}\n');
  }
}

void _reportCleanup(Object error, StackTrace stack) {
  FlutterError.reportError(
    FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'update cleanup',
    ),
  );
}

Future<String> _run(String program, List<String> arguments) async {
  final result = await Process.run(program, arguments);
  if (result.exitCode != 0) {
    throw ProcessException(
      program,
      arguments,
      'Update preparation failed',
      result.exitCode,
    );
  }
  return result.stdout as String;
}

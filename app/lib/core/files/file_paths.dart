import 'package:scrcpy_connect/core/files/file_failure.dart';

import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 被控 Android 路径与单项名称的共同不变量。
abstract final class FilePaths {
  static String name(String name) {
    if (name.isEmpty ||
        name == '.' ||
        name == '..' ||
        name.contains('/') ||
        name.contains('\u0000')) {
      throw FileFailure('invalid_name', l10n.coreFileOpsInvalidName);
    }
    return name;
  }

  static String remote(String path) {
    if (!path.startsWith('/') ||
        path.contains('\u0000') ||
        utf8.encode(path).length > 4096 ||
        path.split('/').contains('..')) {
      throw FileFailure('invalid_path', l10n.coreFileOpsInvalidDevicePath);
    }
    return p.posix.normalize(path);
  }
}

import 'package:scrcpy_connect/core/files/file_failure.dart';

import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:scrcpy_connect/core/settings/app_locale.dart';

/// 有界、无链接的暂存树核验。容量不明时拒绝新增，不猜测可删除内容。
Future<int> sourceTreeBytes(
  String path, {
  int maxEntries = 10001,
  int maxDepth = 65,
  int maxPathBytes = 16 * 1024 * 1024,
  int maxBytes = 8 * 1024 * 1024 * 1024,
}) async {
  var entries = 0, paths = 0, bytes = 0;
  Future<void> visit(String current, int depth) async {
    paths += utf8.encode(p.relative(current, from: path)).length;
    if (++entries > maxEntries || depth > maxDepth || paths > maxPathBytes) {
      throw FileFailure('source_tree_limit', l10n.coreShareStagingTreeLimit);
    }
    final type = await FileSystemEntity.type(current, followLinks: false);
    if (type == FileSystemEntityType.directory) {
      await for (final child in Directory(current).list(followLinks: false)) {
        await visit(child.path, depth + 1);
      }
    } else if (type == FileSystemEntityType.file) {
      bytes += (await File(current).stat()).size;
      if (bytes > maxBytes) {
        throw FileFailure('source_byte_limit', l10n.coreShareStagingFull);
      }
    } else {
      throw FileFailure('source_changed', l10n.coreShareStagingUnverifiable);
    }
  }

  if (!p.isAbsolute(path)) {
    throw FileFailure('invalid_path', l10n.coreShareStagingPathNotAbsolute);
  }
  await visit(path, 0);
  return bytes;
}

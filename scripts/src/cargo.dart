import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'repository_tooling.dart';

String get cargoExecutable =>
    executable('cargo') ?? p.join(userHome, '.cargo', 'bin', 'cargo');

/// 只读取本地工作区，不为架构检查或 Dart hook 下载依赖。
Future<Map<String, dynamic>> cargoMetadata(
  Directory root,
  String manifest,
) async {
  final result = await runTool(
    [
      cargoExecutable,
      'metadata',
      '--offline',
      '--locked',
      '--no-deps',
      '--format-version',
      '1',
      '--manifest-path',
      manifest,
    ],
    cwd: root,
    quiet: true,
  );
  return jsonDecode(result.stdout as String) as Map<String, dynamic>;
}

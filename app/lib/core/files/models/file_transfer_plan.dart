import 'package:scrcpy_connect/core/files/file_failure.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

enum FileTransferDirection { push, pull }

enum FileTransferConflict {
  ask,
  keepBoth,
  replace,
  skip;

  static FileTransferConflict parse(String value) => switch (value) {
    'ask' => ask,
    'keepBoth' => keepBoth,
    'replace' => replace,
    'skip' => skip,
    _ => throw FileFailure(
      'invalid_argument',
      l10n.coreTransferSelectionInvalid,
    ),
  };
}

enum FileTransferDestination {
  localPath,
  privateCache;

  static FileTransferDestination parse(String value) => switch (value) {
    'localPath' => localPath,
    'privateCache' => privateCache,
    _ => throw FileFailure(
      'cache_unavailable',
      l10n.coreTransferPrivateCacheNotConfigured,
    ),
  };
}

final class FileTransferSelection {
  const FileTransferSelection({
    required this.source,
    required this.destination,
  });
  factory FileTransferSelection.fromJson(Map<String, Object?> value) {
    if (value['source'] is! String || value['destination'] is! String) {
      throw FileFailure('invalid_argument', l10n.coreTransferPlanPathsRequired);
    }
    return FileTransferSelection(
      source: value['source'] as String,
      destination: value['destination'] as String,
    );
  }
  final String source, destination;
  Map<String, Object?> toJson() => {
    'source': source,
    'destination': destination,
  };
}

/// 入口解析后的传输计划。执行器不再读取命令参数或以布尔值猜测传输方向。
final class FileTransferPlan {
  FileTransferPlan({
    required this.deviceId,
    required this.direction,
    required List<FileTransferSelection> items,
    this.conflict = FileTransferConflict.ask,
    this.destination = FileTransferDestination.localPath,
  }) : items = List.unmodifiable(items);
  final String deviceId;
  final FileTransferDirection direction;
  final List<FileTransferSelection> items;
  final FileTransferConflict conflict;
  final FileTransferDestination destination;
}

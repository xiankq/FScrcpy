enum FileChangeKind { connection, recovery, directory, transfer }

/// 文件功能消费的变更事实；原始事件类型在功能入口处解释。
final class FileChange {
  const FileChange(this.kind, {this.deviceId, this.path, this.progressId});
  final FileChangeKind kind;
  final String? deviceId;
  final String? path;

  /// 仅字节进度携带任务 ID，任务状态和成员变化仍需刷新分组。
  final String? progressId;
}

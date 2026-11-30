class FileFailure implements Exception {
  const FileFailure(this.code, this.message);
  final String code;
  final String message;
  @override
  String toString() => '$code: $message';
}

/// 执行层报告的连接断开（传输通道关闭、设备离线），区别于其他失败。
bool isDeviceDisconnectFailure(String code) => const {
  'disconnected',
  'device_unavailable',
  'stale_connection',
  'transport_closed',
}.contains(code);

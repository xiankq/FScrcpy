/// 编号只在本次设备连接有效。名称用于展示，不作为显示器归属的凭据。
typedef RemoteDisplay = ({
  int id,
  int? width,
  int? height,
  int? density,
  String? type,
  String? name,
});

/// 空目的地遵循原来的整机或单应用路径。外接屏仅允许预览。
final class DisplayDestination {
  const DisplayDestination.desktop() : preview = null, connectionId = null;
  const DisplayDestination.preview(RemoteDisplay display, String connection)
    : preview = display,
      connectionId = connection;
  final String? connectionId;

  final RemoteDisplay? preview;
  bool get desktop => preview == null;

  @override
  bool operator ==(Object other) =>
      other is DisplayDestination &&
      connectionId == other.connectionId &&
      other.preview?.id == preview?.id;

  @override
  int get hashCode => Object.hash(connectionId, preview?.id);
}

extension RemoteDisplayCapabilities on RemoteDisplay {
  bool get canPreview =>
      id > 0 &&
      (type == 'external' || type == 'wifi') &&
      (width ?? 0) > 0 &&
      (height ?? 0) > 0;
}

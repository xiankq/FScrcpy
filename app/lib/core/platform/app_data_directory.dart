import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Windows 上 path_provider 用 exe 的产品名拼数据目录。产品名已从「邻接」改为
/// 「安卓互联」，数据目录仍沿用已发布版本的「邻接」，覆盖升级后设备记录、设置
/// 和授权密钥保持不变。其他平台按应用 ID 定位，不受显示名影响。
const _windowsDataFolder = '邻接';

/// 应用私有数据目录（设备记录、设置、ADB 身份、诊断日志）。
Future<Directory> appDataDirectory() async {
  final directory = await getApplicationSupportDirectory();
  if (!Platform.isWindows) return directory;
  return Directory(p.join(p.dirname(directory.path), _windowsDataFolder));
}

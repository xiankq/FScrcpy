import 'package:adb/adb.dart' show AdbCancellation;
import 'package:fscrcpy/core/devices/models/device_app.dart';

export 'package:fscrcpy/core/devices/models/device_app.dart';

abstract interface class DeviceApps {
  Future<List<DeviceApp>> readInstalledApps(
    String deviceId, {
    AdbCancellation? cancellation,
  });
  Future<RunningDeviceApps> readRunningApps(
    String deviceId, {
    bool allowStart = true,
    AdbCancellation? cancellation,
  });
  Future<DeviceAppIcon> readAppIcon(
    String deviceId,
    String packageName, {
    int? userId,
    bool allowStart = true,
    AdbCancellation? cancellation,
  });
}

/// 按名称或包名筛选；名称以关键词开头的排在前面，回车打开第一个才符合预期。
List<DeviceApp> matchingApps(List<DeviceApp> apps, String query) {
  final search = query.trim().toLowerCase();
  if (search.isEmpty) return apps;
  final leading = <DeviceApp>[], others = <DeviceApp>[];
  for (final app in apps) {
    if (app.name.toLowerCase().startsWith(search)) {
      leading.add(app);
    } else if ('${app.name} ${app.packageName}'.toLowerCase().contains(
      search,
    )) {
      others.add(app);
    }
  }
  return [...leading, ...others];
}

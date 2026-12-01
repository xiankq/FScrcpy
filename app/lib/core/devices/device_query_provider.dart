import 'dart:async';

import 'package:fscrcpy/core/events/models/app_event.dart';
import 'package:adb/adb.dart' show AdbCancellation;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:fscrcpy/core/devices/device_apps.dart';
import 'package:fscrcpy/core/devices/device_assessment.dart';
import 'package:fscrcpy/core/devices/device_calls.dart';
import 'package:fscrcpy/core/devices/device_inspection.dart';
import 'package:fscrcpy/core/devices/device_notifications.dart';
import 'package:fscrcpy/core/devices/models/device_battery.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/events/runtime_events_provider.dart';
import 'package:fscrcpy/core/recovery/models/recovery_event.dart';

part 'device_query_provider.g.dart';

/// 同一能力的设备读取共享连接事件筛选；每个查询独立持有取消令牌。
@Riverpod(retry: _noRetry)
Future<DeviceReading<DeviceDetails>> deviceDetails(
  Ref ref,
  String deviceId, {
  String? connectionId,
}) {
  final source = ref.watch(deviceInspectionProvider);
  final cancellation = _observeConnection(
    ref,
    ref.watch(runtimeEventsProvider),
    deviceId,
  );
  return source.readDetails(
    deviceId,
    connectionId: connectionId,
    cancellation: cancellation,
  );
}

@Riverpod(retry: _noRetry)
Future<DeviceReading<DeviceBattery>> deviceBattery(
  Ref ref,
  String deviceId, {
  required String connectionId,
}) {
  final source = ref.watch(deviceInspectionProvider);
  final cancellation = _observeConnection(
    ref,
    ref.watch(runtimeEventsProvider),
    deviceId,
  );
  final refresh = Timer(const Duration(seconds: 30), ref.invalidateSelf);
  ref.onDispose(refresh.cancel);
  return source.readBattery(
    deviceId,
    connectionId: connectionId,
    cancellation: cancellation,
  );
}

@Riverpod(retry: _noRetry)
Future<DeviceReading<DeviceCapacity>> sharedStorageCapacity(
  Ref ref,
  String deviceId, {
  String? connectionId,
}) {
  final source = ref.watch(deviceInspectionProvider);
  final cancellation = _observeConnection(
    ref,
    ref.watch(runtimeEventsProvider),
    deviceId,
  );
  return source.readSharedStorageCapacity(
    deviceId,
    connectionId: connectionId,
    cancellation: cancellation,
  );
}

@Riverpod(retry: _noRetry)
Future<DeviceCapabilities> deviceCapabilities(
  Ref ref,
  String deviceId, {
  int revision = 0,
}) {
  final source = ref.watch(deviceAssessmentProvider);
  final cancellation = _observeConnection(
    ref,
    ref.watch(runtimeEventsProvider),
    deviceId,
    eventPrefixes: const ['observation.', 'companion.stopped'],
  );
  return source.readCapabilities(deviceId, cancellation: cancellation);
}

@Riverpod(retry: _noRetry)
Future<DeviceDiagnosis> deviceDiagnosis(
  Ref ref,
  String deviceId, {
  int revision = 0,
}) {
  final source = ref.watch(deviceAssessmentProvider);
  final cancellation = _observeConnection(
    ref,
    ref.watch(runtimeEventsProvider),
    deviceId,
  );
  return source.diagnoseDevice(deviceId, cancellation: cancellation);
}

@Riverpod(retry: _noRetry)
Future<List<DeviceApp>> installedDeviceApps(Ref ref, String deviceId) {
  final source = ref.watch(deviceAppsProvider);
  final cancellation = _observeConnection(
    ref,
    ref.watch(runtimeEventsProvider),
    deviceId,
    connectionOnly: true,
  );
  return source.readInstalledApps(deviceId, cancellation: cancellation).then((
    apps,
  ) {
    if (!ref.mounted) return apps;
    final lease = ref.keepAlive();
    final expiration = Timer(const Duration(minutes: 1), lease.close);
    ref.onDispose(expiration.cancel);
    return apps;
  });
}

@Riverpod(retry: _noRetry)
Future<RunningDeviceApps> runningDeviceApps(Ref ref, String deviceId) {
  final source = ref.watch(deviceAppsProvider);
  final cancellation = _observeConnection(
    ref,
    ref.watch(runtimeEventsProvider),
    deviceId,
    connectionOnly: true,
  );
  return source.readRunningApps(deviceId, cancellation: cancellation);
}

@Riverpod(retry: _noRetry)
Future<DeviceAppIcon> deviceAppIcon(
  Ref ref,
  DeviceAppIconTarget target, {
  Object? revision,
}) {
  final source = ref.watch(deviceAppsProvider);
  final cancellation = _observeConnection(
    ref,
    ref.watch(runtimeEventsProvider),
    target.deviceId,
    connectionOnly: true,
  );
  return source
      .readAppIcon(
        target.deviceId,
        target.packageName,
        userId: target.userId,
        cancellation: cancellation,
      )
      .then((icon) {
        _keepRecentIcon(ref);
        return icon;
      });
}

/// 宫格和列表来回滚动时，滚出屏幕的图标不立即释放、也不重新向手机读取：
/// 保留最近离开屏幕的 [_recentIconLimit] 个成功结果。失败不保留，下次进入屏幕重试；
/// 连接事件让图标失效时照常重读。
const _recentIconLimit = 200;
// 键为每次保留的标记，值为释放这次保留的回调；插入顺序即最近离开屏幕的顺序。
final _recentIcons = <Object, void Function()>{};

void _keepRecentIcon(Ref ref) {
  if (!ref.mounted) return;
  final token = Object();
  final release = ref.keepAlive().close;
  void touch() {
    _recentIcons
      ..remove(token)
      ..[token] = release;
    while (_recentIcons.length > _recentIconLimit) {
      final oldest = _recentIcons.keys.first;
      _recentIcons.remove(oldest)!();
    }
  }

  touch();
  ref.onCancel(touch);
  ref.onDispose(() => _recentIcons.remove(token));
}

@Riverpod(retry: _noRetry)
Future<DeviceCallsSnapshot> deviceCallsSnapshot(Ref ref, String deviceId) {
  final source = ref.watch(deviceCallsProvider);
  final cancellation = _observeConnection(
    ref,
    ref.watch(runtimeEventsProvider),
    deviceId,
    eventPrefixes: const [
      'calls.',
      'call.incoming',
      'observation.',
      'companion.stopped',
    ],
  );
  return source.readCalls(deviceId, cancellation: cancellation);
}

@Riverpod(retry: _noRetry)
Future<DeviceNotificationsSnapshot> deviceNotificationsSnapshot(
  Ref ref,
  String deviceId,
) {
  final source = ref.watch(deviceNotificationsProvider);
  final cancellation = _observeConnection(
    ref,
    ref.watch(runtimeEventsProvider),
    deviceId,
    eventPrefixes: const [
      'notifications.',
      'observation.',
      'companion.stopped',
    ],
  );
  return source.readNotifications(deviceId, cancellation: cancellation);
}

/// 设备查询共享连接事件筛选；释放和源替换同步取消原读取。
AdbCancellation _observeConnection(
  Ref ref,
  Stream<RuntimeEvent> events,
  String deviceId, {
  List<String> eventPrefixes = const [],
  bool connectionOnly = false,
}) {
  if (connectionOnly) {
    ref.watch(
      deviceListProvider.select(
        (list) => list.devices
            .where((device) => device.id == deviceId)
            .firstOrNull
            ?.connectionId,
      ),
    );
  }
  final cancellation = AdbCancellation();
  final subscription = events.listen((event) {
    if (event.data is RecoveryEvent) {
      ref.invalidateSelf();
      return;
    }
    final type = event.type;
    if (event.telemetry) return;
    final owner = event.deviceId;
    if (owner != null && owner != deviceId) return;
    if ((!connectionOnly &&
            (type == 'devices.changed' || type.startsWith('device.'))) ||
        type == 'connections.stopped' ||
        eventPrefixes.any(type.startsWith)) {
      ref.invalidateSelf();
    }
  });
  ref.onDispose(() {
    try {
      cancellation.cancel();
    } finally {
      unawaited(subscription.cancel());
    }
  });
  return cancellation;
}

Duration? _noRetry(int _, Object _) => null;

import 'package:fscrcpy/core/settings/app_text.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';

part 'device_list_state.freezed.dart';

@freezed
class DeviceListState with _$DeviceListState {
  DeviceListState({
    List<DeviceSnapshot> devices = const [],
    this.loading = true,
    this.error,
  }) : devices = immutableDeviceSnapshots(devices);
  final List<DeviceSnapshot> devices;
  final bool loading;
  final AppText? error;

  /// 只关心一台设备的页面用它做 `select`：其他设备变化、列表刷新状态变化时不重建。
  DeviceSnapshot? device(String id) =>
      devices.where((device) => device.id == id).firstOrNull;
}

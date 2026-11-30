import 'package:scrcpy_connect/core/devices/models/device_battery.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/styles/locale.dart';

/// 没有名字时保存的是固定的中文占位名（见 `core/devices`），显示时按当前语言替换。
String deviceName(DeviceSnapshot device) => switch (device.name) {
  null || 'Android 设备' => device.model ?? l10n.commonAndroidDevice,
  final name => name,
};

bool deviceConnectionInProgress(DeviceSnapshot device) =>
    switch (device.status) {
      .connecting || .checking || .reconnecting || .authorizing => true,
      _ => false,
    };

bool hasDeviceConnectionIntent(DeviceSnapshot device) =>
    device.status == DeviceConnectionStatus.connected ||
    deviceConnectionInProgress(device) ||
    (device.transport != DeviceTransport.usb && device.autoReconnect == true);

String deviceStatusText(DeviceSnapshot device) => switch (device.status) {
  .offline when device.transport != .usb && device.autoReconnect =>
    l10n.commonStatusWaitingReconnect,
  .offline => l10n.commonStatusOffline,
  .connected => l10n.commonStatusConnected,
  .checking => l10n.commonStatusChecking,
  .connecting => l10n.commonStatusConnecting,
  .reconnecting => l10n.commonStatusReconnecting,
  .paired => l10n.commonStatusPaired,
  .unauthorized
      when device.transport == .tls || device.transport == .wireless =>
    l10n.commonStatusNeedsRepair,
  .unauthorized => l10n.commonStatusNeedsAllowOnPhone,
  .unknown => l10n.commonStatusUnchecked,
  .failed => l10n.commonStatusFailed,
  .authorizing => l10n.commonStatusAuthorizing,
};

String statusText(String status) => switch (status) {
  'connected' => l10n.commonStatusConnected,
  'checking' => l10n.commonStatusChecking,
  'connecting' => l10n.commonStatusConnecting,
  'reconnecting' => l10n.commonStatusReconnecting,
  'paired' => l10n.commonStatusPaired,
  'unauthorized' => l10n.commonStatusNeedsReauthorize,
  'available' => l10n.commonStatusAvailable,
  'limited' => l10n.commonStatusLimited,
  'unavailable' => l10n.commonStatusUnavailable,
  'needsSetup' => l10n.commonStatusNeedsSetup,
  'unknown' => l10n.commonStatusUnchecked,
  'completed' => l10n.commonStatusCompleted,
  'failed' => l10n.commonStatusFailed,
  'cancelled' => l10n.commonStatusCancelled,
  'running' => l10n.commonStatusRunning,
  'pending' => l10n.commonStatusPending,
  'queued' => l10n.commonStatusQueued,
  'finalizing' => l10n.commonStatusFinalizing,
  'interrupted' => l10n.commonStatusInterrupted,
  'skipped' => l10n.commonStatusSkipped,
  'ready' => l10n.commonStatusReady,
  'active' => l10n.commonStatusActive,
  'ringing' => l10n.commonStatusRinging,
  'dialing' => l10n.commonStatusDialing,
  'holding' => l10n.commonStatusHolding,
  'ended' => l10n.commonStatusEnded,
  'starting' => l10n.commonStatusStarting,
  'playing' => l10n.commonStatusPlaying,
  'stopped' => l10n.commonStatusStopped,
  'offline' => l10n.commonStatusOffline,
  'paused' => l10n.commonStatusPaused,
  'conflict' => l10n.commonStatusConflict,
  'partial' => l10n.commonStatusPartial,
  'partialFailure' => l10n.commonStatusPartialFailure,
  'completedWithSkips' => l10n.commonStatusCompletedWithSkips,
  _ => l10n.commonStatusUnverified,
};

String? deviceBatteryStatusLabel(DeviceBatteryStatus status) =>
    switch (status) {
      .charging => l10n.commonBatteryCharging,
      .discharging => l10n.commonBatteryDischarging,
      .notCharging => l10n.commonBatteryNotCharging,
      .full => l10n.commonBatteryFull,
      .unknown => null,
    };

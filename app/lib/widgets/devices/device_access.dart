import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/widgets/connection_content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/dialogs.dart';

/// 远端操作不可用时提供连接入口，连接后不自动重放该动作。
Future<void> offerDeviceConnection(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device,
) async {
  if (deviceConnectionInProgress(device)) {
    feedback(context, context.l10n.devicesConnectingRetryLater);
    return;
  }
  final connections = ref.read(deviceConnectionsProvider);
  final unauthorized = device.status == DeviceConnectionStatus.unauthorized;
  if (!await confirmConnectionChange(
        context,
        unauthorized
            ? (l10n) => l10n.devicesPhoneNotAuthorized
            : (l10n) => l10n.devicesNotConnected,
        (l10n) => l10n.devicesConnectToUseFeature,
        action: unauthorized
            ? (l10n) => l10n.devicesReauthorizeAction
            : (l10n) => l10n.devicesConnectAction,
      ) ||
      !context.mounted ||
      !identical(connections, ref.read(deviceConnectionsProvider))) {
    return;
  }
  await startDeviceConnection(context, ref, device);
}

Future<void> startDeviceConnection(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device,
) async {
  final connections = ref.read(deviceConnectionsProvider);
  if (device.transport == DeviceTransport.usb) {
    await UsbGuideRoute(deviceId: device.id).push<void>(context);
  } else if (device.status == .unauthorized &&
      (device.transport == .tls || device.transport == .wireless)) {
    // 无线调试的配对证书失效，只能重新配对；普通 TCP 重连会让手机重新弹出授权。
    await AddDeviceRoute(deviceId: device.id).push<void>(context);
  } else {
    try {
      await connections.connectDevice(device.id);
    } catch (error) {
      // 用户自己停止了这次连接（或被新的连接、停止取代），不是失败，不再提示。
      final cancelled = error is RequestFailure && error.code == 'cancelled';
      if (!cancelled &&
          context.mounted &&
          identical(connections, ref.read(deviceConnectionsProvider))) {
        feedback(
          context,
          failureMessage(
            error,
            fallback: context.l10n.devicesConnectFailedFallback,
          ),
          tone: BannerTone.error,
        );
      }
    }
    if (context.mounted &&
        identical(connections, ref.read(deviceConnectionsProvider))) {
      await ref.read(deviceListProvider.notifier).refresh();
    }
  }
}

/// [onConfirmed] 在用户确认后、开始等待旧连接收尾前调用，供按钮显示「正在停止」。
Future<void> stopDeviceConnection(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device, {
  void Function()? onConfirmed,
}) async {
  final management = ref.read(deviceManagementProvider);
  final current = ref.read(deviceListProvider.notifier).current(device);
  final online = current.status == DeviceConnectionStatus.connected;
  if (!await confirmConnectionChange(
        context,
        online
            ? (l10n) => l10n.devicesDisconnectTitle(deviceName(current))
            : (l10n) => l10n.devicesStopConnectionTitle(deviceName(current)),
        (l10n) => l10n.devicesDisconnectMessage,
        action: online
            ? (l10n) => l10n.devicesDisconnectAction
            : (l10n) => l10n.devicesStopConnectionAction,
      ) ||
      !context.mounted ||
      !identical(management, ref.read(deviceManagementProvider))) {
    return;
  }
  onConfirmed?.call();
  try {
    await management.disconnectDevice(current.id);
  } catch (error) {
    if (context.mounted) {
      feedback(
        context,
        failureMessage(
          error,
          fallback: context.l10n.devicesDisconnectUnconfirmed,
        ),
      );
    }
  }
  if (context.mounted &&
      identical(management, ref.read(deviceManagementProvider))) {
    await ref.read(deviceListProvider.notifier).refresh();
  }
}

Future<bool> removeSavedDevice(
  BuildContext context,
  WidgetRef ref,
  DeviceSnapshot device,
) async {
  final management = ref.read(deviceManagementProvider);
  if (!await confirmConnectionChange(
        context,
        (l10n) => l10n.devicesRemoveTitle(deviceName(device)),
        (l10n) => l10n.devicesRemoveMessage,
        action: (l10n) => l10n.devicesRemoveAction,
        danger: true,
      ) ||
      !context.mounted ||
      !identical(management, ref.read(deviceManagementProvider))) {
    return false;
  }
  var removed = false;
  try {
    await management.forgetDevice(device.id);
    removed = true;
  } catch (error) {
    if (context.mounted) {
      feedback(
        context,
        failureMessage(error, fallback: context.l10n.devicesRemoveUnconfirmed),
      );
    }
  }
  if (context.mounted &&
      identical(management, ref.read(deviceManagementProvider))) {
    await ref.read(deviceListProvider.notifier).refresh();
  }
  return removed;
}

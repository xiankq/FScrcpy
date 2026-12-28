import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/pages/devices/workspace/widgets/device_summary.dart';
import 'package:fscrcpy/pages/files/file_actions.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/widgets/devices/device_access.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/adaptive_button_row.dart';
import 'package:fscrcpy/widgets/buttons.dart';

class DeviceHero extends HookConsumerWidget {
  const DeviceHero({super.key, required this.device});
  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connections = ref.watch(deviceConnectionsProvider);
    final busy = useValueNotifier(false, [connections, device.id]);
    useListenable(busy);
    final currentBusy = useRef(busy);
    currentBusy.value = busy;
    bool isCurrent() =>
        context.mounted &&
        identical(currentBusy.value, busy) &&
        identical(connections, ref.read(deviceConnectionsProvider));
    final online = device.status == DeviceConnectionStatus.connected;
    final lifecycle = useAppLifecycleState();
    final visible =
        RemoteWindows.isVisible(context) &&
        ModalRoute.isCurrentOf(context) != false &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed);
    final connectionId = device.connectionId;
    final battery = online && visible && connectionId != null
        ? ref.watch(
            deviceBatteryProvider(device.id, connectionId: connectionId),
          )
        : null;
    final unauthorized = device.status == DeviceConnectionStatus.unauthorized;
    final connecting = busy.value || deviceConnectionInProgress(device);
    // 有连接意图的离线设备正在等待自动重连：可停止后续重连。
    final waiting =
        device.status == .offline && hasDeviceConnectionIntent(device);
    // 停止要等旧连接收尾，期间显示「正在停止…」，不只是变灰。
    final stopping = useState(false);
    final id = device.id;
    Future<void> stop() async {
      try {
        await stopDeviceConnection(
          context,
          ref,
          device,
          onConfirmed: () {
            if (context.mounted) stopping.value = true;
          },
        );
      } finally {
        if (context.mounted) stopping.value = false;
      }
    }

    final hasScreen = RemoteWindows.hasTarget(context, id);
    final mainAction = AppButton(
      role: connecting || waiting
          ? AppButtonRole.secondary
          : AppButtonRole.primary,
      onPressed: stopping.value
          ? null
          : connecting
          ? busy.value && !deviceConnectionInProgress(device)
                ? null
                : stop
          : waiting
          ? stop
          : () async {
              if (online) {
                await openRemoteRoute(context, deviceId: id);
              } else {
                busy.value = true;
                try {
                  await startDeviceConnection(context, ref, device);
                } finally {
                  if (isCurrent()) busy.value = false;
                }
              }
            },
      label: stopping.value
          ? context.l10n.devicesStopping
          : connecting
          ? context.l10n.devicesCancelConnection
          : waiting
          ? context.l10n.devicesStopReconnect
          : online
          ? hasScreen
                ? context.l10n.devicesResumeScreen
                : context.l10n.devicesOpenPhoneScreen
          : unauthorized
          ? context.l10n.devicesReauthorizeAction
          : device.status == .failed
          ? context.l10n.devicesRetry
          : context.l10n.devicesConnect,
    );
    // 设备详情放在设备管理里；这里留给最常用的第二件事。
    final send = AppButton(
      icon: AppIcons.send,
      onPressed: online
          ? () => unawaited(pickAndSend(context, ref, device))
          : null,
      label: context.l10n.filesSendFiles,
    );
    // 工作台概览（Ardot 37:1626）：hero-card，内距 20，概览与按钮间距 20，按钮间距 12。
    return Material(
      color: AppColors.of(context).card,
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(
          Radius.circular(DesignTokens.componentHeroCardRounded),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(DesignTokens.componentHeroCardPadding),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final wide =
                constraints.maxWidth >=
                520 * MediaQuery.textScalerOf(context).scale(1);
            final info = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DeviceSummary(
                  leading: wide,
                  device: device,
                  battery: battery?.hasError == false
                      ? battery?.value?.value
                      : null,
                  connecting: busy.value,
                  onOpen: online && !connecting
                      ? () => unawaited(openRemoteRoute(context, deviceId: id))
                      : null,
                  openLabel: hasScreen
                      ? context.l10n.devicesResumeScreen
                      : context.l10n.devicesOpenPhoneScreen,
                ),
                if (device.status == .failed || unauthorized) ...[
                  const SizedBox(height: DesignTokens.spacingSm),
                  Text(
                    device.transport == .usb
                        ? unauthorized
                              ? context.l10n.devicesAllowUsb
                              : context.l10n.devicesCheckUsbMessage
                        : unauthorized
                        ? context.l10n.setupHelpStepPair
                        : device.transport == .tcp && device.guid == null
                        ? context.l10n.setupLegacyTcpHint
                        : context.l10n.setupConnectFailed,
                    style: AppTypography.of(context).subheadline,
                  ),
                ],
              ],
            );
            final actions = AdaptiveButtonRow(
              spacing: DesignTokens.spacingMd,
              children: [
                mainAction,
                if (online)
                  send
                else if (device.status == .failed || unauthorized)
                  AppButton(
                    label: context.l10n.devicesConnectionDiagnostics,
                    onPressed: () =>
                        DiagnosticsRoute(deviceId: id).push<void>(context),
                  ),
              ],
            );
            if (wide) {
              return Row(
                children: [
                  Expanded(child: info),
                  const SizedBox(width: DesignTokens.spacingXl),
                  SizedBox(
                    width: constraints.maxWidth.clamp(520, 680) * .33,
                    child: actions,
                  ),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                info,
                const SizedBox(height: DesignTokens.spacingXl),
                actions,
              ],
            );
          },
        ),
      ),
    );
  }
}

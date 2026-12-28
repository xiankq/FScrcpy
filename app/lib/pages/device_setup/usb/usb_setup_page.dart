import 'dart:async';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/device_setup.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/platform/platform_channels.dart';
import 'package:fscrcpy/pages/device_setup/usb/models/usb_setup_state.dart';
import 'package:fscrcpy/pages/device_setup/usb/usb_setup_notifier.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/connection_content.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/pages/device_setup/usb/widgets/usb_status_card.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';

class UsbSetupPage extends HookConsumerWidget {
  const UsbSetupPage({
    super.key,
    this.embedded = false,
    this.deviceId,
    this.onUseWireless,
    this.prepareConnection,
  });
  final bool embedded;
  final Future<bool> Function()? prepareConnection;
  final String? deviceId;
  final VoidCallback? onUseWireless;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final content = useUsbSetupContent(
      context,
      ref,
      active: true,
      embedded: embedded,
      deviceId: deviceId,
      onUseWireless: onUseWireless,
      prepareConnection: prepareConnection,
    )!;
    if (embedded) {
      return SliverList.list(children: [content.body, ?content.primary]);
    }
    return PageFrame(
      title: context.l10n.setupAddDevice,
      bottom: content.primary,
      child: ConnectionContent(
        child: CustomScrollView(
          slivers: [
            const PageChromeSliver(),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(
                DesignTokens.componentPagePadding,
                DesignTokens.spacingMd,
                DesignTokens.componentPagePadding,
                DesignTokens.componentPagePadding,
              ),
              sliver: SliverToBoxAdapter(child: content.body),
            ),
            const PageChromeBottomSliver(),
          ],
        ),
      ),
    );
  }
}

/// 等手机插上时两次查找之间的间隔。
const _attachPollInterval = Duration(seconds: 2);

({Widget body, Widget? primary, bool offersPairing})? useUsbSetupContent(
  BuildContext context,
  WidgetRef ref, {
  required bool active,
  required String? deviceId,
  required VoidCallback? onUseWireless,
  required Future<bool> Function()? prepareConnection,
  bool embedded = true,

  /// 进来就等手机插上并直接连接；更改已有设备的连接要先确认，不能自动开始。
  bool autoStart = false,
}) {
  final setup = ref.watch(deviceSetupProvider);
  final management = ref.watch(deviceManagementProvider);
  final scope = useMemoized(Object.new, [deviceId, active]);
  final viewScope = useRef(scope)..value = scope;
  final provider = usbSetupProvider(deviceId: deviceId, scope: scope);
  final usbSupport = useFuture(
    useMemoized(() async {
      if (!active || kIsWeb || defaultTargetPlatform == TargetPlatform.iOS) {
        return false;
      }
      if (!Platform.isAndroid) return true;
      final response = await const PlatformChannels().requestOptional(
        'usb.hostSupport',
        const {},
      );
      return response?['supported'] == true;
    }, [active]),
  );
  final usbSupported = usbSupport.hasError ? false : usbSupport.data;
  final phase = active ? ref.watch(provider.select((s) => s.phase)) : null;
  final nothingAttached =
      active &&
      ref.watch(
        provider.select(
          (state) => switch (state.result) {
            UsbSelectionRequired(:final devices) => devices.isEmpty,
            _ => false,
          },
        ),
      );
  // 手机还没插上时隔一会儿再查一次；失败和未授权停下来，等用户处理后再点。
  useEffect(() {
    if (!autoStart || !active || usbSupported != true) return null;
    void look() {
      if (context.mounted && identical(viewScope.value, scope)) {
        unawaited(ref.read(provider.notifier).check());
      }
    }

    if (phase == UsbSetupPhase.idle) {
      Future.microtask(look);
      return null;
    }
    if (phase != UsbSetupPhase.completed || !nothingAttached) return null;
    final timer = Timer(_attachPollInterval, look);
    return timer.cancel;
  }, [scope, autoStart, active, usbSupported, phase, nothingAttached]);
  if (!active) return null;
  final state = ref.watch(provider);
  final actions = ref.read(provider.notifier);
  Future<void> check({String? serial, String? usbDeviceId}) async {
    if (state.hasPendingAttempt) return;
    final allowed = await prepareConnection?.call() ?? true;
    if (!allowed ||
        !context.mounted ||
        !identical(viewScope.value, scope) ||
        !identical(ref.read(deviceSetupProvider), setup) ||
        !identical(ref.read(deviceManagementProvider), management) ||
        !identical(ref.read(provider.notifier), actions)) {
      return;
    }
    await actions.check(serial: serial, usbDeviceId: usbDeviceId);
  }

  ref.listen(provider.select((value) => value.result), (_, result) {
    if (result case UsbConnected(:final receipt)) {
      WorkspaceRoute(deviceId: receipt.deviceId).pushReplacement(context);
    }
  });
  final colors = AppColors.of(context);
  final type = AppTypography.of(context);
  if (usbSupported == null) {
    return (
      offersPairing: false,
      body: Text(
        context.l10n.setupUsbCheckingSupport,
        textAlign: TextAlign.center,
        style: type.subheadline.copyWith(color: colors.textSecondary),
      ),
      primary: null,
    );
  }
  if (!usbSupported) {
    return (
      offersPairing: true,
      body: UsbStatusCard(
        title: context.l10n.setupUsbUnsupportedTitle,
        message: context.l10n.setupUsbUnsupportedMessage,
        status: UsbStatus.unsupported,
      ),
      primary: AppButton(
        role: AppButtonRole.primary,
        expand: true,
        onPressed:
            onUseWireless ??
            () => const WirelessGuideRoute().pushReplacement(context),
        icon: LucideIcons.keyRound,
        label: context.l10n.setupSwitchToPairingCode,
      ),
    );
  }
  final devices = switch (state.result) {
    UsbSelectionRequired(:final devices) => devices,
    _ => const <UsbDeviceChoice>[],
  };
  final detected = devices.isNotEmpty || state.result is UsbConnected;
  final checking = state.phase == .checking;
  final denied = state.phase == .authorizationRequired;
  final approving = state.phase == .awaitingApproval;
  final inspected = state.result is UsbSelectionRequired;
  final attaching =
      autoStart &&
      !detected &&
      switch (state.phase) {
        .idle || .checking || .completed => true,
        _ => false,
      };
  if (attaching) {
    return (
      offersPairing: false,
      body: UsbStatusCard(
        title: context.l10n.setupUsbWaitingTitle,
        message: context.l10n.setupUsbWaitingMessage,
        status: UsbStatus.waiting,
      ),
      primary: null,
    );
  }
  final primary = AppButton(
    role: AppButtonRole.primary,
    expand: true,
    // 等待手机允许时随时可以重新检查：立即结束本次握手，手机会再次弹出授权提示。
    onPressed: approving
        ? actions.restart
        : state.hasPendingAttempt
        ? null
        : () => check(),
    icon: AppIcons.refresh,
    busy: state.phase == .checking || state.phase == .cancelling,
    label: switch (state.phase) {
      .checking => context.l10n.setupChecking,
      .awaitingApproval => context.l10n.setupRecheck,
      .cancelling => context.l10n.setupCancelling,
      .cleanupRequired => context.l10n.setupWaitingCleanup,
      _ =>
        inspected || denied
            ? context.l10n.setupRecheck
            : context.l10n.setupCheckConnectionAction,
    },
  );
  final children = <Widget>[
    UsbStatusCard(
      title: approving
          ? context.l10n.setupTapAllowOnPhone
          : checking
          ? context.l10n.setupUsbChecking
          : denied
          ? context.l10n.setupUsbDenied
          : detected
          ? context.l10n.setupUsbDetected
          : inspected
          ? context.l10n.setupUsbNotDetected
          : context.l10n.setupConnectPhone,
      message: approving
          ? context.l10n.setupUsbApprovalMessage
          : checking
          ? context.l10n.setupUsbCheckingMessage
          : denied
          ? context.l10n.setupUsbDeniedMessage
          : detected
          ? context.l10n.setupUsbDetectedMessage
          : inspected
          ? context.l10n.setupUsbNotDetectedMessage
          : context.l10n.setupUsbIdleMessage,
      status: checking
          ? UsbStatus.checking
          : detected
          ? UsbStatus.detected
          : UsbStatus.waiting,
    ),
    if (state.hasPendingAttempt)
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppButton(
          role: AppButtonRole.text,
          onPressed: state.phase == .cancelling ? null : actions.cancel,
          label: switch (state.phase) {
            .cancelling => context.l10n.setupCancelling,
            .cleanupRequired => context.l10n.setupRetryCancel,
            _ => context.l10n.setupCancelCheck,
          },
        ),
      ),
    if (state.message != null) StateNote(context.text(state.message!)),
    if (state.result case UsbSelectionRequired(:final message?))
      if (message != state.message?.of(context.l10n)) StateNote(message),
  ];
  final trailing = <Widget>[
    if (!embedded)
      Align(
        alignment: AlignmentDirectional.centerStart,
        child: AppButton(
          role: AppButtonRole.text,
          onPressed: () async {
            if (state.hasPendingAttempt) await actions.cancel();
            if (context.mounted &&
                identical(viewScope.value, scope) &&
                identical(ref.read(provider.notifier), actions) &&
                !ref.read(provider).hasPendingAttempt) {
              if (onUseWireless != null) {
                onUseWireless();
              } else {
                WirelessGuideRoute().pushReplacement(context);
              }
            }
          },
          label: context.l10n.setupUseWireless,
        ),
      ),
  ];
  final rows = Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ...children,
      if (devices.isNotEmpty) ...[
        const SizedBox(height: DesignTokens.spacingMd),
        SettingsGroup(
          children: [
            for (final (index, device) in devices.indexed)
              AppListRow(
                leading: const ListIconBadge(icon: LucideIcons.smartphone),
                title: Text(
                  device.name?.isNotEmpty == true
                      ? device.name!
                      : device.serial.isNotEmpty
                      ? device.serial
                      : context.l10n.setupUsbDeviceNumbered(index + 1),
                ),
                chevron: true,
                onTap: device.device?.status == .connected
                    ? () =>
                          WorkspaceRoute(deviceId: device.device!.id)
                              .pushReplacement(context)
                    : !state.hasPendingAttempt &&
                          (device.usbDeviceId?.isNotEmpty == true ||
                              device.serial.isNotEmpty)
                    ? () => check(
                        usbDeviceId: device.usbDeviceId?.isNotEmpty == true
                            ? device.usbDeviceId
                            : null,
                        serial: device.serial.isNotEmpty ? device.serial : null,
                      )
                    : null,
              ),
          ],
        ),
      ],
      ...trailing,
    ],
  );
  return (body: rows, primary: primary, offersPairing: false);
}

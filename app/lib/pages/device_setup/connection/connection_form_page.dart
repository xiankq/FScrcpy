import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/connection_validation.dart';
import 'package:fscrcpy/core/devices/device_connection_control.dart';
import 'package:fscrcpy/core/devices/device_setup.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/pages/device_setup/connection/connection_attempt_notifier.dart';
import 'package:fscrcpy/pages/device_setup/connection/models/connection_attempt_request.dart';
import 'package:fscrcpy/pages/device_setup/connection/widgets/connection_address_fields.dart';
import 'package:fscrcpy/pages/device_setup/connection/widgets/connection_attempt_status.dart';
import 'package:fscrcpy/pages/device_setup/connection/widgets/connection_mode_selector.dart';
import 'package:fscrcpy/pages/device_setup/pairing/qr_pairing_page.dart';
import 'package:fscrcpy/pages/device_setup/usb/usb_setup_page.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/tab_transition.dart';
import 'package:fscrcpy/widgets/connection_content.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';

export 'package:fscrcpy/pages/device_setup/connection/widgets/connection_failure_note.dart'
    show ConnectionFailureNote;
export 'package:fscrcpy/pages/device_setup/connection/widgets/connection_mode_selector.dart'
    show AddDeviceMode;

class ConnectionFormPage extends HookConsumerWidget {
  const ConnectionFormPage({
    super.key,
    this.pairing = false,
    this.address = '',
    this.port = '',
    this.deviceId,
    this.transport,
    this.initialMode,
    this.reauthorizing = false,
    this.configuring = false,
    this.additionalContent,
  });
  final bool pairing;
  final String address;
  final String port;
  final String? deviceId;
  final ConnectionTransport? transport;
  final AddDeviceMode? initialMode;
  final bool reauthorizing;
  final bool configuring;
  final Widget? additionalContent;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final deviceManagement = ref.watch(deviceManagementProvider);
    final setup = ref.watch(deviceSetupProvider);
    final connections = ref.watch(deviceConnectionsProvider);
    final mode = useState(
      initialMode ?? (this.pairing ? AddDeviceMode.pairing : AddDeviceMode.ip),
    );
    final completingPairing = useState(false);
    final currentDeviceId = useState(deviceId);
    final identityAddress = useRef(address.trim());
    final tlsLocked = useState(transport == ConnectionTransport.tls);
    final host = useTextEditingController(text: address);
    useListenable(host);
    final pairingPort = useTextEditingController(
      text: this.pairing ? port : '',
    );
    final portField = useTextEditingController(
      text: !this.pairing && port.isNotEmpty
          ? port
          : transport != ConnectionTransport.tls
          ? '5555'
          : '',
    );
    final code = useTextEditingController();
    final attemptPage = useState(false);
    final form = useMemoized(() => GlobalKey<FormState>(), [mode.value]);
    final scope = useMemoized(Object.new, [
      deviceId,
      configuring,
      reauthorizing,
    ]);
    final viewScope = useRef(scope)..value = scope;
    final provider = connectionAttemptProvider(scope: scope);
    final flow = ref.watch(provider);
    final actions = ref.read(provider.notifier);
    // 手机正在显示授权提示：由设备投影给出，页面只读取本次尝试所属的设备。
    final awaitingApproval =
        flow.busy &&
        ref.watch(
          deviceListProvider.select(
            (list) => list.devices.any(
              (device) =>
                  device.id == flow.deviceId &&
                  device.status == DeviceConnectionStatus.authorizing,
            ),
          ),
        );
    final selectedTransport = useState(transport ?? ConnectionTransport.tcp);
    final effectiveTransport = completingPairing.value || tlsLocked.value
        ? ConnectionTransport.tls
        : selectedTransport.value;
    final pairing =
        mode.value == AddDeviceMode.pairing && !completingPairing.value;
    final activePort = pairing ? pairingPort : portField;
    final legacyTcp = effectiveTransport == ConnectionTransport.tcp;
    bool ownsScope() =>
        context.mounted &&
        identical(viewScope.value, scope) &&
        identical(setup, ref.read(deviceSetupProvider)) &&
        identical(connections, ref.read(deviceConnectionsProvider)) &&
        identical(deviceManagement, ref.read(deviceManagementProvider));
    useEffect(() {
      Future.microtask(() {
        if (ownsScope()) attemptPage.value = false;
      });
      return null;
    }, [scope, setup, connections, deviceManagement]);
    ref.listen(provider, (previous, next) {
      if (!ownsScope()) return;
      if (next.deviceId != null && next.address != null) {
        currentDeviceId.value = next.deviceId;
        identityAddress.value = next.address!;
      }
      if (next.pairing != null && next.pairing != previous?.pairing) {
        tlsLocked.value = true;
        selectedTransport.value = ConnectionTransport.tls;
        portField.clear();
      }
      final connected = next.connectedDeviceId;
      if (connected != null &&
          connected != previous?.connectedDeviceId &&
          attemptPage.value &&
          ModalRoute.of(context)?.isCurrent != false) {
        WorkspaceRoute(deviceId: connected).pushReplacement(context);
      }
    });

    String? targetDeviceId() => host.text.trim() == identityAddress.value
        ? currentDeviceId.value
        : deviceId;

    final preparing = useState(false);
    Future<bool> prepareConnection({String? address}) async {
      final selected = mode.value;
      final settings = ref.read(systemSettingsProvider);
      final allowed = selected == .usb || !settings.canOpen(.localNetwork)
          ? null
          : await settings.checkLocalNetwork(address: address);
      if (!context.mounted || !ownsScope() || mode.value != selected) {
        return false;
      }
      if (allowed == false) {
        final openSettings = await confirm(
          context,
          (l10n) => l10n.devicesCheckNetworkDenied,
          (l10n) => l10n.devicesCheckNetworkDeniedMessage,
          action: (l10n) => l10n.devicesOpenLocalNetworkSettings,
        );
        if (openSettings &&
            context.mounted &&
            !await settings.open(.localNetwork) &&
            context.mounted) {
          feedback(
            context,
            context.l10n.devicesOpenLocalNetworkSettingsFailed,
            tone: BannerTone.error,
          );
        }
        return false;
      }
      if ((configuring || reauthorizing) &&
          !await confirmConnectionChange(
            context,
            (l10n) => l10n.setupApplyConfigTitle,
            (l10n) => l10n.setupApplyConfigMessage,
            action: (l10n) => l10n.setupApplyAndConnect,
          )) {
        return false;
      }
      if (!context.mounted) return false;
      return true;
    }

    Future<void> submit() async {
      if (preparing.value || !flow.canSubmit) return;
      final invalid = form.currentState?.validateGranularly();
      if (invalid == null) return;
      if (invalid.isNotEmpty) {
        if (invalid.first.widget.key case ValueKey<FocusNode>(:final value)) {
          value.requestFocus();
        }
        return;
      }
      final address = host.text.trim();
      final request = pairing
          ? ConnectionAttemptRequest.pair(
              address: address,
              port: int.parse(activePort.text.trim()),
              code: code.text.trim(),
              deviceId: targetDeviceId(),
            )
          : ConnectionAttemptRequest.connect(
              endpoint: DeviceEndpoint(
                address: address,
                port: int.parse(activePort.text.trim()),
                transport: effectiveTransport == ConnectionTransport.tls
                    ? .tls
                    : .tcp,
              ),
              deviceId: targetDeviceId(),
              configure: configuring || reauthorizing,
            );
      preparing.value = true;
      try {
        if (!await prepareConnection(address: address) ||
            !context.mounted ||
            !ownsScope() ||
            !ref.read(provider).canSubmit) {
          return;
        }
        FocusScope.of(context).unfocus();
        if (pairing) code.clear();
        attemptPage.value = true;
        await actions.submit(request);
      } finally {
        if (context.mounted) preparing.value = false;
      }
    }

    Future<bool> selectMode(AddDeviceMode next) async {
      final reset = await actions.reset();
      if (!context.mounted || !ownsScope()) return false;
      if (!reset) {
        attemptPage.value = true;
        return false;
      }
      attemptPage.value = false;
      mode.value = next;
      return true;
    }

    Future<void> completePairing(String address, String? id) async {
      if (!await actions.reset() || !context.mounted || !ownsScope()) return;
      host.text = address;
      currentDeviceId.value = id ?? currentDeviceId.value;
      identityAddress.value = address.trim();
      tlsLocked.value = true;
      completingPairing.value = true;
      selectedTransport.value = ConnectionTransport.tls;
      portField.clear();
      mode.value = AddDeviceMode.ip;
      attemptPage.value = false;
    }

    Future<void> closeAttempt() async {
      if (!await actions.cancel() || !context.mounted || !ownsScope()) return;
      attemptPage.value = false;
    }

    final qr = useQrPairingContent(
      context,
      ref,
      active: mode.value == .qr,
      autoGenerate: !configuring && !reauthorizing,
      prepareConnection: prepareConnection,
      deviceId: deviceId,
      onConnectionPort: completePairing,
      onPaired: (paired) {
        host.text = paired.address;
        identityAddress.value = host.text.trim();
        currentDeviceId.value = paired.deviceId ?? currentDeviceId.value;
        tlsLocked.value = true;
        selectedTransport.value = ConnectionTransport.tls;
        portField.clear();
      },
    );
    final usb = useUsbSetupContent(
      context,
      ref,
      active: mode.value == .usb,
      deviceId: targetDeviceId(),
      prepareConnection: prepareConnection,
      onUseWireless: () => selectMode(.pairing),
    );
    Future<void> openNearby() async {
      final previousMode = mode.value;
      if (mode.value == AddDeviceMode.qr || mode.value == AddDeviceMode.usb) {
        if (!await selectMode(AddDeviceMode.pairing)) return;
      }
      if (!context.mounted) return;
      final selection = await const DiscoveryRoute(selection: true)
          .push<DiscoveredDevice>(context);
      if (!context.mounted || !ownsScope()) return;
      if (selection == null) {
        await selectMode(previousMode);
        return;
      }
      actions.clearFeedback();
      final device = selection;
      final endpoint = device.endpoints.firstOrNull;
      final isPairing = device.kind == .pairing;
      if (!await selectMode(
        isPairing ? AddDeviceMode.pairing : AddDeviceMode.ip,
      )) {
        return;
      }
      if (!context.mounted || !ownsScope()) return;
      completingPairing.value = false;
      host.text = endpoint?.address ?? '';
      if (isPairing) portField.clear();
      (isPairing ? pairingPort : portField).text =
          endpoint?.port.toString() ?? '';
      currentDeviceId.value = deviceId ?? device.deviceId;
      identityAddress.value = host.text.trim();
      tlsLocked.value =
          transport == ConnectionTransport.tls || device.kind != .tcp;
      selectedTransport.value = device.kind == .tcp
          ? ConnectionTransport.tcp
          : ConnectionTransport.tls;
    }

    final primary = switch (mode.value) {
      .qr => qr!.primary,
      .usb =>
        usb!.primary ??
            const SizedBox(height: DesignTokens.componentButtonFilledHeight),
      _ => AppButton(
        role: AppButtonRole.primary,
        expand: true,
        onPressed: flow.busy || preparing.value ? null : submit,
        busy: preparing.value,
        icon: LucideIcons.link,
        label: pairing
            ? context.l10n.setupPairAndConnect
            : context.l10n.setupConnectDevice,
      ),
    };
    final body = switch (mode.value) {
      .qr => qr!.body,
      .usb => usb!.body,
      _ => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConnectionAddressFields(
            address: host,
            port: activePort,
            pairingCode: code,
            pairing: pairing,
            legacyTcp: legacyTcp,
            enabled: !flow.busy && !preparing.value,
            onAddressChanged: (next) {
              if (next.trim() != identityAddress.value) actions.clearFeedback();
            },
          ),
          if (flow.notice != null) StateNote(flow.notice!),
        ],
      ),
    };

    return PopScope(
      canPop: !attemptPage.value,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !attemptPage.value) return;
        await closeAttempt();
      },
      child: Stack(
        children: [
          Offstage(
            offstage: attemptPage.value,
            child: PageFrame(
              title: configuring
                  ? context.l10n.setupConnectionSettings
                  : reauthorizing
                  ? context.l10n.setupReauthorize
                  : context.l10n.setupAddDevice,
              bottom: primary,
              child: ConnectionContent(
                child: CustomScrollView(
                  slivers: [
                    const PageChromeSliver(),
                    SliverPadding(
                      padding: _formPadding,
                      sliver: SliverMainAxisGroup(
                        slivers: [
                          if (!configuring)
                            SliverToBoxAdapter(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  SettingsGroup(
                                    children: [
                                      AppListRow(
                                        leading: const Icon(
                                          AppIcons.connectionDiscovery,
                                          size: DesignTokens
                                              .componentIconTileSize,
                                          color: DesignTokens.colorAccentTeal,
                                        ),
                                        title: Text(
                                          context.l10n.setupNearbyDevices,
                                        ),
                                        chevron: true,
                                        onTap: flow.busy ? null : openNearby,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(
                                    height: DesignTokens.spacingLg,
                                  ),
                                  ConnectionModeSelector(
                                    selected: mode.value,
                                    onChanged: selectMode,
                                  ),
                                  const SizedBox(
                                    height: DesignTokens.spacingLg,
                                  ),
                                ],
                              ),
                            ),
                          SliverToBoxAdapter(
                            child: TabContent(
                              child: Form(key: form, child: body),
                            ),
                          ),
                          const SliverToBoxAdapter(
                            child: SizedBox(height: DesignTokens.spacingXs),
                          ),
                          SliverToBoxAdapter(
                            child: Align(
                              alignment: AlignmentDirectional.centerStart,
                              child: TextButton(
                                style: _helpButtonStyle(context),
                                onPressed: () =>
                                    Navigator.of(context).push<void>(
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            _ConnectionHelpPage(
                                              mode: mode.value,
                                              legacyTcp: legacyTcp,
                                            ),
                                      ),
                                    ),
                                child: Text(switch (mode.value) {
                                  .pairing => context.l10n.setupPairingHelp,
                                  .qr => context.l10n.setupQrHelp,
                                  .usb => context.l10n.setupUsbHelp,
                                  .ip => context.l10n.setupIpHelp,
                                }),
                              ),
                            ),
                          ),
                          if (additionalContent != null)
                            SliverToBoxAdapter(child: additionalContent!),
                        ],
                      ),
                    ),
                    const PageChromeBottomSliver(),
                  ],
                ),
              ),
            ),
          ),
          if (attemptPage.value)
            Positioned.fill(
              child: ConnectionAttemptStatus(
                busy: flow.busy,
                awaitingApproval: awaitingApproval,
                onRestart: actions.restart,
                checking: flow.checking,
                cancelling: flow.cancelling,
                failure: flow.failure,
                pairing: pairing,
                legacyTcp: legacyTcp,
                paired:
                    flow.pairing?.recorded == true ||
                    (pairing && flow.pairing != null),
                address: host.text.trim(),
                onCancel: closeAttempt,
                onEdit: closeAttempt,
                onRetry: () {
                  if (pairing && code.text.isEmpty) {
                    attemptPage.value = false;
                    form.currentState?.validate();
                  } else {
                    submit();
                  }
                },
                onRecheck: actions.recheck,
              ),
            ),
        ],
      ),
    );
  }
}

/// 正文从页头下 12 开始，左右 16（design.md「页面结构」）。
const _formPadding = EdgeInsets.fromLTRB(
  DesignTokens.componentPagePadding,
  DesignTokens.spacingMd,
  DesignTokens.componentPagePadding,
  DesignTokens.componentPagePadding,
);

/// 帮助入口：左对齐的 `button-text`，文字与正文起点对齐，不加箭头（design.md「按钮」）。
ButtonStyle _helpButtonStyle(BuildContext context) =>
    AppButton.styleOf(context, role: AppButtonRole.text).copyWith(
      padding: const WidgetStatePropertyAll(EdgeInsets.zero),
      minimumSize: const WidgetStatePropertyAll(
        Size(
          DesignTokens.componentBarButtonSize,
          DesignTokens.componentBarButtonSize,
        ),
      ),
    );

/// 帮助步骤卡（Ardot 帮助步骤 37:2500）的序号圆点。
const _stepNumberSize = 28.0;

class _ConnectionHelpPage extends StatelessWidget {
  const _ConnectionHelpPage({required this.mode, required this.legacyTcp});
  final AddDeviceMode mode;
  final bool legacyTcp;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final (title, instructions) = switch (mode) {
      .pairing => (
        context.l10n.setupPairingHelpTitle,
        [
          context.l10n.setupPairingHelpStep1,
          context.l10n.setupPairingHelpStep2,
          context.l10n.setupPairingHelpStep3,
        ],
      ),
      .qr => (
        context.l10n.setupQrHelpTitle,
        [
          context.l10n.setupQrHelpStep1,
          context.l10n.setupQrHelpStep2,
          context.l10n.setupQrHelpStep3,
        ],
      ),
      .usb => (
        context.l10n.setupUsbHelp,
        [
          context.l10n.setupUsbHelpStep1,
          context.l10n.setupUsbHelpStep2,
          context.l10n.setupUsbHelpStep3,
        ],
      ),
      .ip => (
        context.l10n.setupIpHelp,
        [
          legacyTcp
              ? context.l10n.setupIpHelpStep1Legacy
              : context.l10n.setupIpHelpStep1,
          context.l10n.setupIpHelpStep2,
          context.l10n.setupIpHelpStep3,
        ],
      ),
    };
    return PageFrame(
      title: title,
      onBack: () => Navigator.pop(context),
      child: Builder(
        builder: (context) => ListView.separated(
          padding: _formPadding + PageChromePadding.of(context),
          itemCount: instructions.length,
          separatorBuilder: (_, _) =>
              const SizedBox(height: DesignTokens.spacingMd),
          itemBuilder: (context, index) => ContentPanel(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  constraints: const BoxConstraints(
                    minWidth: _stepNumberSize,
                    minHeight: _stepNumberSize,
                  ),
                  alignment: Alignment.center,
                  decoration: ShapeDecoration(
                    color: colors.primaryContainer,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: type.label.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: DesignTokens.spacingMd),
                Expanded(
                  child: Padding(
                    // 首行与 28 点序号居中对齐（subheadline 行高 20）。
                    padding: const EdgeInsets.only(top: DesignTokens.spacingXs),
                    child: Text(instructions[index], style: type.subheadline),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

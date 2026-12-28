import 'package:fscrcpy/widgets/device_labels.dart';

import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/connection_validation.dart';
import 'package:fscrcpy/core/devices/device_connection_control.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/devices/nearby_phones.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/pages/device_setup/connection/connection_attempt_notifier.dart';
import 'package:fscrcpy/pages/device_setup/connection/connection_help_page.dart';
import 'package:fscrcpy/pages/device_setup/connection/models/connection_attempt_request.dart';
import 'package:fscrcpy/pages/device_setup/connection/widgets/connection_address_fields.dart';
import 'package:fscrcpy/pages/device_setup/connection/widgets/connection_attempt_status.dart';
import 'package:fscrcpy/pages/device_setup/connection/widgets/connection_ways.dart';
import 'package:fscrcpy/pages/device_setup/discovery/nearby_phones_section.dart';
import 'package:fscrcpy/pages/device_setup/pairing/qr_pairing_content.dart';
import 'package:fscrcpy/pages/device_setup/pairing/qr_pairing_notifier.dart';
import 'package:fscrcpy/pages/device_setup/usb/usb_setup_page.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/tab_transition.dart';
import 'package:fscrcpy/widgets/connection_content.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';

export 'package:fscrcpy/pages/device_setup/connection/widgets/connection_failure_note.dart'
    show ConnectionFailureNote;
export 'package:fscrcpy/pages/device_setup/connection/models/add_device_mode.dart';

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
    final entry =
        initialMode ??
        (this.pairing ? AddDeviceMode.pairing : AddDeviceMode.ip);
    final mode = useState(entry);
    final completingPairing = useState(false);
    final currentDeviceId = useState(deviceId);
    final target = deviceId == null
        ? null
        : ref.watch(
            deviceListProvider.select(
              (state) => state.devices
                  .where((device) => device.id == deviceId)
                  .firstOrNull,
            ),
          );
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

    Future<bool> start(ConnectionAttemptRequest request, String address) async {
      preparing.value = true;
      try {
        if (!await prepareConnection(address: address) ||
            !context.mounted ||
            !ownsScope() ||
            !ref.read(provider).canSubmit) {
          return false;
        }
        FocusScope.of(context).unfocus();
        attemptPage.value = true;
        unawaited(actions.submit(request));
        return true;
      } finally {
        if (context.mounted) preparing.value = false;
      }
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
      if (await start(request, address)) {
        if (pairing) code.clear();
      }
    }

    Future<bool> selectMode(AddDeviceMode next) async {
      if (mode.value == .qr && next != .qr) {
        final qr = qrPairingProvider(deviceId: deviceId, scope: scope);
        if (!await ref.read(qr.notifier).leaveMode() || !ownsScope()) {
          return false;
        }
      }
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

    void openHelp() => Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) =>
            ConnectionHelpPage(mode: mode.value, legacyTcp: legacyTcp),
      ),
    );

    final busy = flow.busy || preparing.value;
    final offerCode =
        !configuring &&
        mode.value == .qr &&
        ref.watch(
          qrPairingProvider(deviceId: deviceId, scope: scope).select(
            (state) => state.phase == .failed || state.phase == .expired,
          ),
        );
    final qr = useQrPairingContent(
      context,
      ref,
      scope: scope,
      active: mode.value == .qr,
      autoGenerate: !configuring && !reauthorizing,
      prepareConnection: prepareConnection,
      deviceId: deviceId,
      onConnectionPort: completePairing,
      onHelp: openHelp,
      onPairingCode: offerCode && !busy ? () => selectMode(.pairing) : null,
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
      autoStart: !configuring && !reauthorizing,
      onUseWireless: () => selectMode(.pairing),
    );
    Future<void> connectNearby(NearbyPhone phone) async {
      if (preparing.value || flow.busy) return;
      final service = phone.service;
      final saved = phone.saved;
      if (saved?.status == DeviceConnectionStatus.connected &&
          deviceId == null) {
        WorkspaceRoute(deviceId: saved!.id).pushReplacement(context);
        return;
      }
      // 没配过对的加密连接连不上，和正在等配对码的手机一样先去填配对码。
      final needsCode =
          service.kind == .pairing || service.kind == .tls && saved == null;
      actions.clearFeedback();
      if (!await selectMode(
        needsCode ? AddDeviceMode.pairing : AddDeviceMode.ip,
      )) {
        return;
      }
      if (!context.mounted || !ownsScope()) return;
      final endpoint = service.endpoint;
      final tls = service.kind != .tcp;
      completingPairing.value = false;
      host.text = endpoint.address;
      portField.text = service.kind == .pairing ? '' : '${endpoint.port}';
      pairingPort.text = service.kind == .pairing ? '${endpoint.port}' : '';
      currentDeviceId.value = deviceId ?? saved?.id;
      identityAddress.value = host.text.trim();
      tlsLocked.value = transport == ConnectionTransport.tls || tls;
      selectedTransport.value = tls
          ? ConnectionTransport.tls
          : ConnectionTransport.tcp;
      if (needsCode) return;
      await start(
        ConnectionAttemptRequest.connect(
          endpoint: DeviceEndpoint(
            address: endpoint.address,
            port: endpoint.port,
            transport: tls ? .tls : .tcp,
          ),
          deviceId: currentDeviceId.value,
          configure: configuring || reauthorizing,
        ),
        endpoint.address,
      );
    }

    final primary = switch (mode.value) {
      .qr => null,
      .usb => usb!.primary,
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
      .qr => qr!,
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
      canPop: !attemptPage.value && mode.value == entry,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (attemptPage.value) {
          await closeAttempt();
        } else {
          await selectMode(entry);
        }
      },
      child: Stack(
        children: [
          Offstage(
            offstage: attemptPage.value,
            child: PageFrame(
              subtitle: target == null ? null : deviceName(target),
              title: configuring
                  ? context.l10n.setupConnectionSettings
                  : reauthorizing
                  ? context.l10n.setupReauthorize
                  : switch (mode.value) {
                      .qr => context.l10n.setupAddDevice,
                      .usb => context.l10n.setupUsbPageTitle,
                      .pairing => context.l10n.setupCodePageTitle,
                      .ip => context.l10n.setupIpPageTitle,
                    },
              child: ConnectionContent(
                child: CustomScrollView(
                  slivers: [
                    const PageChromeSliver(),
                    SliverPadding(
                      padding: _formPadding,
                      sliver: SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TabContent(
                              child: Form(
                                key: form,
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    body,
                                    // 主按钮紧跟内容，不停在窗口底边：大窗口里两者离得太远。
                                    if (primary != null) ...[
                                      const SizedBox(
                                        height: DesignTokens.spacingLg,
                                      ),
                                      primary,
                                    ],
                                  ],
                                ),
                              ),
                            ),
                            if (mode.value != .qr)
                              Align(
                                alignment: AlignmentDirectional.centerStart,
                                child: TextButton(
                                  style: helpButtonStyle(context),
                                  onPressed: openHelp,
                                  child: Text(switch (mode.value) {
                                    .ip => context.l10n.setupIpHelp,
                                    .usb => context.l10n.setupUsbHelpTitle,
                                    _ => context.l10n.setupHelpTitle,
                                  }),
                                ),
                              ),
                            if (mode.value == .qr)
                              NearbyPhonesSection(
                                enabled: !busy && !attemptPage.value,
                                onSelected: connectNearby,
                              ),
                            if (!configuring)
                              ConnectionWays(
                                showPairingCode:
                                    !offerCode &&
                                    !(usb?.offersPairing ?? false),
                                current: mode.value,
                                onSelected: busy ? null : selectMode,
                              ),
                            ?additionalContent,
                          ],
                        ),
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

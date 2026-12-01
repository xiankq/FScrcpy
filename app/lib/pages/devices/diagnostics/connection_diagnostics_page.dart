import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/device_query_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/platform/platform_capabilities_provider.dart';
import 'package:fscrcpy/pages/devices/diagnostics/widgets/device_function_checks.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/action_row.dart';
import 'package:fscrcpy/widgets/async_content.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/connection_content.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';

class ConnectionDiagnosticsPage extends HookConsumerWidget {
  const ConnectionDiagnosticsPage({super.key, required this.device});
  final DeviceSnapshot device;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final revision = useState(0);
    final provider = deviceDiagnosisProvider(
      device.id,
      revision: revision.value,
    );
    final query = ref.watch(provider);
    final systemSettings = ref.watch(systemSettingsProvider);
    final localAccess = useFuture(
      useMemoized(
        () => device.transport == .usb
            ? Future<bool?>.value(null)
            : systemSettings.checkLocalNetwork(address: device.address),
        [device.transport, device.address, revision.value, systemSettings],
      ),
      preserveState: false,
    );
    final checking =
        query.isLoading ||
        localAccess.connectionState == ConnectionState.waiting;
    void refresh() => revision.value++;
    // 从这里打开本地网络设置后，回到前台时自动重新检查一次。
    final returningFromSettings = useRef(false);
    useEffect(() {
      final listener = AppLifecycleListener(
        onResume: () {
          if (!returningFromSettings.value) return;
          returningFromSettings.value = false;
          refresh();
        },
      );
      return listener.dispose;
    }, const []);
    // 连接诊断（Ardot H16 2:704）：连接检查、处理入口与功能检查分组，底部通栏「重新检查」。
    return PageFrame(
      title: context.l10n.devicesConnectionDiagnostics,
      bottom: query.hasValue || revision.value > 0
          ? AppButton(
              role: AppButtonRole.primary,
              expand: true,
              onPressed: checking ? null : refresh,
              icon: AppIcons.refresh,
              busy: checking,
              label: context.l10n.devicesRecheck,
            )
          : null,
      child: ConnectionContent(
        child: AsyncContent(
          loading: query.isLoading,
          data: query.value,
          error: query.error,
          onRefresh: refresh,
          emptyTitle: context.l10n.devicesDiagnosticsEmpty,
          builder: (context, data) {
            final current = data.device;
            final connected = data.connected;
            final unauthorized =
                current.status == DeviceConnectionStatus.unauthorized;
            final usb = current.transport == DeviceTransport.usb;
            final reachable = data.tcpReachable;
            final networkDenied =
                !usb &&
                (data.networkError == 'permission_denied' ||
                    reachable != true && localAccess.data == false);
            final identity = data.identityPresent;
            final checks = <({String name, bool ok, String message})>[
              (
                name: connected
                    ? context.l10n.devicesCheckConnected
                    : unauthorized
                    ? context.l10n.devicesCheckNeedsReauth
                    : context.l10n.devicesNotConnected,
                ok: connected,
                message: connected
                    ? context.l10n.devicesCheckConnectedMessage
                    : unauthorized
                    ? context.l10n.devicesCheckReauthMessage
                    : context.l10n.devicesCheckNotConnectedMessage,
              ),
              if (usb)
                (
                  name: data.usbBackendAvailable == false
                      ? context.l10n.devicesCheckUsbUnsupported
                      : connected
                      ? context.l10n.devicesCheckUsbConnected
                      : context.l10n.devicesCheckUsbNeedsCheck,
                  ok: connected,
                  message: data.usbBackendAvailable == false
                      ? context.l10n.devicesCheckUsbUnsupportedMessage
                      : context.l10n.devicesCheckUsbMessage,
                )
              else
                (
                  name: networkDenied
                      ? context.l10n.devicesCheckNetworkDenied
                      : reachable == true
                      ? context.l10n.devicesCheckReachable
                      : reachable == false
                      ? context.l10n.devicesCheckUnreachable
                      : context.l10n.devicesCheckNetworkUnchecked,
                  ok: reachable == true,
                  message: networkDenied
                      ? context.l10n.devicesCheckNetworkDeniedMessage
                      : reachable == true
                      ? context.l10n.devicesCheckReachableMessage
                      : reachable == false
                      ? context.l10n.devicesCheckUnreachableMessage
                      : context.l10n.devicesCheckNetworkUncheckedMessage,
                ),
              (
                name: identity == true
                    ? context.l10n.devicesCheckIdentityReady
                    : identity == false
                    ? context.l10n.devicesCheckIdentityUnreadable
                    : context.l10n.devicesCheckIdentityUnknown,
                ok: identity == true,
                message: identity == true
                    ? context.l10n.devicesCheckIdentityReadyMessage
                    : context.l10n.devicesCheckIdentityMessage,
              ),
            ];
            final colors = AppColors.of(context);
            final details = <Widget>[
              if (!usb && (current.address ?? '').isNotEmpty)
                StateNote(
                  context.l10n.devicesCurrentEndpoint(
                    current.address ?? '',
                    current.port?.toString() ??
                        context.l10n.devicesPortNotRecorded,
                  ),
                ),
              SectionTitle(context.l10n.devicesConnectionChecks, first: true),
              SettingsGroup(
                children: [
                  for (final check in checks)
                    AppListRow(
                      title: Text(check.name),
                      subtitle: check.ok ? null : Text(check.message),
                      trailing: Icon(
                        check.ok
                            ? LucideIcons.circleCheck
                            : LucideIcons.circleAlert,
                        size: DesignTokens.componentSectionGlyphSize,
                        color: check.ok ? colors.success : colors.warning,
                      ),
                    ),
                ],
              ),
              if ((current.reason ?? '').isNotEmpty)
                StateNote(context.l10n.devicesConnectionProblem),
            ];
            final actions = <Widget>[
              const SizedBox(height: DesignTokens.componentListSectionGap),
              SettingsGroup(
                children: [
                  if (networkDenied && systemSettings.canOpen(.localNetwork))
                    ActionRow(
                      icon: LucideIcons.wifi,
                      color: FunctionTone.connection,
                      title: context.l10n.devicesOpenLocalNetworkSettings,
                      onTap: () async {
                        if (await systemSettings.open(.localNetwork)) {
                          returningFromSettings.value = true;
                        } else if (context.mounted) {
                          feedback(
                            context,
                            context.l10n.devicesOpenLocalNetworkSettingsFailed,
                          );
                        }
                      },
                    ),
                  ActionRow(
                    icon: AppIcons.viewOptions,
                    color: FunctionTone.connection,
                    title: context.l10n.devicesConnectionSettings,
                    onTap: () =>
                        DeviceConnectionRoute(deviceId: device.id)
                            .push<void>(context),
                  ),
                ],
              ),
              SectionTitle(context.l10n.devicesFeatureChecks),
              DeviceFunctionChecks(device: current, refreshKey: revision.value),
            ];
            return SingleChildScrollView(
              padding:
                  const EdgeInsets.symmetric(
                    horizontal: DesignTokens.componentPagePadding,
                  ) +
                  PageChromePadding.of(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [...details, ...actions],
              ),
            );
          },
        ),
      ),
    );
  }
}

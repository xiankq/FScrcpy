import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/locale.dart';
import 'package:scrcpy_connect/widgets/buttons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/core/devices/device_list_notifier.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/devices/device_capabilities_provider.dart';
import 'package:scrcpy_connect/core/settings/settings_capabilities_provider.dart';
import 'package:scrcpy_connect/core/settings/models/preferences.dart';
import 'package:scrcpy_connect/core/settings/preferences_notifier.dart';
import 'package:scrcpy_connect/router/app_router.dart';
import 'package:scrcpy_connect/router/navigation.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/widgets/action_row.dart';
import 'package:scrcpy_connect/widgets/device_labels.dart';
import 'package:scrcpy_connect/widgets/devices/device_access.dart';
import 'package:scrcpy_connect/widgets/dialogs.dart';
import 'package:scrcpy_connect/widgets/devices/device_status.dart';
import 'package:scrcpy_connect/widgets/grouped_list.dart';
import 'package:scrcpy_connect/widgets/list_icon_badge.dart';
import 'package:scrcpy_connect/widgets/page_frame.dart';

class DeviceManagementPage extends ConsumerWidget {
  const DeviceManagementPage({super.key, required this.device});

  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current =
        ref.watch(
          deviceListProvider.select((state) => state.device(device.id)),
        ) ??
        device;
    final id = current.id;
    final online = current.status == DeviceConnectionStatus.connected;
    final canStop = hasDeviceConnectionIntent(current);
    final settingsOwner = ref.watch(settingsManagementProvider);
    final preferences =
        ref.watch(
          preferencesProvider.select(
            (state) => state.values.deviceSettings[id],
          ),
        ) ??
        const DevicePreferences();
    Future<void> saveClipboard(bool next) async {
      try {
        if (next &&
            !await confirm(
              context,
              context.l10n.devicesClipboardSyncConfirmTitle,
              context.l10n.devicesClipboardSyncConfirmMessage,
              action: context.l10n.devicesClipboardSyncConfirmAction,
            )) {
          return;
        }
        if (!context.mounted ||
            !identical(ref.read(settingsManagementProvider), settingsOwner)) {
          return;
        }
        await ref
            .read(preferencesProvider.notifier)
            .updateDevice(id, DevicePreferences(clipboardSync: next));
      } catch (error) {
        if (context.mounted) {
          feedback(
            context,
            failureMessage(
              error,
              fallback: context.l10n.devicesClipboardSyncFailed,
            ),
          );
        }
      }
    }

    // 设备管理（Ardot H12 2:553）：设备信息与诊断、画面与剪贴板、危险动作三组，组间 24。
    return PageFrame(
      title: context.l10n.devicesManagement,
      child: GroupedListView(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        children: [
          SettingsGroup(
            children: [
              ActionRow(
                icon: LucideIcons.pencil,
                color: FunctionTone.device,
                title: context.l10n.devicesName,
                value: deviceName(current),
                onTap: () async {
                  final management = ref.read(deviceManagementProvider);
                  final name = await askText(
                    context,
                    title: context.l10n.devicesName,
                    initial: deviceName(current),
                    label: context.l10n.devicesRenameHint,
                  );
                  if (name == null ||
                      !context.mounted ||
                      !identical(
                        management,
                        ref.read(deviceManagementProvider),
                      )) {
                    return;
                  }
                  try {
                    await management.renameDevice(id, name);
                  } catch (error) {
                    if (context.mounted) {
                      feedback(
                        context,
                        failureMessage(
                          error,
                          fallback: context.l10n.devicesRenameFailed,
                        ),
                      );
                    }
                  }
                  if (context.mounted &&
                      identical(
                        management,
                        ref.read(deviceManagementProvider),
                      )) {
                    await ref.read(deviceListProvider.notifier).refresh();
                  }
                },
              ),
              ActionRow(
                icon: LucideIcons.link,
                color: FunctionTone.connection,
                title: context.l10n.devicesConnectionSettings,
                value: current.transport == null
                    ? null
                    : deviceTransportLabel(current),
                onTap: () =>
                    DeviceConnectionRoute(deviceId: id).push<void>(context),
              ),
              ActionRow(
                icon: LucideIcons.gauge,
                title: context.l10n.devicesConnectionDiagnostics,
                onTap: () => DiagnosticsRoute(deviceId: id).push<void>(context),
              ),
            ],
          ),
          const SizedBox(height: DesignTokens.componentListSectionGap),
          SettingsGroup(
            children: [
              ActionRow(
                icon: LucideIcons.monitor,
                color: FunctionTone.media,
                title: context.l10n.devicesDisplayAndControl,
                onTap: () => QualityRoute(deviceId: id).push<void>(context),
              ),
              ConnectSwitchRow(
                title: Text(context.l10n.devicesClipboardSync),
                subtitle: Text(context.l10n.devicesClipboardSyncSubtitle),
                icon: LucideIcons.clipboard,
                iconColor: FunctionTone.transfer,
                value: preferences.clipboardSync ?? false,
                onChanged: saveClipboard,
              ),
            ],
          ),
          const SizedBox(height: DesignTokens.componentListSectionGap),
          // 危险动作：页面上的通栏胶囊，图形在前、文字居中（design.md「按钮」）。
          AppButton(
            role: AppButtonRole.destructiveOnPage,
            expand: true,
            icon: LucideIcons.unplug,
            label: online
                ? context.l10n.devicesDisconnectDevice
                : context.l10n.devicesStopConnectionAction,
            onPressed: !canStop
                ? null
                : () => stopDeviceConnection(context, ref, current),
          ),
          const SizedBox(height: DesignTokens.spacingMd),
          AppButton(
            role: AppButtonRole.destructiveOnPage,
            expand: true,
            icon: AppIcons.delete,
            label: context.l10n.devicesRemoveAction,
            onPressed: () async {
              if (await removeSavedDevice(context, ref, current) &&
                  context.mounted) {
                goDevices(context);
              }
            },
          ),
        ],
      ),
    );
  }
}

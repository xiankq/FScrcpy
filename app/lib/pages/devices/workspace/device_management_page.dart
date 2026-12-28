import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/settings_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/action_row.dart';
import 'package:fscrcpy/pages/devices/workspace/widgets/control_settings_section.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/devices/device_access.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/devices/device_status.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_frame.dart';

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
              (l10n) => l10n.devicesClipboardSyncConfirmTitle,
              (l10n) => l10n.devicesClipboardSyncConfirmMessage,
              action: (l10n) => l10n.devicesClipboardSyncConfirmAction,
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

    return PageFrame(
      title: context.l10n.devicesManagement,
      subtitle: deviceName(current),
      child: GroupedListView(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        children: [
          SettingsGroup(
            children: [
              ActionRow(
                icon: LucideIcons.pencil,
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
                icon: LucideIcons.info,
                title: context.l10n.devicesDetailsTitle,
                onTap: () =>
                    DeviceDetailsRoute(deviceId: id).push<void>(context),
              ),
              ActionRow(
                icon: AppIcons.calls,
                title: context.l10n.devicesFeatureCalls,
                onTap: online
                    ? () => CallsRoute(deviceId: id).push<void>(context)
                    : () => offerDeviceConnection(context, ref, current),
              ),
              ActionRow(
                icon: LucideIcons.link,
                title: context.l10n.devicesConnectionSettings,
                value: current.transport == null
                    ? null
                    : deviceTransportLabel(current),
                onTap: () =>
                    DeviceConnectionRoute(deviceId: id).push<void>(context),
              ),
              ActionRow(
                icon: LucideIcons.activity,
                title: context.l10n.pagesActivitiesTitle,
                onTap: () =>
                    DeviceActivitiesRoute(deviceId: id).push<void>(context),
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
              ConnectSwitchRow(
                title: Text(context.l10n.devicesClipboardSync),
                icon: LucideIcons.clipboard,
                value: preferences.clipboardSync ?? false,
                onChanged: saveClipboard,
              ),
            ],
          ),
          ControlSettingsSection(device: current),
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

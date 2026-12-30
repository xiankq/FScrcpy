import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/devices/device_capabilities_provider.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/action_row.dart';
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
                icon: LucideIcons.monitor,
                color: FunctionTone.device,
                title: context.l10n.controlSettingsTitle,
                onTap: () => QualityRoute(deviceId: id).push<void>(context),
              ),
              ActionRow(
                icon: LucideIcons.activity,
                color: FunctionTone.archive,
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
          AppButton(
            role: AppButtonRole.secondaryOnPage,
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

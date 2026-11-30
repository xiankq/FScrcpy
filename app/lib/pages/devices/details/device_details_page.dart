import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/styles/locale.dart';
import 'package:scrcpy_connect/core/devices/device_inspection.dart';
import 'package:scrcpy_connect/core/devices/device_list_notifier.dart';
import 'package:scrcpy_connect/core/devices/device_query_provider.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/widgets/async_content.dart';
import 'package:scrcpy_connect/widgets/device_labels.dart';
import 'package:scrcpy_connect/widgets/devices/device_status.dart';
import 'package:scrcpy_connect/widgets/glass/glass_overlays.dart';
import 'package:scrcpy_connect/widgets/grouped_list.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/list_row.dart';
import 'package:scrcpy_connect/widgets/loading_skeleton.dart';
import 'package:scrcpy_connect/widgets/page_frame.dart';
import 'package:scrcpy_connect/widgets/section_title.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';

/// 读取中行尾值占位宽度（约为常见值的宽度）。
const _valuePlaceholderWidth = 96.0;

/// 读取值最多占行宽的比例；值完整换行显示，不截断。
const _valueMaxWidthFactor = .5;

class DeviceDetailsPage extends ConsumerWidget {
  const DeviceDetailsPage({super.key, required this.device});
  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentDevice =
        ref.watch(
          deviceListProvider.select(
            (state) => state.devices
                .where((entry) => entry.id == device.id)
                .firstOrNull,
          ),
        ) ??
        device.copyWith(
          status: DeviceConnectionStatus.offline,
          connectionId: null,
        );
    final connectionId =
        currentDevice.status == DeviceConnectionStatus.connected
        ? (currentDevice.connectionId ?? '')
        : '';
    final provider = deviceDetailsProvider(
      device.id,
      connectionId: connectionId.isEmpty ? null : connectionId,
    );
    final query = ref.watch(provider);
    void refresh() => ref.invalidate(provider);
    final zeroFraction = RegExp(r'\.0$');
    final unavailable = context.l10n.devicesValueUnavailable;
    String shown(Object? input, [String unit = '']) {
      final text = input?.toString();
      if (text == null || text.isEmpty) return unavailable;
      final value = input is double
          ? text.replaceFirst(zeroFraction, '')
          : text;
      return '$value$unit';
    }

    String binary(bool? input, String yes, String no) => input == null
        ? unavailable
        : input
        ? yes
        : no;
    String bytes(int? input) {
      if (input == null || input < 0) return unavailable;
      const megabyte = 1024 * 1024;
      const gigabyte = 1024 * megabyte;
      if (input < gigabyte) {
        return '${(input / megabyte).toStringAsFixed(0)} MB';
      }
      final value = (input / gigabyte).toStringAsFixed(1);
      return '${value.replaceFirst(zeroFraction, '')} GB';
    }

    Widget buildDetails(
      BuildContext context,
      DeviceReading<DeviceDetails>? reading,
    ) {
      final loading = reading == null;
      final data = reading?.value ?? const DeviceDetails();
      final system = data.system;
      final battery = data.battery;
      final display = data.display;
      final network = data.network;
      final transport = loading ? currentDevice.transport : network.transport;
      final memory = data.memory;
      final storage = data.storage;
      final failures = data.failures;
      final stamp = reading?.observedAt;
      final updated = stamp == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch(stamp * 1000).toLocal();
      final groups = <(DeviceDetailSection, String, List<(String, String)>)>[
        (
          DeviceDetailSection.system,
          context.l10n.devicesDetailSystem,
          [
            (context.l10n.devicesDetailModel, shown(system.model)),
            (
              context.l10n.devicesDetailBrandProduct,
              '${shown(system.brand)} / ${shown(system.product)}',
            ),
            (context.l10n.devicesDetailHardware, shown(system.hardware)),
            (
              'Android / API',
              '${shown(system.androidVersion)} / ${shown(system.apiLevel)}',
            ),
            (
              context.l10n.devicesDetailSecurityPatch,
              shown(system.securityPatch),
            ),
            (context.l10n.devicesDetailAbi, shown(system.abi)),
            (context.l10n.devicesDetailBuild, shown(system.build)),
            (context.l10n.devicesDetailSerial, shown(system.serial)),
          ],
        ),
        (
          DeviceDetailSection.battery,
          context.l10n.devicesDetailBattery,
          [
            (context.l10n.devicesDetailBatteryLevel, shown(battery.level, '%')),
            (
              context.l10n.devicesDetailChargingStatus,
              deviceBatteryStatusLabel(battery.status) ?? unavailable,
            ),
            (
              context.l10n.devicesDetailBatteryHealth,
              switch (battery.health) {
                2 => context.l10n.devicesBatteryHealthGood,
                3 => context.l10n.devicesBatteryHealthOverheat,
                4 => context.l10n.devicesBatteryHealthDead,
                5 => context.l10n.devicesBatteryHealthOverVoltage,
                6 => context.l10n.devicesBatteryHealthFailure,
                7 => context.l10n.devicesBatteryHealthCold,
                _ => unavailable,
              },
            ),
            (
              context.l10n.devicesDetailTemperature,
              shown(battery.temperatureC, ' °C'),
            ),
            (
              context.l10n.devicesDetailVoltage,
              shown(battery.voltageMv, ' mV'),
            ),
            (
              context.l10n.devicesDetailPhysicalScreen,
              binary(
                display.screen.screenOn,
                context.l10n.devicesScreenOn,
                context.l10n.devicesScreenOff,
              ),
            ),
            (
              context.l10n.devicesDetailLockState,
              binary(
                display.screen.locked,
                context.l10n.devicesLocked,
                context.l10n.devicesUnlocked,
              ),
            ),
          ],
        ),
        (
          DeviceDetailSection.display,
          context.l10n.devicesDetailDisplay,
          [
            (
              context.l10n.devicesDetailResolution,
              display.width == null || display.height == null
                  ? unavailable
                  : '${display.width} × ${display.height} px',
            ),
            (
              context.l10n.devicesDetailDensity,
              shown(display.densityDpi, ' dpi'),
            ),
            (
              context.l10n.devicesDetailRefreshRate,
              shown(display.refreshRate, ' Hz'),
            ),
          ],
        ),
        (
          DeviceDetailSection.network,
          context.l10n.devicesDetailNetwork,
          [
            (
              context.l10n.devicesDetailCurrentConnection,
              deviceTransportLabel(currentDevice),
            ),
            (
              context.l10n.devicesDetailAddress,
              transport == DeviceTransport.usb ? 'USB' : shown(network.address),
            ),
            if (transport != DeviceTransport.usb)
              (context.l10n.devicesDetailPort, shown(network.port)),
            for (final entry in network.addresses)
              (entry.interface, shown(entry.address)),
          ],
        ),
        (
          DeviceDetailSection.memory,
          context.l10n.devicesDetailMemory,
          [
            (
              context.l10n.devicesDetailRam,
              context.l10n.devicesDetailCapacity(
                bytes(memory.totalBytes),
                bytes(memory.availableBytes),
              ),
            ),
            (
              context.l10n.devicesDetailSharedStorage,
              context.l10n.devicesDetailCapacity(
                bytes(storage.totalBytes),
                bytes(storage.availableBytes),
              ),
            ),
            (
              context.l10n.devicesDetailCpuCores,
              shown(data.cpuCores, context.l10n.devicesDetailCoresUnit),
            ),
          ],
        ),
      ];
      final timestamp = updated?.toString().split('.').first;
      // 设备详情（Ardot H13 2:615）：每组一个组头加分组卡片，行尾为读取值。
      final sections = <Widget>[
        for (final (index, (section, title, fields)) in groups.indexed) ...[
          SectionTitle(title, first: index == 0),
          SettingsGroup(
            children: [
              for (final (label, value) in fields)
                _DetailRow(label: label, value: loading ? null : value),
            ],
          ),
          if (failures[section] case final failure?)
            StateNote(
              failureCodeMessage(
                failure.code,
                fallback: context.l10n.devicesDetailSectionFailed,
              ),
            ),
          if (section == DeviceDetailSection.memory &&
              failures[DeviceDetailSection.storage] != null)
            StateNote(context.l10n.devicesDetailStorageUnavailable),
          if (section == DeviceDetailSection.battery &&
              failures[DeviceDetailSection.power] != null)
            StateNote(context.l10n.devicesDetailScreenStateUnavailable),
        ],
      ];
      return GroupedListView(
        padding: const EdgeInsets.symmetric(
          horizontal: DesignTokens.componentPagePadding,
        ),
        children: [
          if (loading)
            LoadingSkeleton(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: sections,
              ),
            )
          else ...[
            if (reading.stale)
              StateNote(
                timestamp == null
                    ? context.l10n.devicesDetailStale
                    : context.l10n.devicesDetailStaleWithTime(timestamp),
              ),
            ...sections,
            if (!reading.stale && timestamp != null)
              StateNote(context.l10n.devicesDetailUpdatedAt(timestamp)),
          ],
        ],
      );
    }

    return PageFrame(
      title: context.l10n.devicesDetailsTitle,
      actions: [
        GlassActionIcon(
          tooltip: context.l10n.devicesRefresh,
          onPressed: refresh,
          icon: const Icon(AppIcons.refresh),
        ),
      ],
      child: AsyncContent<DeviceReading<DeviceDetails>>(
        loading: query.isLoading,
        data: query.value,
        error: query.isLoading ? null : query.error,
        onRefresh: refresh,
        emptyTitle: context.l10n.devicesDetailsEmpty,
        loadingPlaceholder: Builder(
          builder: (context) => buildDetails(context, null),
        ),
        builder: buildDetails,
      ),
    );
  }
}

/// 读取值行：标题为字段名，行尾为 `subheadline` + `text-secondary` 的读取值，
/// 长值在行尾完整换行（共用行尾值最多两行，这里需要完整可读）；[value] 为空时显示占位。
class _DetailRow extends StatelessWidget implements GroupedRow {
  const _DetailRow({required this.label, required this.value});
  final String label;
  final String? value;

  @override
  double get separatorIndent => listRowSeparatorIndent(null);

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => AppListRow(
      // 值放在标题行内而不是行尾槽：行尾槽限高，长值需要完整换行。
      title: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(child: Text(label)),
          const SizedBox(width: DesignTokens.componentListRowGap),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: constraints.maxWidth * _valueMaxWidthFactor,
            ),
            child: switch (value) {
              final value? => Text(
                value,
                textAlign: TextAlign.end,
                style: AppTypography.of(context).subheadline
                    .copyWith(color: AppColors.of(context).textSecondary),
              ),
              null => const SizedBox(
                width: _valuePlaceholderWidth,
                child: SkeletonLine(
                  fraction: .64,
                  alignment: AlignmentDirectional.centerEnd,
                ),
              ),
            },
          ),
        ],
      ),
    ),
  );
}

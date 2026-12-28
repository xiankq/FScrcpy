import 'dart:async';

import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/pages/files/file_actions.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/router/remote_windows.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/file_drop.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';
import 'package:fscrcpy/widgets/devices/device_access.dart';
import 'package:fscrcpy/widgets/devices/device_identity.dart';
import 'package:fscrcpy/widgets/devices/device_status.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';

/// 设备名旁至少要留的宽度（按文字缩放折算）。
const _minTitleWidth = 96.0;

/// 行内除设备名和按钮文字外的固定宽度：行左右内边距、设备块、设备块与名称的间距、
/// 名称与按钮的间距、按钮左右内边距（与 [AppListRow] 和 [AppButtonSize.section] 一致）。
const _rowChromeWidth =
    2 * DesignTokens.componentListRowPadding +
    DesignTokens.componentDeviceTileSize +
    2 * deviceRowGap +
    2 * DesignTokens.componentChipPadding;

/// 单行设备除名称、说明和按钮文字外的宽度，另留一点余量给字形取整。
const _restRowChromeWidth =
    2 * DesignTokens.componentListRowPadding +
    2 * DesignTokens.componentListRowGap +
    2 * DesignTokens.componentChipPadding +
    DesignTokens.spacingLg;

double _textWidth(
  BuildContext context,
  String text,
  TextStyle style,
  TextScaler scaler,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textScaler: scaler,
    textDirection: Directionality.of(context),
    maxLines: 1,
  )..layout();
  final width = painter.width;
  painter.dispose();
  return width;
}

/// 用户没有要求连接、也没有在连接的设备；列表里收成单行，排在后面。
bool deviceAtRest(DeviceSnapshot device) =>
    device.status == .offline && !hasDeviceConnectionIntent(device);

/// 设备列表行（Ardot 列表行「前导=设备 · 按钮」37:841）：52 点设备块、设备名、
/// 状态 · 连接方式，行尾为区块尺寸次要按钮。放在设备分组卡片内，分屏选中时铺 `primary-container`。
class DeviceCard extends HookConsumerWidget implements GroupedRow {
  const DeviceCard({
    super.key,
    required this.device,
    this.compact = false,
    this.selected = false,
    this.onOpen,
  });
  final DeviceSnapshot device;
  final bool compact;
  final bool selected;
  final VoidCallback? onOpen;

  @override
  double get separatorIndent => deviceAtRest(device)
      ? DesignTokens.componentListRowPadding
      : deviceRowSeparatorIndent;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = useState(false);
    final starting = useState(false);
    final current = ref.read(deviceListProvider.notifier).current(device);
    final connected = current.status == .connected;
    final inProgress = deviceConnectionInProgress(current);
    final waiting =
        current.status == .offline && hasDeviceConnectionIntent(current);
    final canStop = hasDeviceConnectionIntent(current);
    Future<void> run(Future<void> Function() action) async {
      if (pending.value) return;
      pending.value = true;
      try {
        await action();
      } finally {
        if (context.mounted) pending.value = false;
      }
    }

    Future<void> connect() async {
      if (pending.value || starting.value) return;
      starting.value = true;
      try {
        await startDeviceConnection(context, ref, current);
      } finally {
        if (context.mounted) starting.value = false;
      }
    }

    // 停止或断开要等旧连接收尾（断网时可能要十几秒）；按钮改为「正在停止/断开…」，不只是变灰。
    final stopping = useState<bool?>(null);
    void stop() => run(() async {
      try {
        await stopDeviceConnection(
          context,
          ref,
          current,
          onConfirmed: () {
            if (context.mounted) stopping.value = connected;
          },
        );
      } finally {
        if (context.mounted) stopping.value = null;
      }
    });
    void configure() =>
        DeviceConnectionRoute(deviceId: device.id).push<void>(context);
    void remove() => run(() async {
      await removeSavedDevice(context, ref, current);
    });
    final colors = AppColors.of(context);
    final removeLabel = context.l10n.devicesRemoveThisDevice;
    final actions = [
      (
        connected
            ? context.l10n.devicesDisconnectAction
            : waiting
            ? context.l10n.devicesStopReconnect
            : inProgress
            ? context.l10n.devicesCancelConnection
            : canStop
            ? context.l10n.devicesStopConnectionAction
            : context.l10n.devicesStartConnection,
        canStop ? LucideIcons.unplug : LucideIcons.plug,
        canStop ? stop : connect,
      ),
      (
        context.l10n.devicesConnectionSettings,
        AppIcons.deviceManagement,
        configure,
      ),
      (removeLabel, AppIcons.delete, remove),
    ];

    Future<void> openMenu([Offset? position]) async {
      if (pending.value) return;
      final box = context.findRenderObject()! as RenderBox;
      await showGlassActionMenu(
        context: context,
        targetRect: position == null
            ? box.localToGlobal(Offset.zero) & box.size
            : position & Size.zero,
        actions: (_) => [
          for (final (label, icon, action) in actions)
            GlassMenuAction(
              label: label,
              icon: Icon(icon),
              destructive: label == removeLabel,
              onPressed: () {
                if (context.mounted) action();
              },
            ),
        ],
      );
    }

    final status = switch (current.status) {
      .failed => context.l10n.devicesConnectionFailed,
      _ => deviceStatusText(current),
    };
    String? detail;
    if (current.lastSeen case final last?
        when current.status == .offline && last > 0) {
      final date = DateTime.fromMillisecondsSinceEpoch(last * 1000);
      final today = DateUtils.dateOnly(DateTime.now());
      final day = DateUtils.dateOnly(date);
      final time = MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(date),
        alwaysUse24HourFormat: true,
      );
      detail = day == today
          ? context.l10n.devicesLastSeenToday(time)
          : day == DateTime(today.year, today.month, today.day - 1)
          ? context.l10n.devicesLastSeenYesterday(time)
          : formatMonthDayTime(date);
    } else if (current.transport != null) {
      detail = deviceTransportLabel(current);
    }
    final identity = DeviceIdentity(device: current, compact: compact);
    final endpoint = current.transport == .usb
        ? null
        : deviceEndpointLabel(current);
    final note = detail == null ? status : '$status · $detail';
    final name = deviceName(current);
    final actionLabel = switch (current.status) {
      _ when stopping.value == true => context.l10n.devicesDisconnecting,
      _ when stopping.value == false => context.l10n.devicesStopping,
      .connected =>
        RemoteWindows.hasTarget(context, current.id)
            ? context.l10n.devicesResumeScreen
            : context.l10n.devicesOpenScreen,
      _ when starting.value && !inProgress => context.l10n.devicesConnecting,
      .failed => context.l10n.devicesRetry,
      .unauthorized => context.l10n.devicesReauthorizeAction,
      _ when waiting => context.l10n.devicesStopReconnect,
      _ when inProgress => context.l10n.devicesCancelConnection,
      _ => context.l10n.devicesConnect,
    };
    final action = AppButton(
      size: AppButtonSize.section,
      onPressed: pending.value || starting.value && !inProgress
          ? null
          : connected
          ? () => openRemoteRoute(context, deviceId: device.id)
          : inProgress || waiting
          ? stop
          : connect,
      label: actionLabel,
    );

    // 没连上的设备只占一行，把位置留给正在用的。
    if (deviceAtRest(current) && !starting.value && !pending.value) {
      return Semantics(
        selected: selected,
        customSemanticsActions: {
          CustomSemanticsAction(label: context.l10n.devicesActionsSemantics):
              openMenu,
        },
        child: GestureDetector(
          onSecondaryTapUp: (details) => openMenu(details.globalPosition),
          child: Material(
            color: selected
                ? colors.primaryContainer
                : colors.card.withAlpha(0),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // 设备名放得下才在同一行右侧写说明，否则说明移到名称下面。
                final value = (current.lastSeen ?? 0) > 0 && detail != null
                    ? '$status · $detail'
                    : status;
                final scaler = MediaQuery.textScalerOf(context);
                final type = AppTypography.of(context);
                final inline =
                    _textWidth(context, name, type.body, scaler) +
                        _textWidth(context, value, type.subheadline, scaler) +
                        _textWidth(context, actionLabel, type.label, scaler) <=
                    constraints.maxWidth - _restRowChromeWidth;
                return AppListRow(
                  selected: selected,
                  title: Text(name),
                  titleMaxLines: inline ? 1 : 2,
                  value: inline ? value : null,
                  subtitleMaxLines: null,
                  subtitle: inline ? null : Text(value),
                  trailing: action,
                  onTap:
                      onOpen ??
                      () =>
                          WorkspaceRoute(deviceId: device.id)
                              .push<void>(context),
                  onLongPress: openMenu,
                );
              },
            ),
          ),
        ),
      );
    }

    return FileDropRegion(
      label: context.l10n.filesDropToDownloads(name),
      onDrop: connected
          ? (paths) => unawaited(sendPaths(context, ref, current, paths))
          : null,
      child: Semantics(
        selected: selected,
        customSemanticsActions: {
          CustomSemanticsAction(label: context.l10n.devicesActionsSemantics):
              openMenu,
        },
        child: GestureDetector(
          onSecondaryTapUp: (details) => openMenu(details.globalPosition),
          child: Material(
            color: selected
                ? colors.primaryContainer
                : colors.card.withAlpha(0),
            child: LayoutBuilder(
              builder: (context, constraints) {
                // 按钮放在行尾时设备名剩下的宽度；放不下名称里最长的一段或低于下限时，
                // 按钮改到副标题下方，免得设备名被拆成逐字换行（英文按钮文字更长）。
                final scaler = MediaQuery.textScalerOf(context);
                final type = AppTypography.of(context);
                final titleWidth =
                    constraints.maxWidth -
                    _rowChromeWidth -
                    _textWidth(context, actionLabel, type.label, scaler);
                final longestWord = longestWordWidth(context, name, type.body);
                final addressWidth =
                    endpoint == null || !note.contains(endpoint)
                    ? 0.0
                    : _textWidth(context, endpoint, type.subheadline, scaler);
                final stacked =
                    titleWidth < scaler.scale(_minTitleWidth) ||
                    titleWidth < longestWord ||
                    titleWidth < addressWidth * singleLineComfortScale ||
                    titleWidth <
                        longestWordWidth(
                          context,
                          endpoint == null
                              ? note
                              : note.replaceFirst(endpoint, ''),
                          type.subheadline,
                        );
                // 优先把整个地址移到下一行。按钮移开仍放不下时允许地址换行，保留端口。
                final stackedWidth =
                    constraints.maxWidth -
                    2 * DesignTokens.componentListRowPadding -
                    DesignTokens.componentDeviceTileSize -
                    deviceRowGap;
                final subtitle = stacked && addressWidth > stackedWidth
                    ? Text(note)
                    : Text.rich(textKeepingToken(note, endpoint));
                return AppListRow(
                  selected: selected,
                  leading: identity,
                  title: Text(name),
                  titleMaxLines: 2,
                  subtitleMaxLines: null,
                  subtitle: stacked
                      ? Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            subtitle,
                            const SizedBox(height: DesignTokens.spacingXs),
                            action,
                          ],
                        )
                      : subtitle,
                  trailing: stacked ? null : action,
                  onTap:
                      onOpen ??
                      () =>
                          WorkspaceRoute(deviceId: device.id)
                              .push<void>(context),
                  onLongPress: openMenu,
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

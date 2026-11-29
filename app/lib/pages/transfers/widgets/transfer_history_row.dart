import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scrcpy_connect/core/files/file_transfers.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrcpy_connect/core/files/file_capabilities_provider.dart';
import 'package:scrcpy_connect/core/devices/device_list_notifier.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/widgets/content.dart';
import 'package:scrcpy_connect/widgets/device_labels.dart';
import 'package:scrcpy_connect/widgets/dialogs.dart';
import 'package:scrcpy_connect/widgets/file_transfer_labels.dart';
import 'package:scrcpy_connect/widgets/glass/glass_menu.dart';
import 'package:scrcpy_connect/widgets/status_tag.dart';
import 'package:scrcpy_connect/utils/formatters.dart';

import 'transfer_progress.dart';
import 'transfer_task_card.dart';

import '../models/transfer_history_entry.dart';

import 'package:scrcpy_connect/styles/locale.dart';

bool transferHistoryActive(FileTransferSnapshot row) =>
    row.canCancel || row.status.isActive;

bool transferHistoryFinished(TransferHistoryEntry row) =>
    !transferHistoryActive(row.task) &&
    row.members.every(
      (task) =>
          !transferHistoryActive(task) &&
          !task.cleanupPending &&
          task.errorCode != 'result_unknown' &&
          task.status != .unknown &&
          task.status != .paused,
    );

class TransferHistoryRow extends HookConsumerWidget {
  const TransferHistoryRow({
    super.key,
    required this.row,
    required this.refresh,
    required this.onOpen,
    this.selected = false,
  });
  final TransferHistoryEntry row;
  final VoidCallback refresh;
  final VoidCallback onOpen;
  final bool selected;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final task = row.task;
    final transfers = ref.watch(fileTransfersProvider);
    final target = switch (row.batchId) {
      final id? => FileTransferTarget.batch(id),
      null => FileTransferTarget.task(task.id),
    };
    final busy = useValueNotifier(false, [transfers, target]);
    useValueListenable(busy);
    final currentBusy = useRef(busy)..value = busy;
    bool ownsScope() =>
        context.mounted &&
        identical(currentBusy.value, busy) &&
        identical(ref.read(fileTransfersProvider), transfers);
    final active = transferHistoryActive(task);
    final total = task.totalBytes ?? task.total ?? 0;
    final completed = task.completedBytes ?? task.transferred;
    final progress = transferProgressValue(completed, total);
    final devices = ref
        .watch(deviceListProvider)
        .devices
        .where((d) => d.id == task.deviceId);
    final name = devices.isEmpty
        ? (task.deviceName ?? context.l10n.transfersDeviceFallback)
        : deviceName(devices.first);
    final direction = transferListDirection(task, name);

    Future<void> remove() async {
      if (busy.value) return;
      final unsaved =
          task.direction == .pull && task.destinationScope == .privateCache;
      if (!await confirm(
            context,
            active
                ? context.l10n.transfersStopRemoveTitle
                : context.l10n.transfersRemoveTitle,
            switch ((active, unsaved)) {
              (true, true) => context.l10n.transfersStopRemoveMessageUnsaved,
              (true, false) => context.l10n.transfersStopRemoveMessage,
              (false, true) => context.l10n.transfersRemoveMessageUnsaved,
              (false, false) => context.l10n.transfersRemoveMessage,
            },
            action: active
                ? context.l10n.transfersStopRemove
                : context.l10n.transfersRemove,
            danger: true,
          ) ||
          (!context.mounted || !ownsScope())) {
        return;
      }
      busy.value = true;
      try {
        if (active) {
          await transfers.cancelTransfer(target);
          var stopped = false;
          for (var check = 0; check < 60 && ownsScope(); check++) {
            final data = await transfers.readTransfers();
            if (!ownsScope()) return;
            final selected = data.transfers.where(
              (task) => switch (target) {
                FileTransferBatchTarget(:final id) => task.batchId == id,
                FileTransferTaskTarget(:final id) => task.id == id,
              },
            );
            if (selected.every((t) => !transferHistoryActive(t))) {
              stopped = true;
              break;
            }
            await Future<void>.delayed(const Duration(milliseconds: 250));
          }
          if ((!context.mounted || !ownsScope())) return;
          if (!stopped) {
            feedback(context, context.l10n.transfersStoppingThenRemove);
            return;
          }
        }
        await transfers.removeTransfer(target);
        if (context.mounted && ownsScope()) refresh();
      } catch (error) {
        if (context.mounted && ownsScope()) {
          feedback(
            context,
            failureMessage(error, fallback: context.l10n.transfersUpdateFailed),
          );
        }
      } finally {
        if (context.mounted && ownsScope()) busy.value = false;
      }
    }

    final group = task.kind == .directory || row.members.length > 1;
    final progressVisible =
        task.status == .running || task.status == .finalizing;
    final terminal = transferHistoryFinished(row);
    final issue = transferStatusHasIssue(task.status);
    final stage = busy.value
        ? context.l10n.transfersStopping
        : task.errorCode == 'result_unknown' || task.cleanupPending
        ? context.l10n.transfersResultUnknown
        : task.status == .conflict
        ? context.l10n.transfersPending
        : statusText(task.status.name);
    final tone = issue
        ? StatusTagTone.error
        : task.status == .conflict ||
              task.errorCode == 'result_unknown' ||
              task.cleanupPending
        ? StatusTagTone.warning
        : task.status == .completed || task.status == .completedWithSkips
        ? StatusTagTone.success
        : StatusTagTone.neutral;
    final amount = terminal
        ? transferResultSize(task)
        : total > 0
        ? '${bytes(completed)} / ${bytes(total)}'
        : completed > 0
        ? bytes(completed)
        : '';
    final ended = terminal && task.endedAt != null
        ? DateTime.fromMillisecondsSinceEpoch(task.endedAt! * 1000)
        : null;
    final localizations = MaterialLocalizations.of(context);
    final showPercent = progressVisible && progress != null && !busy.value;
    return TransferTaskCard(
      selected: selected,
      onTap: onOpen,
      thumbnail: TransferThumbnail(task: task, group: group),
      title: task.name,
      direction: task.direction == .push
          ? context.l10n.transfersDirectionSend(direction)
          : context.l10n.transfersDirectionRetrieve(direction),
      status: showPercent
          ? TransferPercent(progress)
          : StatusTag(stage, tone: tone),
      showProgress: progressVisible,
      progress: progress,
      detail: task.status == .conflict
          ? (task.direction == .push
                ? context.l10n.transfersConflictOnPhone
                : context.l10n.transfersConflictLocal)
          : issue
          ? transferStatusDescription(task)
          : amount,
      detailIssue: issue,
      time: ended == null
          ? null
          : '${ended.month}/${ended.day} ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(ended), alwaysUse24HourFormat: true)}',
      trailing: busy.value
          ? const SizedBox.square(
              dimension: DesignTokens.componentBarButtonSize,
              child: ContentLoadingIndicator(
                size: DesignTokens.componentChevronSize,
              ),
            )
          : GlassMenuButton(
              icon: const Icon(AppIcons.more),
              tooltip: context.l10n.transfersActions,
              actions: [
                GlassMenuAction(
                  label: context.l10n.transfersViewDetails,
                  icon: const Icon(LucideIcons.info),
                  onPressed: onOpen,
                ),
                GlassMenuAction(
                  label: active
                      ? context.l10n.transfersStopRemoveEllipsis
                      : context.l10n.transfersRemove,
                  icon: const Icon(AppIcons.delete),
                  destructive: true,
                  onPressed: remove,
                ),
              ],
            ),
    );
  }
}

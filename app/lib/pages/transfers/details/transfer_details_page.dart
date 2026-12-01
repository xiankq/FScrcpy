import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart' as p;
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/widgets/single_line_text.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/transfer_query_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/hooks/use_transfer_cache_lease.dart';
import 'package:fscrcpy/pages/transfers/details/widgets/conflict_panel.dart';
import 'package:fscrcpy/pages/transfers/details/widgets/transfer_export_actions.dart';
import 'package:fscrcpy/pages/transfers/details/widgets/transfer_result_row.dart';
import 'package:fscrcpy/pages/transfers/widgets/transfer_progress.dart';
import 'package:fscrcpy/widgets/grouped_list_segment.dart';
import 'package:fscrcpy/pages/transfers/widgets/transfer_task_card.dart';
import 'package:fscrcpy/pages/files/widgets/file_kind_style.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/async_content.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/glass/glass_overlays.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/status_tag.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/file_transfer_labels.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/styles/locale.dart';

class TransferDetailsPage extends HookConsumerWidget {
  const TransferDetailsPage({
    super.key,
    required this.task,
    this.pane = false,
    this.onBack,
  });
  final bool pane;
  final VoidCallback? onBack;
  final FileTransferSnapshot task;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 传输记录只显示自己那台设备的名称。
    final devices = [
      ?ref.watch(
        deviceListProvider.select((state) => state.device(task.deviceId)),
      ),
    ];
    final provider = transferDetailsProvider(task.id);
    final query = ref.watch(provider);
    final source = ref.watch(fileTransfersProvider);
    Future<void> refresh() => ref
        .refresh(provider.future)
        .then<void>((_) {}, onError: (Object _, StackTrace _) {});
    final shown = query.value ?? task;
    final standaloneConflict =
        shown.status == .conflict &&
        (shown.itemCount <= 1 || (shown.parentId ?? '').isNotEmpty);
    final settled = !query.isLoading && !query.hasError && query.hasValue;

    /// 停止与重新传输在页面底部，只依赖当前记录。
    Widget? bottomAction(FileTransferSnapshot data) {
      final current = transferView(devices, data);
      final batch = current.itemCount > 1 && (current.parentId ?? '').isEmpty;
      final summary = current.batch;
      final canCancel = batch ? summary?.canCancel == true : current.canCancel;
      if (canCancel) {
        return AppButton(
          role: AppButtonRole.destructiveOnPage,
          expand: true,
          label: batch
              ? context.l10n.transfersStopRemaining
              : context.l10n.transfersStop,
          onPressed: () async {
            if (await confirm(
                  context,
                  batch
                      ? (AppLocalizations l10n) =>
                            l10n.transfersCancelRemainingTitle
                      : (AppLocalizations l10n) => l10n.transfersCancelTitle,
                  (AppLocalizations l10n) => l10n.transfersCancelMessage,
                  action: batch
                      ? (AppLocalizations l10n) => l10n.transfersCancelRemaining
                      : (AppLocalizations l10n) => l10n.transfersCancel,
                ) &&
                context.mounted) {
              await performAction(
                context,
                () => source.cancelTransfer(
                  batch
                      ? FileTransferTarget.batch(summary!.batchId)
                      : FileTransferTarget.task(current.id),
                ),
              );
              refresh();
            }
          },
        );
      }
      if (!batch && current.canRestart) {
        return AppButton(
          role: AppButtonRole.primary,
          expand: true,
          label: context.l10n.transfersRetry,
          onPressed: !settled
              ? null
              : () async {
                  if (await confirm(
                        context,
                        (AppLocalizations l10n) => l10n.transfersRetryTitle,
                        (AppLocalizations l10n) => l10n.transfersRetryMessage,
                        action: (AppLocalizations l10n) => l10n.transfersRetry,
                      ) &&
                      context.mounted) {
                    await performAction(
                      context,
                      () => source.restartTransfer(current.id),
                    );
                    refresh();
                  }
                },
        );
      }
      return null;
    }

    return PageFrame(
      pane: pane,
      onBack: onBack,
      title: standaloneConflict
          ? context.l10n.transfersSameName
          : context.l10n.transfersDetailsTitle,
      actions: [
        GlassActionIcon(
          onPressed: query.isLoading ? null : refresh,
          tooltip: context.l10n.transfersRecheck,
          icon: AppRefreshIcon(refreshing: query.isLoading),
        ),
      ],
      bottom: switch (query.value) {
        final data? => bottomAction(data),
        null => null,
      },
      child: AsyncContent<FileTransferSnapshot>(
        loading: query.isLoading,
        data: query.value,
        error: query.error,
        onRefresh: refresh,
        emptyTitle: context.l10n.transfersResultReadFailed,
        builder: (context, data) {
          final current = transferView(devices, data);
          final rawItems = current.items;
          final items = rawItems.isEmpty ? [current] : rawItems;
          final itemCount = current.itemCount;
          // 子项保留自己的结果与重试入口，只有批次代表项展示完整子项列表。
          final batch = itemCount > 1 && (current.parentId ?? '').isEmpty;
          final summary = current.batch;
          final status = batch
              ? summary?.status ?? current.status
              : current.status;
          final conflictItem = batch
              ? items.where((item) => item.status == .conflict).firstOrNull
              : current.status == .conflict
              ? current
              : null;
          final visibleItems = batch ? items : const <FileTransferSnapshot>[];
          final remoteDevice = current.direction == .push
              ? (current.destinationLabel ??
                    context.l10n.transfersDeviceFallback)
              : (current.sourceLabel ?? context.l10n.transfersDeviceFallback);
          return HookConsumer(
            key: ValueKey((source, task.id)),
            builder: (context, ref, _) {
              final cacheLease = useTransferCacheLease(
                ref,
                current.destinationScope == .privateCache &&
                        (current.canExport ||
                            <FileTransferStatus>[
                              .queued,
                              .running,
                              .finalizing,
                              .cancelling,
                              .conflict,
                            ].contains(status))
                    ? current.id
                    : null,
              );
              final colors = AppColors.of(context);
              final completed = batch
                  ? summary?.transferred ?? 0
                  : current.completedBytes ?? current.transferred;
              final total = batch
                  ? summary?.total
                  : current.totalBytes ?? current.total;
              final progress = transferProgressValue(completed, total);
              final amount = total != null && total > 0
                  ? '${bytes(completed)} / ${bytes(total)}'
                  : completed > 0
                  ? bytes(completed)
                  : '';
              final stage = status == .running
                  ? current.direction == .pull
                        ? context.l10n.transfersRetrievingOriginal
                        : context.l10n.transfersSending
                  : statusText(status.name);
              final issue = transferStatusHasIssue(status);
              final showPercent = progress != null && status != .conflict;
              final route =
                  current.direction == .pull &&
                      current.destinationScope == .privateCache
                  ? context.l10n.transfersToLocalStaging(remoteDevice)
                  : transferListDirection(current, remoteDevice);
              final summaryCard = TransferTaskCard(
                thumbnail: TransferThumbnail(task: current, group: batch),
                title: current.name,
                direction: current.direction == .push
                    ? context.l10n.transfersDirectionSend(route)
                    : context.l10n.transfersDirectionRetrieve(route),
                status: showPercent
                    ? TransferPercent(progress)
                    : StatusTag(
                        stage,
                        tone: issue
                            ? StatusTagTone.error
                            : status == .conflict
                            ? StatusTagTone.warning
                            : status == .completed ||
                                  status == .completedWithSkips
                            ? StatusTagTone.success
                            : StatusTagTone.neutral,
                      ),
                showProgress:
                    status != .conflict &&
                    (status == .running ||
                        status == .finalizing ||
                        progress != null),
                progress: progress,
                detail: showPercent
                    ? [
                        amount,
                        stage,
                      ].where((part) => part.isNotEmpty).join(' · ')
                    : amount,
              );
              final path = current.direction == .push
                  ? current.destination
                  : current.source;
              final kind = FileKind.classify(name: current.name);
              final folder = current.kind == .directory;
              final leading = standaloneConflict
                  ? const <Widget>[]
                  : <Widget>[
                      summaryCard,
                      if (current.kind == .directory &&
                          current.status == .finalizing)
                        StateNote(context.l10n.transfersFolderCreatedChecking),
                      if ((current.exportReason ?? '').isNotEmpty &&
                          !current.canExport)
                        StateNote(context.l10n.transfersCantSave),
                      if (cacheLease.hasError)
                        StateNote(
                          failureMessage(
                            cacheLease.error,
                            fallback: context
                                .l10n
                                .transfersTempFileUnavailableSaveShare,
                          ),
                        ),
                      SectionTitle(context.l10n.transfersThisFile),
                      if (!batch) ...[
                        SettingsGroup(
                          children: [
                            AppListRow(
                              leading: ListIconBadge(
                                icon: folder
                                    ? folderKindIcon
                                    : fileKindIcon(kind),
                                backgroundColor: folder
                                    ? folderKindColor
                                    : fileKindColor(kind, name: current.name),
                              ),
                              title: WordSafeText(current.name),
                              value: stage,
                            ),
                          ],
                        ),
                        if (path.isNotEmpty) ...[
                          SectionTitle(context.l10n.transfersLocation),
                          SettingsGroup(
                            children: [
                              AppListRow(
                                title: Text(
                                  current.direction == .push
                                      ? context.l10n.transfersPhoneFolder
                                      : context.l10n.transfersSource,
                                ),
                                value: current.kind == .directory
                                    ? path
                                    : p.posix.dirname(path),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ];
              final trailing = <Widget>[
                if (conflictItem != null)
                  ConflictPanel(
                    enabled: settled,
                    key: ValueKey(('transfer-conflict', conflictItem.id)),
                    transfer: transferView(devices, conflictItem),
                    showTitle: !standaloneConflict,
                    onResolve: (policy, all) async {
                      await performAction(
                        context,
                        () => source.resolveConflict(
                          conflictItem.id,
                          policy,
                          applyToAll: all,
                        ),
                      );
                      refresh();
                    },
                  ),
                if (batch &&
                    <FileTransferStatus>[
                      .partialFailure,
                      .interrupted,
                      .cancelled,
                    ].contains(status))
                  StateNote(
                    context.l10n.transfersCheckUnfinished,
                    icon: LucideIcons.info,
                  ),
                if (batch && status == .completedWithSkips)
                  StateNote(
                    context.l10n.transfersSkippedSpecial,
                    icon: LucideIcons.info,
                  ),
                const SizedBox(height: DesignTokens.spacingLg),
                TransferExportActions(
                  current: current,
                  taskId: current.id,
                  cacheReady: cacheLease.hasData && !cacheLease.hasError,
                ),
                if (<FileTransferStatus>[
                      .failed,
                      .partial,
                      .interrupted,
                      .paused,
                    ].contains(status) ||
                    current.cleanupPending ||
                    current.errorCode == 'result_unknown')
                  StateNote(
                    transferIssueMessage(current),
                    icon: LucideIcons.circleAlert,
                    color: colors.error,
                  ),
                const SizedBox(height: DesignTokens.spacingLg),
              ];
              return GroupedListView.builder(
                padding: const EdgeInsets.symmetric(
                  horizontal: DesignTokens.spacingLg,
                ),
                itemCount:
                    leading.length + visibleItems.length + trailing.length,
                findChildIndexCallback: (key) {
                  final index = trailing.indexWhere(
                    (widget) => widget.key == key,
                  );
                  return index < 0
                      ? null
                      : leading.length + visibleItems.length + index;
                },
                itemBuilder: (context, index) {
                  if (index < leading.length) return leading[index];
                  final row = index - leading.length;
                  if (row >= visibleItems.length) {
                    return trailing[row - visibleItems.length];
                  }
                  final rawItem = visibleItems[row];
                  final item = transferView(devices, rawItem);
                  return GroupedListSegment(
                    first: row == 0,
                    last: row == visibleItems.length - 1,
                    child: TransferResultRow(
                      key: ValueKey(('transfer-item', rawItem.id)),
                      transfer: item,
                      onOpen: rawItem.id == current.id
                          ? null
                          : () =>
                                TransferDetailsRoute(taskId: rawItem.id)
                                    .push<void>(context),
                    ),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

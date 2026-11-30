import 'dart:async';
import 'dart:io';

import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/transfer_query_provider.dart';
import 'package:fscrcpy/core/devices/device_list_notifier.dart';
import 'package:fscrcpy/hooks/use_transfer_cache_lease.dart';
import 'package:fscrcpy/pages/transfers/details/widgets/conflict_panel.dart';
import 'package:fscrcpy/pages/transfers/widgets/transfer_progress.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/async_content.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/pages/transfers/export/document_export_page.dart';
import 'package:fscrcpy/widgets/documents/file_delivery_path.dart';
import 'package:fscrcpy/widgets/documents/original_file_header.dart';
import 'package:fscrcpy/widgets/documents/open_prepared_file.dart';
import 'package:fscrcpy/widgets/documents/system_file_share_form.dart';
import 'package:fscrcpy/widgets/file_transfer_labels.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/media_cache_blocker.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 准备原件时任务身份保持不变，缓存下载完成后才作为明确系统交付的来源。
class ReceiveContentPage extends HookConsumerWidget {
  const ReceiveContentPage({
    super.key,
    required this.task,
    this.share = false,
    this.openAfterTransfer = false,
  });
  final bool openAfterTransfer;
  final FileTransferSnapshot task;
  final bool share;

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
    // 暂存保护申请失败后，「刷新文件状态」连同保护一起重新申请。
    final leaseAttempt = useState(0);
    final leaseFailed = useRef(false);
    Future<void> refresh() {
      if (leaseFailed.value) leaseAttempt.value++;
      return ref
          .refresh(provider.future)
          .then<void>((_) {}, onError: (Object _, StackTrace _) {});
    }

    final owner = useMemoized(Object.new, [source, task.id]);
    final currentOwner = useRef(owner)..value = owner;
    final pageContext = context;
    bool ownsView() =>
        pageContext.mounted && identical(currentOwner.value, owner);
    final busy = useState(false);
    final shareResult = useState<PreparedFileShareReceipt?>(null);
    final shareReviewed = useState(false);
    final taskId = task.id;
    final autoDeliveryAttempted = useMemoized(() => <String>{}, [
      source,
      taskId,
    ]);
    useEffect(() {
      busy.value = false;
      shareResult.value = null;
      shareReviewed.value = false;
      return null;
    }, [owner]);
    final title = openAfterTransfer
        ? context.l10n.transfersRetrieveFile
        : share && supportsSystemFileShare
        ? context.l10n.transfersShareOriginal
        : context.l10n.transfersSaveOriginal;
    final content = AsyncContent<FileTransferSnapshot>(
      loading: query.isLoading,
      data: query.value,
      error: query.error,
      onRefresh: refresh,
      emptyTitle: context.l10n.transfersOriginalReadFailed,
      failure: context.l10n.transfersCheckRecord,
      builder: (context, data) {
        final current = transferView(devices, data);
        return HookConsumer(
          key: ValueKey((source, task.id)),
          builder: (context, ref, _) {
            final cacheLease = useTransferCacheLease(
              ref,
              current.canExport || current.status.isActive ? taskId : null,
              attempt: leaseAttempt.value,
            );
            leaseFailed.value = cacheLease.hasError;
            final ready =
                (!query.isLoading && !query.hasError && query.hasValue) &&
                current.canExport &&
                cacheLease.hasData &&
                !cacheLease.hasError &&
                (current.localPath ?? '').isNotEmpty;
            final localPath = (current.localPath ?? '');
            Future<void> deliverShare() async {
              if (busy.value || !ready || current.kind == .directory) {
                return;
              }
              busy.value = true;
              shareReviewed.value = false;
              try {
                final result = await sharePreparedFile(context, ref, localPath);
                if (ownsView()) shareResult.value = result;
              } catch (error) {
                if (ownsView()) {
                  shareResult.value = (
                    message: (l10n) => failureMessage(
                      error,
                      fallback: l10n.transfersShareUnconfirmed,
                    ),
                    needsRecipientCheck: true,
                  );
                }
              } finally {
                if (ownsView()) busy.value = false;
              }
            }

            Future<void> openFile() async {
              if (busy.value || !ready) return;
              busy.value = true;
              try {
                await performAction(
                  context,
                  () => openPreparedFile(context, ref, localPath),
                );
              } finally {
                if (ownsView()) busy.value = false;
              }
            }

            final route = ModalRoute.of(context);
            final owned =
                data.id == taskId &&
                data.deviceId == task.deviceId &&
                data.direction == .pull &&
                data.destinationScope == .privateCache;
            useEffect(
              () {
                if (!owned ||
                    !ready ||
                    (!openAfterTransfer &&
                        (!share || !supportsSystemFileShare)) ||
                    current.kind == .directory ||
                    route?.isCurrent == false ||
                    autoDeliveryAttempted.contains(taskId)) {
                  return null;
                }
                var active = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!active ||
                      !context.mounted ||
                      route?.isCurrent == false ||
                      !autoDeliveryAttempted.add(taskId)) {
                    return;
                  }
                  unawaited(openAfterTransfer ? openFile() : deliverShare());
                });
                return () => active = false;
              },
              [
                owned,
                ready,
                share,
                openAfterTransfer,
                taskId,
                route?.isCurrent,
              ],
            );
            if (data.id != taskId ||
                data.deviceId != task.deviceId ||
                data.direction != .pull ||
                data.destinationScope != .privateCache) {
              return PageFrame(
                title: title,
                child: EmptyContent(
                  icon: LucideIcons.fileWarning,

                  scene: EmptyScene.alert,
                  title: context.l10n.transfersOwnershipTitle,
                  message: context.l10n.transfersOwnershipMessage,
                ),
              );
            }
            if (ready &&
                !openAfterTransfer &&
                supportsSystemDocumentSave &&
                (!share || !supportsSystemFileShare)) {
              return DocumentExportPage(
                key: ValueKey('$taskId:$localPath'),
                localPath: localPath,
                transferId: taskId,
                name: current.name,
                kind: current.kind == .directory ? 'directory' : 'file',
                sourceLabel:
                    (current.sourceLabel ?? context.l10n.transfersSourcePhone),
              );
            }
            final status = current.status;
            final completed = current.completedBytes ?? current.transferred;
            final total = current.totalBytes ?? current.total ?? 0;
            final pending = <FileTransferStatus>[
              .queued,
              .running,
              .finalizing,
              .cancelling,
            ].contains(status);
            final canOpen =
                ready && openAfterTransfer && current.kind != .directory;
            final canShare =
                ready &&
                !openAfterTransfer &&
                supportsSystemFileShare &&
                (share || !supportsSystemDocumentSave) &&
                current.kind != .directory;
            void openTransfer() =>
                TransferDetailsRoute(taskId: taskId).push<void>(context);
            final action = canOpen
                ? AppButton(
                    role: AppButtonRole.primary,
                    expand: true,
                    onPressed: busy.value ? null : openFile,
                    icon: LucideIcons.externalLink,
                    label: context.l10n.transfersOpenWithThisDevice,
                  )
                : canShare
                ? AppButton(
                    role: AppButtonRole.primary,
                    expand: true,
                    onPressed:
                        busy.value ||
                            shareResult.value?.needsRecipientCheck == true &&
                                !shareReviewed.value
                        ? null
                        : deliverShare,
                    icon: AppIcons.share,
                    label: shareResult.value == null
                        ? context.l10n.transfersShareWithSystem
                        : context.l10n.transfersReopenShare,
                  )
                : pending
                ? AppButton(
                    role: AppButtonRole.primary,
                    expand: true,
                    onPressed: openTransfer,
                    icon: LucideIcons.arrowUpDown,
                    label: context.l10n.transfersViewThisTransfer,
                  )
                : null;
            final colors = AppColors.of(context);
            final type = AppTypography.of(context);
            return PageFrame(
              title: title,
              bottom: action,
              child: GroupedListView(
                padding: const EdgeInsets.symmetric(
                  horizontal: DesignTokens.spacingLg,
                ),
                children: [
                  OriginalFileHeader(
                    name: current.name,
                    kind: current.kind.name,
                  ),
                  const SizedBox(height: DesignTokens.spacingLg),
                  ContentPanel(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          pending
                              ? context.l10n.transfersPreparingOriginal
                              : ready
                              ? context.l10n.transfersOriginalReady
                              : statusText(status.name),
                          style: type.headline,
                        ),
                        const SizedBox(height: DesignTokens.spacingMd),
                        FileDeliveryPath(
                          sourceLabel:
                              (current.sourceLabel ??
                              context.l10n.transfersSourcePhone),
                          systemLabel:
                              share && supportsSystemFileShare ||
                                  !supportsSystemDocumentSave
                              ? context.l10n.transfersReceivingApp
                              : context.l10n.transfersSystemCopy,
                          staged: ready,
                          systemState: switch (status) {
                            .failed ||
                            .interrupted ||
                            .cancelled => FileDeliveryMilestone.attention,
                            .completed when ready =>
                              FileDeliveryMilestone.pending,
                            _ => FileDeliveryMilestone.pending,
                          },
                        ),
                        if (pending) ...[
                          const SizedBox(height: DesignTokens.spacingMd),
                          TransferProgress(
                            value: transferProgressValue(completed, total),
                          ),
                          const SizedBox(height: DesignTokens.spacingSm),
                          Text(
                            '${bytes(completed)} / ${total > 0 ? bytes(total) : context.l10n.transfersSizeUnknown}',
                            style: type.footnote.copyWith(
                              color: colors.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (status == .conflict)
                    ConflictPanel(
                      enabled:
                          (!query.isLoading &&
                          !query.hasError &&
                          query.hasValue),
                      transfer: transferView(devices, current),
                      onResolve: (policy, all) async {
                        await performAction(
                          context,
                          () => source.resolveConflict(
                            taskId,
                            policy,
                            applyToAll: all,
                          ),
                        );
                        refresh();
                      },
                    ),
                  if (current.canCancel) ...[
                    const SizedBox(height: DesignTokens.spacingLg),
                    AppButton(
                      role: AppButtonRole.destructiveOnPage,
                      expand: true,
                      label: context.l10n.transfersCancelThisTransfer,
                      onPressed: busy.value
                          ? null
                          : () async {
                              if (!await confirm(
                                    context,
                                    (AppLocalizations l10n) =>
                                        l10n.transfersCancelPrepareTitle,
                                    (AppLocalizations l10n) =>
                                        l10n.transfersCancelPrepareMessage,
                                    action: (AppLocalizations l10n) =>
                                        l10n.transfersCancelThisTransfer,
                                  ) ||
                                  !context.mounted) {
                                return;
                              }
                              busy.value = true;
                              await performAction(
                                context,
                                () => source.cancelTransfer(
                                  FileTransferTarget.task(taskId),
                                ),
                              );
                              if (context.mounted) {
                                busy.value = false;
                                refresh();
                              }
                            },
                    ),
                  ],
                  if (!pending && !ready && status != .conflict)
                    StateNote(
                      cacheLease.hasError
                          ? failureMessage(
                              cacheLease.error,
                              fallback:
                                  context.l10n.transfersTempFileUnavailable,
                            )
                          : transferIssueMessage(current),
                    ),
                  if (!pending &&
                      !ready &&
                      isMediaCacheAdmissionFailure((current.errorCode ?? '')))
                    const MediaCacheBlocker(),
                  if (canShare) ...[
                    if (shareResult.value != null)
                      StateNote(shareResult.value!.message(context.l10n)),
                    if (shareResult.value?.needsRecipientCheck == true)
                      SettingsGroup(
                        children: [
                          ConnectSwitchRow(
                            value: shareReviewed.value,
                            onChanged: busy.value
                                ? null
                                : (value) => shareReviewed.value = value,
                            title: Text(
                              context.l10n.transfersShareAgainConfirm,
                            ),
                          ),
                        ],
                      ),
                  ],
                  if (ready &&
                      !openAfterTransfer &&
                      supportsSystemFileShare &&
                      (share || !supportsSystemDocumentSave) &&
                      current.kind == .directory)
                    StateNote(
                      Platform.isAndroid
                          ? context.l10n.transfersFolderShareAndroid
                          : context.l10n.transfersFolderShareUnsupported,
                    ),
                  const SizedBox(height: DesignTokens.spacingLg),
                  if (!pending)
                    AppButton(
                      role: AppButtonRole.text,
                      onPressed: openTransfer,
                      label: context.l10n.transfersViewThisTransferDetails,
                    ),
                  AppButton(
                    role: AppButtonRole.text,
                    onPressed: refresh,
                    label: context.l10n.transfersRefreshFileStatus,
                  ),
                  const SizedBox(height: DesignTokens.spacingLg),
                ],
              ),
            );
          },
        );
      },
    );
    return query.hasError || !query.hasValue
        ? PageFrame(title: title, child: content)
        : content;
  }
}

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/files/document_operation_notifier.dart';
import 'package:fscrcpy/core/files/system_documents.dart';
import 'package:fscrcpy/hooks/use_document_picker.dart';
import 'package:fscrcpy/hooks/use_transfer_cache_lease.dart';
import 'package:fscrcpy/router/app_router.dart';
import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/dialogs.dart' show confirm;
import 'package:fscrcpy/widgets/documents/document_conflict_panel.dart';
import 'package:fscrcpy/widgets/documents/file_delivery_path.dart';
import 'package:fscrcpy/widgets/documents/original_file_header.dart';
import 'package:fscrcpy/widgets/documents/system_file_share_form.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_chrome.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/styles/locale.dart';

class DocumentExportPage extends HookConsumerWidget {
  const DocumentExportPage({
    super.key,
    required this.localPath,
    required this.name,
    required this.kind,
    this.transferId,
    this.partial = false,
    this.title,
    this.onBack,
    this.sourceLabel,
  });
  final String localPath;
  final String name;
  final String kind;
  final String? transferId;
  final bool partial;
  final String? sourceLabel;
  final String? title;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final heading =
        title ??
        (!supportsSystemDocumentSave
            ? context.l10n.transfersShareOriginalTitle
            : context.l10n.transfersSaveToSystem);
    if (!supportsSystemDocumentSave) {
      return PageFrame(
        title: heading,
        onBack: onBack,
        child: GroupedListView(
          padding: const EdgeInsets.symmetric(
            horizontal: DesignTokens.spacingLg,
          ),
          children: [
            SystemFileShareForm(
              key: ValueKey('$transferId:$localPath'),
              localPath: localPath,
              name: name,
              kind: kind,
              transferId: transferId,
              sourceLabel: sourceLabel ?? context.l10n.transfersSourcePhone,
            ),
          ],
        ),
      );
    }
    final cacheLease = useTransferCacheLease(ref, transferId);
    final scope = useMemoized(Object.new);
    final provider = documentOperationProvider(
      scope: scope,
      exportSource: DocumentSource(
        sourceId: transferId == null ? 'local' : 'transfer:$transferId',
        localPath: localPath,
        kind: DocumentKind.values.byName(kind),
      ),
    );
    final operation = ref.watch(provider);
    final actions = ref.read(provider.notifier);
    final currentOperation = actions.captureScope();
    useDocumentPicker(ref, actions);
    final reviewedOperation = useState<String?>(null);
    final acknowledgedUnknown =
        operation.recordOperationId != null &&
        reviewedOperation.value == operation.recordOperationId;
    final result = operation.result;
    final status = result?.status.name ?? '';
    final savedCounts = [result?.files, result?.directories, result?.bytes];
    final confirmedEmpty =
        result?.partialDestinationPossible == false &&
        savedCounts.every((count) => count != null && count == 0);
    final hasSavedContent = savedCounts.any(
      (count) => count != null && count > 0,
    );
    final waiting = operation.busy || status == 'pending';
    final unknown =
        result != null &&
        status != 'saved' &&
        status != 'pending' &&
        (result.partialDestinationPossible == true ||
            !['partial', 'cancelled', 'failed'].contains(status));
    final deliveryState = status == 'saved'
        ? FileDeliveryMilestone.complete
        : unknown || status == 'failed' || operation.error != null
        ? FileDeliveryMilestone.attention
        : FileDeliveryMilestone.pending;
    if (transferId != null && (!cacheLease.hasData || cacheLease.hasError)) {
      return PageFrame(
        title: heading,
        onBack: onBack,
        child: PageChromeBody(
          child: cacheLease.hasError
              ? StateNote(
                  failureMessage(
                    cacheLease.error,
                    fallback: context.l10n.transfersTempFileUnavailable,
                  ),
                )
              : const Center(child: ContentLoadingIndicator()),
        ),
      );
    }
    final errors = result?.errors ?? <DocumentIssue>[];
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final body = type.subheadline.copyWith(color: colors.textSecondary);
    final leading = <Widget>[
      ContentPanel(
        child: OriginalFileHeader(name: name, kind: kind),
      ),
      const SizedBox(height: DesignTokens.spacingLg),
      ContentPanel(
        child: FileDeliveryPath(
          sourceLabel: sourceLabel ?? context.l10n.transfersSourcePhone,
          staged: true,
          systemState: deliveryState,
        ),
      ),
      const SizedBox(height: DesignTokens.spacingLg),
      if (partial)
        StateNote(
          context.l10n.transfersPartialSaveCheck,
          icon: LucideIcons.circleAlert,
        ),
      SectionFooter(context.l10n.transfersSaveFooter),
      const SizedBox(height: DesignTokens.spacingLg),
      if (waiting) ...[
        const ContentLoadingIndicator(),
        StateNote(context.l10n.transfersWaitingForSystemWrite),
        AppButton(
          role: AppButtonRole.secondaryOnPage,
          expand: true,
          onPressed: operation.cancelling ? null : actions.cancel,
          icon: LucideIcons.x,
          label: operation.cancelling
              ? context.l10n.transfersCancelling
              : context.l10n.transfersCancelSave,
        ),
        if ((operation.operationId ?? operation.recordOperationId)
            case final owner?)
          DocumentConflictPanel(operationId: owner),
      ],
      if (operation.error != null)
        StateNote(
          context.text(operation.error!),
          icon: LucideIcons.circleAlert,
        ),
      if (operation.refreshing) StateNote(context.l10n.transfersCheckingSaved),
      if (!operation.loaded || status == 'pending' || unknown)
        AppButton(
          role: AppButtonRole.text,
          onPressed: operation.refreshing ? null : actions.refresh,
          label: context.l10n.transfersCheckSaveResult,
        ),
      if (result != null)
        ContentPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(switch (status) {
                'saved' => context.l10n.transfersSaveConfirmed,
                'partial' =>
                  hasSavedContent
                      ? context.l10n.transfersSavePartialReview
                      : confirmedEmpty
                      ? context.l10n.transfersSaveNothing
                      : context.l10n.transfersSaveIncomplete,
                'cancelled' => context.l10n.transfersSaveCancelled,
                'failed' => context.l10n.transfersSaveNotStarted,
                'pending' => context.l10n.transfersSavePending,
                _ => context.l10n.transfersSaveNoReceipt,
              }, style: type.headline),
              const SizedBox(height: DesignTokens.spacingXs),
              if (status == 'saved')
                Text(context.l10n.transfersCloudSyncNote, style: body),
              if ((result.name ?? '').isNotEmpty)
                Text(
                  context.l10n.transfersSystemName(result.name ?? ''),
                  style: body,
                ),
              if (result.files != null && result.directories != null)
                Text(
                  context.l10n.transfersContentSummary(
                    result.files!,
                    result.directories!,
                    bytes(result.bytes),
                  ),
                  style: body,
                ),
              if ((result.skipped ?? 0) > 0)
                Text(
                  context.l10n.transfersSkippedCount(result.skipped!),
                  style: body,
                ),
              if (status == 'partial' || unknown)
                StateNote(context.l10n.transfersCheckBeforeRepeat),
              if (result.partialDestinationPossible == true &&
                  status != 'saved')
                StateNote(context.l10n.transfersPartialDestination),
            ],
          ),
        ),
    ];
    final trailing = <Widget>[
      if (unknown) ...[
        const SizedBox(height: DesignTokens.spacingLg),
        SettingsGroup(
          children: [
            ConnectSwitchRow(
              value: acknowledgedUnknown,
              onChanged: (v) => reviewedOperation.value = v
                  ? operation.recordOperationId
                  : null,
              title: Text(context.l10n.transfersResaveConfirm),
            ),
          ],
        ),
      ],
      if (!waiting && status == 'saved') ...[
        const SizedBox(height: DesignTokens.spacingLg),
        AppButton(
          role: AppButtonRole.secondaryOnPage,
          expand: true,
          onPressed: !operation.loaded || operation.refreshing
              ? null
              : () async {
                  if (!await confirm(
                        context,
                        (AppLocalizations l10n) =>
                            l10n.transfersSaveAnotherTitle,
                        (AppLocalizations l10n) =>
                            l10n.transfersSaveAnotherMessage,
                        action: (AppLocalizations l10n) =>
                            l10n.transfersChooseNewLocation,
                      ) ||
                      !context.mounted ||
                      !currentOperation()) {
                    return;
                  }
                  await actions.export(name, additionalCopy: true);
                },
          label: context.l10n.transfersSaveAnother,
        ),
      ],
      const SizedBox(height: DesignTokens.spacingLg),
    ];
    final action = waiting
        ? null
        : status != 'saved'
        ? AppButton(
            role: AppButtonRole.primary,
            expand: true,
            onPressed:
                !operation.loaded ||
                    operation.refreshing ||
                    (unknown && !acknowledgedUnknown)
                ? null
                : () {
                    final reviewed = acknowledgedUnknown;
                    reviewedOperation.value = null;
                    actions.export(name, reviewed: reviewed);
                  },
            icon: LucideIcons.save,
            label: result == null
                ? context.l10n.transfersChooseAndSave
                : context.l10n.transfersChooseLocationAgain,
          )
        : transferId == null
        ? null
        : AppButton(
            role: AppButtonRole.primary,
            expand: true,
            onPressed: () =>
                TransferDetailsRoute(taskId: transferId!).push<void>(context),
            icon: LucideIcons.arrowLeft,
            label: context.l10n.transfersBackToTransfers,
          );
    return PageFrame(
      title: heading,
      onBack: onBack,
      bottom: action,
      child: GroupedListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: DesignTokens.spacingLg),
        itemCount: leading.length + errors.length + trailing.length,
        itemBuilder: (context, index) {
          if (index < leading.length) return leading[index];
          final errorIndex = index - leading.length;
          if (errorIndex < errors.length) {
            final error = errors[errorIndex];
            return StateNote(
              '${error.path.isEmpty ? '' : '${error.path}\n'}${failureCodeMessage(error.code, fallback: context.l10n.transfersSaveResultUnconfirmed)}',
              icon: LucideIcons.circleAlert,
            );
          }
          return trailing[errorIndex - errors.length];
        },
      ),
    );
  }
}

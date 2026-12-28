import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/document_operation_notifier.dart';
import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:fscrcpy/core/files/system_documents.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/files/file_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:fscrcpy/pages/files/widgets/file_kind_style.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/hooks/use_document_picker.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_icon_badge.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/widgets/glass/glass_tooltip.dart';
import 'package:fscrcpy/styles/locale.dart';

class DocumentImportPage extends HookConsumerWidget {
  const DocumentImportPage({
    super.key,
    required this.device,
    required this.destination,
    required this.onSubmitted,
  });
  final DeviceSnapshot device;
  final String destination;
  final VoidCallback onSubmitted;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transfers = ref.watch(fileTransfersProvider);
    final scope = useMemoized(Object.new);
    final provider = documentOperationProvider(scope: scope);
    final operation = ref.watch(provider);
    final actions = ref.read(provider.notifier);
    final currentOperation = actions.captureScope();
    useDocumentPicker(ref, actions);
    final reviewed = useValueNotifier(false, [operation.result, transfers]);
    useValueListenable(reviewed);
    final sending = useValueNotifier(false, [operation.result, transfers]);
    useValueListenable(sending);
    bool ownsScope() =>
        context.mounted &&
        currentOperation() &&
        identical(ref.read(fileTransfersProvider), transfers);
    final result = operation.result;
    final partial = result?.status == DocumentOutcomeStatus.partial;
    final imported = [
      DocumentOutcomeStatus.imported,
      DocumentOutcomeStatus.partial,
    ].contains(result?.status);
    final name = result?.name ?? '';
    final safeName =
        name.isNotEmpty &&
        !name.contains('/') &&
        name != '.' &&
        name != '..' &&
        !name.contains('\u0000');
    final usable =
        imported &&
        safeName &&
        (result?.localPath ?? '').isNotEmpty &&
        ((result?.files ?? 0) + (result?.directories ?? 0) > 0);
    final target =
        '${destination.endsWith('/') ? destination.substring(0, destination.length - 1) : destination}/$name';
    final errors = result?.errors ?? <DocumentIssue>[];
    final destinationLabel = fileDirectoryLabel(destination);
    final destinationScope =
        destination == '/sdcard' || destination.startsWith('/sdcard/')
        ? context.l10n.filesInternalStorageShort
        : destination;
    final colors = AppColors.of(context);
    final type = AppTypography.of(context);
    final note = type.footnote.copyWith(color: colors.textSecondary);
    final leading = <Widget>[
      Row(
        children: [
          Icon(
            LucideIcons.smartphone,
            size: _deviceGlyphSize,
            color: colors.textSecondary,
          ),
          const SizedBox(width: DesignTokens.spacingSm),
          Expanded(child: Text(deviceName(device), style: note)),
        ],
      ),
      const SizedBox(height: DesignTokens.spacingMd),
      ContentPanel(
        padding: const EdgeInsets.all(DesignTokens.spacingXxl),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(
              child: FeatureIcon(
                LucideIcons.folderUp,
                color: folderKindColor,
                size: FeatureIcon.detailSize,
              ),
            ),
            const SizedBox(height: DesignTokens.spacingLg),
            Text(
              result == null
                  ? context.l10n.filesImportReadyTitle
                  : context.l10n.filesImportReadTitle,
              textAlign: TextAlign.center,
              style: type.title3,
            ),
            const SizedBox(height: DesignTokens.spacingSm),
            Text(
              result == null
                  ? context.l10n.filesImportChooseHint
                  : context.l10n.filesImportReviewHint,
              textAlign: TextAlign.center,
              style: type.subheadline.copyWith(color: colors.textSecondary),
            ),
            const SizedBox(height: DesignTokens.spacingLg),
            Center(
              child: AppButton(
                label: result == null
                    ? context.l10n.filesChooseFolder
                    : context.l10n.filesChooseFolderAgain,
                icon: LucideIcons.folderOpen,
                role: usable ? AppButtonRole.secondary : AppButtonRole.primary,
                onPressed: operation.busy || sending.value
                    ? null
                    : () {
                        reviewed.value = false;
                        actions.importDirectory();
                      },
              ),
            ),
            const SizedBox(height: DesignTokens.spacingSm),
            Text(
              context.l10n.filesImportStructureNote,
              textAlign: TextAlign.center,
              style: note,
            ),
          ],
        ),
      ),
      SectionTitle(context.l10n.filesSendTo),
      SettingsGroup(
        children: [
          AppListRow(
            leading: const ListIconBadge(
              icon: folderKindIcon,
              backgroundColor: folderKindColor,
            ),
            title: Text(destinationLabel),
            subtitle: AppTooltip(
              message: destination,
              child: Text(destinationScope),
            ),
          ),
        ],
      ),
      const SizedBox(height: DesignTokens.spacingMd),
      if (operation.busy) ...[
        const ContentLoadingIndicator(),
        StateNote(context.l10n.filesWaitingForSystemRead),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: AppButton(
            label: operation.cancelling
                ? context.l10n.filesCancelling
                : context.l10n.filesCancelRead,
            role: AppButtonRole.text,
            size: AppButtonSize.section,
            onPressed: operation.cancelling ? null : actions.cancel,
          ),
        ),
      ],
      if (operation.error != null)
        StateNote(
          context.text(operation.error!),
          icon: LucideIcons.circleAlert,
          color: colors.error,
        ),
      if (result != null)
        ContentPanel(
          child: DefaultTextStyle.merge(
            style: type.subheadline,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  partial
                      ? context.l10n.filesImportPartial
                      : result.status == DocumentOutcomeStatus.imported
                      ? context.l10n.filesImportStaged
                      : result.status == DocumentOutcomeStatus.cancelled
                      ? context.l10n.filesImportCancelled
                      : context.l10n.filesImportNothing,
                  style: type.headline,
                ),
                const SizedBox(height: DesignTokens.spacingXs),
                if (name.isNotEmpty) Text(name),
                if (result.files != null && result.directories != null)
                  Text(
                    context.l10n.filesContentSummary(
                      result.files!,
                      result.directories!,
                      bytes(result.bytes),
                    ),
                  ),
                if ((result.skipped ?? 0) > 0)
                  Text(context.l10n.filesSkippedCount(result.skipped!)),
                if (usable) Text(context.l10n.filesSendLocation(target)),
                if (imported && !usable)
                  StateNote(context.l10n.filesImportInvalid),
              ],
            ),
          ),
        ),
    ];
    final trailing = <Widget>[
      if (partial && usable)
        CheckboxListTile(
          value: reviewed.value,
          onChanged: sending.value ? null : (v) => reviewed.value = v ?? false,
          title: Text(context.l10n.filesImportConfirmPartial),
        ),
    ];
    final count =
        result != null && result.files != null && result.directories != null
        ? result.files! + result.directories!
        : null;
    return PageFrame(
      bottom: usable
          ? AppButton(
              label: sending.value
                  ? context.l10n.filesStartingTransfer
                  : count != null && count > 0
                  ? context.l10n.filesSendCount(count)
                  : partial
                  ? context.l10n.filesSendReviewed
                  : context.l10n.filesSendThisFolder,
              role: AppButtonRole.primary,
              expand: true,
              onPressed: sending.value || partial && !reviewed.value
                  ? null
                  : () async {
                      if (!await confirm(
                            context,
                            (AppLocalizations l10n) =>
                                l10n.filesSendThisFolderQuestion,
                            (AppLocalizations l10n) =>
                                l10n.filesSendFolderMessage(
                                  name,
                                  deviceName(device),
                                  target,
                                ),
                            action: (AppLocalizations l10n) =>
                                count != null && count > 0
                                ? l10n.filesSendCount(count)
                                : l10n.filesConfirmSend,
                          ) ||
                          (!context.mounted || !ownsScope())) {
                        return;
                      }
                      sending.value = true;
                      final response = await performAction(
                        context,
                        () => transfers.startTransfer(
                          FileTransferPlan(
                            deviceId: device.id,
                            direction: .push,
                            items: [
                              FileTransferSelection(
                                source: result!.localPath!,
                                destination: target,
                              ),
                            ],
                          ),
                          shareId: result.managedSourceId,
                        ),
                      );
                      if (context.mounted && ownsScope()) {
                        sending.value = false;
                        if (response != null) onSubmitted();
                      }
                    },
            )
          : null,
      title: context.l10n.filesSendToPhone,
      child: GroupedListView.builder(
        padding: const EdgeInsets.symmetric(
          horizontal: DesignTokens.componentPagePadding,
        ),
        itemCount: leading.length + errors.length + trailing.length,
        itemBuilder: (context, index) {
          if (index < leading.length) return leading[index];
          final errorIndex = index - leading.length;
          if (errorIndex < errors.length) {
            final error = errors[errorIndex];
            return StateNote(
              '${error.path.isEmpty ? '' : '${error.path}\n'}${failureCodeMessage(error.code, fallback: context.l10n.filesItemUnreadable)}',
              icon: LucideIcons.circleAlert,
              color: colors.error,
            );
          }
          return trailing[errorIndex - errors.length];
        },
      ),
    );
  }
}

/// 设备来源行的图形大小（与 footnote 行高对齐）。
const _deviceGlyphSize = DesignTokens.componentChevronSize;

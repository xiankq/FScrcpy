import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/core/files/models/file_transfer_snapshot.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:scrcpy_connect/router/app_router.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/widgets/buttons.dart';
import 'package:scrcpy_connect/widgets/dialogs.dart';
import 'package:scrcpy_connect/widgets/documents/open_prepared_file.dart';
import 'package:scrcpy_connect/widgets/documents/system_file_share_form.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';
import 'package:scrcpy_connect/styles/locale.dart';

class TransferExportActions extends ConsumerWidget {
  const TransferExportActions({
    super.key,
    required this.current,
    required this.taskId,
    required this.cacheReady,
  });
  final FileTransferSnapshot current;
  final String taskId;
  final bool cacheReady;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saveOffered =
        supportsSystemDocumentSave && current.destinationScope == .privateCache;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (current.canExport &&
            (current.destinationScope != .privateCache || cacheReady) &&
            (current.localPath ?? '').isNotEmpty) ...[
          StateNote(
            current.destinationScope == .privateCache
                ? context.l10n.transfersStagedNotSaved
                : context.l10n.transfersSavedTo(current.localPath ?? ''),
          ),
          if (saveOffered) ...[
            AppButton(
              role: AppButtonRole.primary,
              expand: true,
              onPressed: () => DocumentExportRoute(
                taskId: taskId,
                partial: false,
              ).push<void>(context),
              icon: LucideIcons.folderOutput,
              label: context.l10n.transfersSaveToSystem,
            ),
            const SizedBox(height: DesignTokens.spacingMd),
          ],
          if (current.kind == .directory)
            StateNote(
              current.destinationScope == .privateCache
                  ? context.l10n.transfersFolderRetrievedSaveHint
                  : context.l10n.transfersFolderRetrievedViewHint,
            ),
          if (current.kind != .directory) ...[
            AppButton(
              role: saveOffered
                  ? AppButtonRole.secondaryOnPage
                  : AppButtonRole.primary,
              expand: true,
              onPressed: () => performAction(
                context,
                () => openPreparedFile(context, ref, current.localPath!),
              ),
              icon: LucideIcons.externalLink,
              label: context.l10n.transfersOpenWithLocalApp,
            ),
            const SizedBox(height: DesignTokens.spacingMd),
            if (supportsSystemFileShare)
              AppButton(
                role: AppButtonRole.secondaryOnPage,
                expand: true,
                onPressed: () async {
                  try {
                    final result = await sharePreparedFile(
                      context,
                      ref,
                      (current.localPath ?? ''),
                    );
                    if (context.mounted) feedback(context, result.message);
                  } catch (error) {
                    if (context.mounted) {
                      feedback(
                        context,
                        failureMessage(
                          error,
                          fallback: context.l10n.transfersShareOpenFailed,
                        ),
                      );
                    }
                  }
                },
                icon: AppIcons.share,
                label: context.l10n.transfersSystemShare,
              ),
          ],
        ],
        if (current.canExportPartial &&
            (current.destinationScope != .privateCache || cacheReady) &&
            supportsSystemDocumentSave) ...[
          StateNote(
            context.l10n.transfersPartialSaveNote,
            icon: LucideIcons.circleAlert,
          ),
          AppButton(
            role: AppButtonRole.primary,
            expand: true,
            onPressed: () => DocumentExportRoute(
              taskId: taskId,
              partial: true,
            ).push<void>(context),
            icon: LucideIcons.folderOutput,
            label: context.l10n.transfersSavePartial,
          ),
        ],
      ],
    );
  }
}

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/content/content_capabilities_provider.dart';
import 'package:fscrcpy/core/platform/platform_channels.dart';
import 'package:fscrcpy/hooks/use_transfer_cache_lease.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/documents/original_file_header.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 选择过接收应用或交接待确认时，先核对再分享。
class SystemFileShareForm extends HookConsumerWidget {
  const SystemFileShareForm({
    super.key,
    required this.localPath,
    required this.name,
    this.kind = 'file',
    this.transferId,
    this.sourceLabel,
    this.role = AppButtonRole.primary,
  });
  final String localPath, name, kind;
  final String? sourceLabel;
  final String? transferId;

  /// 分享按钮的角色。页面已有主动作（如「保存到系统位置」）时传次要角色，保持每屏一个主按钮。
  final AppButtonRole role;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lease = useTransferCacheLease(ref, transferId);
    final busy = useState(false);
    final attempted = useState(false);
    final needsRecipientCheck = useState(false);
    final reviewed = useState(false);
    final outcome = useState<Localized?>(null);
    final ready = transferId == null || lease.hasData && !lease.hasError;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        OriginalFileHeader(name: name, kind: kind),
        const SizedBox(height: DesignTokens.spacingMd),
        Text(
          context.l10n.filesShareRoute(
            sourceLabel ?? context.l10n.filesSourcePhone,
          ),
          style: AppTypography.of(context).footnote
              .copyWith(color: AppColors.of(context).textSecondary),
        ),
        StateNote(context.l10n.filesShareNotSavedNote),
        if (defaultTargetPlatform == TargetPlatform.linux)
          StateNote(context.l10n.filesShareSheetUnsupported)
        else if (kind == 'directory')
          StateNote(context.l10n.filesShareFolderUnsupported)
        else ...[
          if (lease.hasError)
            StateNote(
              failureMessage(
                lease.error,
                fallback: context.l10n.filesTempFileUnavailable,
              ),
            ),
          if (!ready && !lease.hasError) const ContentLoadingIndicator(),
          if (outcome.value case final outcome?)
            StateNote(outcome(context.l10n)),
          if (needsRecipientCheck.value && !busy.value)
            CheckboxListTile(
              value: reviewed.value,
              onChanged: (value) => reviewed.value = value == true,
              title: Text(context.l10n.filesShareAgainConfirm),
            ),
          AppButton(
            role: role,
            expand: true,
            icon: AppIcons.share,
            onPressed:
                !ready ||
                    busy.value ||
                    needsRecipientCheck.value && !reviewed.value
                ? null
                : () async {
                    busy.value = true;
                    attempted.value = true;
                    reviewed.value = false;
                    try {
                      final result = await sharePreparedFile(
                        context,
                        ref,
                        localPath,
                      );
                      if (context.mounted) {
                        outcome.value = result.message;
                        needsRecipientCheck.value = result.needsRecipientCheck;
                      }
                    } catch (error) {
                      if (context.mounted) {
                        needsRecipientCheck.value = true;
                        outcome.value = (l10n) => failureMessage(
                          error,
                          fallback: l10n.filesShareUnconfirmed,
                        );
                      }
                    } finally {
                      if (context.mounted) busy.value = false;
                    }
                  },
            label: busy.value
                ? context.l10n.filesOpeningShare
                : attempted.value
                ? context.l10n.filesShareAgain
                : context.l10n.filesSystemShare,
          ),
        ],
      ],
    );
  }
}

bool get supportsSystemFileShare =>
    defaultTargetPlatform != TargetPlatform.linux;
bool get supportsSystemDocumentSave => const {
  TargetPlatform.android,
  TargetPlatform.linux,
}.contains(defaultTargetPlatform);

/// [message] 在显示时按当前界面语言生成。
typedef PreparedFileShareReceipt = ({
  Localized message,
  bool needsRecipientCheck,
});

/// 完整原件在系统接收应用读取期间继续受到暂存保护。
Future<PreparedFileShareReceipt> sharePreparedFile(
  BuildContext context,
  WidgetRef ref,
  String localPath,
) async {
  if (!supportsSystemFileShare) {
    throw RequestFailure(
      'platform_unavailable',
      l10n.filesShareUnsupportedSave,
    );
  }
  final cache = ref.read(contentCacheControlProvider);
  await cache.retain(localPath, ifManaged: true);
  if (!context.mounted ||
      !identical(ref.read(contentCacheControlProvider), cache)) {
    return (
      message: (AppLocalizations l10n) => l10n.filesShareRetained,
      needsRecipientCheck: false,
    );
  }
  final render = context.findRenderObject();
  final origin = render is RenderBox && render.hasSize
      ? render.localToGlobal(Offset.zero) & render.size
      : null;
  final ShareResultStatus status;
  if (defaultTargetPlatform == TargetPlatform.macOS) {
    final receipt = await const PlatformChannels().request(
      'documents.shareFile',
      {
        'path': localPath,
        'viewId': View.of(context).viewId,
        if (origin != null) ...{
          'x': origin.left,
          'y': origin.top,
          'width': origin.width,
          'height': origin.height,
        },
      },
    );
    status = switch (receipt['selected']) {
      true => ShareResultStatus.success,
      false => ShareResultStatus.dismissed,
      _ => ShareResultStatus.unavailable,
    };
  } else {
    final result = await SharePlus.instance.share(
      ShareParams(files: [XFile(localPath)], sharePositionOrigin: origin),
    );
    status = result.status;
  }
  return switch (status) {
    ShareResultStatus.success => (
      message: (AppLocalizations l10n) => l10n.filesShareDelivered,
      needsRecipientCheck: true,
    ),
    ShareResultStatus.dismissed => (
      message: (AppLocalizations l10n) => l10n.filesShareDismissed,
      needsRecipientCheck: false,
    ),
    ShareResultStatus.unavailable => (
      message: (AppLocalizations l10n) => l10n.filesShareUnconfirmedOpen,
      needsRecipientCheck: true,
    ),
  };
}

import 'package:fscrcpy/core/files/file_transfers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/banner.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/form_controls.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 同名文件处理（Ardot T5 2:1698 / 2:1828）：警告横幅、两个版本、处理方式与对应操作。
///
/// 替换在提交前再次确认，因为原文件无法恢复。
class ConflictPanel extends HookWidget {
  const ConflictPanel({
    super.key,
    required this.transfer,
    required this.onResolve,
    this.enabled = true,
    this.showTitle = true,
    this.batch = false,
  });
  final FileTransferSnapshot transfer;
  final bool enabled;
  final bool batch;
  final bool showTitle;
  final Future<void> Function(FileTransferConflict policy, bool all) onResolve;

  @override
  Widget build(BuildContext context) {
    final all = useState(false);
    final busy = useState(false);
    final choice = useState(FileTransferConflict.keepBoth);
    final name = transfer.name;
    final push = transfer.direction == .push;
    final sourceLabel =
        (transfer.sourceLabel ?? context.l10n.transfersSourceFallback);
    final destinationLabel =
        (transfer.destinationLabel ??
        context.l10n.transfersDestinationFallback);
    final source = transfer.source;
    final destination = transfer.destination;
    final size = transfer.totalBytes ?? transfer.total;
    final replaceLabel = push
        ? context.l10n.transfersReplaceOnPhone
        : context.l10n.transfersReplaceLocal;
    final active = !busy.value && enabled;

    Future<void> resolve() async {
      if (busy.value) return;
      final policy = choice.value;
      if (policy == .replace &&
          (!await confirm(
                context,
                (AppLocalizations l10n) =>
                    l10n.transfersReplaceQuestion(replaceLabel),
                (AppLocalizations l10n) => [
                  l10n.transfersReplaceMessage(destinationLabel, name),
                  if (all.value) l10n.transfersBatchWarning,
                ].join('\n'),
                action: (AppLocalizations l10n) => all.value
                    ? l10n.transfersReplaceBatch
                    : l10n.transfersReplace,
                danger: true,
              ) ||
              !context.mounted)) {
        return;
      }
      busy.value = true;
      try {
        await onResolve(policy, all.value);
      } finally {
        if (context.mounted) busy.value = false;
      }
    }

    Widget option(FileTransferConflict value, String title, String? detail) =>
        Semantics(
          checked: choice.value == value,
          inMutuallyExclusiveGroup: true,
          child: AppListRow(
            enabled: active,
            selected: choice.value == value,
            onTap: () => choice.value = value,
            title: Text(title),
            subtitle: detail == null ? null : Text(detail),
            subtitleMaxLines: null,
            trailing: SelectionMark(
              selected: choice.value == value,
              enabled: active,
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showTitle) SectionTitle(context.l10n.transfersSameName),
        if (!showTitle) const SizedBox(height: DesignTokens.spacingSm),
        AppBanner(
          tone: BannerTone.warning,
          maxLines: null,
          message: context.l10n.transfersExistingFileBanner(
            destinationLabel,
            name,
          ),
        ),
        SectionTitle(context.l10n.transfersTwoVersions),
        SettingsGroup(
          children: [
            AppListRow(
              title: Text(
                '${push ? context.l10n.transfersThisSend : context.l10n.transfersThisRetrieve}'
                '${size == null ? '' : ' · ${bytes(size)}'}',
              ),
              subtitle: Text(
                source.isEmpty ? sourceLabel : '$sourceLabel · $source',
              ),
              subtitleMaxLines: 3,
            ),
            AppListRow(
              title: Text(context.l10n.transfersExistingFile(destinationLabel)),
              subtitle: destination.isEmpty ? null : Text(destination),
              subtitleMaxLines: 3,
            ),
          ],
        ),
        SectionTitle(context.l10n.transfersResolution),
        SettingsGroup(
          children: [
            option(.keepBoth, context.l10n.transfersKeepBoth, null),
            option(
              .skip,
              context.l10n.transfersSkipItem,
              push
                  ? context.l10n.transfersSkipKeepPhone
                  : context.l10n.transfersSkipKeepLocal,
            ),
            option(
              .replace,
              replaceLabel,
              context.l10n.transfersReplaceNeedsConfirm,
            ),
            if (batch ||
                transfer.kind == .directory ||
                transfer.batchId != null)
              ConnectSwitchRow(
                title: Text(context.l10n.transfersApplyToRest),
                value: all.value,
                onChanged: busy.value ? null : (next) => all.value = next,
              ),
          ],
        ),
        const SizedBox(height: DesignTokens.spacingXxl),
        AppButton(
          icon: LucideIcons.arrowRight,
          label: switch (choice.value) {
            .keepBoth => context.l10n.transfersKeepBoth,
            .skip => context.l10n.transfersSkipItem,
            .replace => context.l10n.transfersReviewReplace,
            .ask => context.l10n.transfersContinue,
          },
          role: AppButtonRole.primary,
          expand: true,
          busy: busy.value,
          onPressed: active ? resolve : null,
        ),
      ],
    );
  }
}

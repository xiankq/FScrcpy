import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/pages/files/file_actions.dart';
import 'package:fscrcpy/pages/files/widgets/file_kind_style.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/list_row.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:fscrcpy/widgets/documents/system_file_share_form.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:fscrcpy/widgets/glass/glass_action_bar.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/styles/locale.dart';

/// 文件标识卡（Ardot 37:2262）：圆角 28、内距 20、色块与文字间距 16；
/// 前导为详情尺寸的文件格式色块（[FeatureIcon.detailSize]）。
const _identityRounded = DesignTokens.roundedXxl;
const _identityPadding = DesignTokens.spacingXl;
const _identityGap = DesignTokens.spacingLg;

/// 名称与类型之间的间距（Ardot 37:2264「文本」间距 4）。
const _identityTextGap = DesignTokens.spacingXs;

class FileDetailsPage extends ConsumerWidget {
  const FileDetailsPage({super.key, required this.device, required this.file});
  final DeviceSnapshot device;
  final FileCatalogEntry file;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final name = file.name;
    final mime = file.mime;
    final extension = name.contains('.')
        ? name.split('.').last.toUpperCase()
        : '';
    final (type, icon) = switch (mime) {
      _ when mime == 'application/pdf' => (
        context.l10n.filesKindPdf,
        LucideIcons.fileText,
      ),
      _ when const {'ZIP', 'RAR', '7Z', 'GZ'}.contains(extension) => (
        context.l10n.filesKindArchive,
        LucideIcons.fileArchive,
      ),
      _ when mime.startsWith('video/') => (
        extension.isEmpty
            ? context.l10n.filesKindVideo
            : context.l10n.filesKindVideoWithExtension(extension),
        LucideIcons.film,
      ),
      _ when mime.startsWith('audio/') => (
        context.l10n.filesKindAudio,
        LucideIcons.music,
      ),
      _ when mime.startsWith('image/') => (
        context.l10n.filesKindImage,
        LucideIcons.image,
      ),
      _ => (
        extension.isEmpty
            ? context.l10n.filesKindFile
            : context.l10n.filesKindFileWithExtension(extension),
        LucideIcons.fileText,
      ),
    };
    final colors = AppColors.of(context);
    final text = AppTypography.of(context);
    final accent = fileKindColor(
      fileKindOf(file),
      name: file.name,
      mime: file.mime,
    );
    final typeLine = [
      type,
      if (file.size case final size?) fileSizeLabel(size),
    ].join(' · ');
    final seconds = file.modified;
    final modified = seconds == null || seconds <= 0
        ? ''
        : MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(
              DateTime.fromMillisecondsSinceEpoch(seconds * 1000),
            ),
            alwaysUse24HourFormat: true,
          );
    return PageFrame(
      title: context.l10n.filesDetailsTitle,
      toolbar: GlassActionBar(
        actions: [
          GlassActionBarButton(
            label: context.l10n.filesOpen,
            icon: const Icon(LucideIcons.externalLink),
            onPressed: fileCanOpen(file)
                ? () => openRemoteFile(context, ref, device, file)
                : null,
          ),
          GlassActionBarButton(
            label: context.l10n.filesRetrieveOriginal,
            icon: const Icon(AppIcons.download),
            onPressed: fileCanOpen(file)
                ? () => retrieveFiles(context, ref, device, [retrievable(file)])
                : null,
          ),
          if (supportsSystemFileShare)
            GlassActionBarButton(
              label: context.l10n.filesShare,
              icon: const Icon(AppIcons.share),
              onPressed: fileCanOpen(file)
                  ? () =>
                        openRemoteFile(context, ref, device, file, share: true)
                  : null,
            ),
        ],
      ),
      child: GroupedListView(
        padding: const EdgeInsets.symmetric(
          horizontal: DesignTokens.componentPagePadding,
        ),
        children: [
          DecoratedBox(
            decoration: ShapeDecoration(
              color: colors.card,
              shape: const RoundedSuperellipseBorder(
                borderRadius: BorderRadius.all(
                  Radius.circular(_identityRounded),
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(_identityPadding),
              child: Row(
                children: [
                  FeatureIcon(
                    icon,
                    color: accent,
                    size: FeatureIcon.detailSize,
                  ),
                  const SizedBox(width: _identityGap),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SelectableText(name, style: text.title3),
                        const SizedBox(height: _identityTextGap),
                        Text(
                          typeLine,
                          style: text.subheadline.copyWith(
                            color: colors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: DesignTokens.spacingMd),
          SettingsGroup(
            separatorIndent: DesignTokens.componentListRowPadding,
            children: [
              for (final (label, value) in [
                if (file.size case final size?)
                  (context.l10n.filesSize, fileSizeLabel(size)),
                if (modified.isNotEmpty)
                  (
                    context.l10n.filesModified,
                    '${fileModifiedLabel(file)} $modified',
                  ),
                (context.l10n.filesSourceDevice, deviceName(device)),
              ])
                AppListRow(title: Text(label), value: value),
              if (file.path case final path?)
                AppListRow(
                  title: Text(context.l10n.filesLocation),
                  subtitle: SelectableText(path),
                  subtitleMaxLines: 4,
                ),
            ],
          ),
          if (!fileCanOpen(file))
            StateNote(
              fileUnavailableReason(file),
              icon: LucideIcons.circleAlert,
              color: colors.error,
            ),
        ],
      ),
    );
  }
}

import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/files/models/file_catalog_entry.dart';
import 'package:fscrcpy/core/settings/locale_format.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/theme.dart';
import 'package:fscrcpy/widgets/buttons.dart';
import 'package:fscrcpy/widgets/content/media_thumbnail.dart';
import 'package:fscrcpy/widgets/file_browser.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';

const _coverSize = Size(320, 220);

/// 视频只显示封面和时长，播放交给本机播放器：远控的媒体引擎只接收实时画面，不放本地文件。
class VideoPreview extends StatelessWidget {
  const VideoPreview({
    super.key,
    required this.device,
    required this.file,
    required this.onOpen,
  });

  final DeviceSnapshot device;
  final FileCatalogEntry file;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final type = AppTypography.of(context);
    final detail = [
      if (file.durationMs case final duration?) mediaDuration(duration),
      if (file.size case final size?) fileSizeLabel(size),
    ].join(' · ');
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: BoxConstraints.loose(_coverSize),
              child: AspectRatio(
                aspectRatio: _coverSize.aspectRatio,
                child: ClipRSuperellipse(
                  borderRadius: BorderRadius.circular(DesignTokens.roundedLg),
                  child: MediaThumbnail(
                    name: file.name,
                    path: file.path ?? '',
                    device: device,
                  ),
                ),
              ),
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: DesignTokens.spacingMd),
              Text(
                detail,
                style: type.subheadline.copyWith(
                  color: DesignTokens.colorOnMedia,
                ),
              ),
            ],
            const SizedBox(height: DesignTokens.spacingLg),
            AppButton(
              label: context.l10n.galleryPlayLocally,
              icon: LucideIcons.play,
              role: AppButtonRole.primary,
              onPressed: onOpen,
            ),
          ],
        ),
      ),
    );
  }
}

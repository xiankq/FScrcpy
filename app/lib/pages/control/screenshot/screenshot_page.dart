import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:path/path.dart' as p;
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/media/video_screenshots.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/styles/theme.dart';
import 'package:scrcpy_connect/widgets/buttons.dart';
import 'package:scrcpy_connect/widgets/device_labels.dart';
import 'package:scrcpy_connect/pages/transfers/export/document_export_page.dart';
import 'package:scrcpy_connect/widgets/documents/system_file_share_form.dart';
import 'package:scrcpy_connect/widgets/grouped_list.dart';
import 'package:scrcpy_connect/widgets/overlays.dart';
import 'package:scrcpy_connect/widgets/page_loader.dart';
import 'package:scrcpy_connect/widgets/page_chrome.dart';
import 'package:scrcpy_connect/widgets/page_frame.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';
import 'package:scrcpy_connect/styles/locale.dart';

class ScreenshotPage extends HookWidget {
  const ScreenshotPage({
    super.key,
    required this.device,
    required this.capture,
  });

  final DeviceSnapshot device;
  final VideoScreenshot capture;

  @override
  Widget build(BuildContext context) {
    final path = capture.localPath;
    final saving = useState(false);
    final check = useMemoized(() async {
      if (!p.isAbsolute(path)) return false;
      return FileSystemEntity.type(
        path,
        followLinks: false,
      ).then((type) => type == FileSystemEntityType.file);
    }, [path]);
    final available = useFuture(check);
    final name = '截图-${p.basename(p.dirname(path))}.png';
    if (saving.value && available.data == true) {
      return DocumentExportPage(
        title: context.l10n.controlScreenshotSaveTitle,
        onBack: () => saving.value = false,
        localPath: path,
        name: name,
        kind: 'file',
        sourceLabel: deviceName(device),
      );
    }
    final colors = AppColors.of(context);
    final caption = AppTypography.of(context).footnote
        .copyWith(color: colors.textSecondary);
    final source = Text(
      '${deviceName(device)} · ${capture.paused ? context.l10n.controlScreenshotLastFrame : context.l10n.controlScreenshotCurrentFrame}',
      textAlign: TextAlign.center,
      style: caption,
    );
    if (available.connectionState != ConnectionState.done) {
      return PageFrame(
        title: context.l10n.controlScreenshot,
        child: PageChromeBody(child: PageLoader(message: source.data)),
      );
    }
    return PageFrame(
      title: context.l10n.controlScreenshot,
      child: GroupedListView(
        padding: const EdgeInsets.fromLTRB(
          DesignTokens.componentPagePadding,
          0,
          DesignTokens.componentPagePadding,
          DesignTokens.spacingLg,
        ),
        children: [
          // 截图预览卡（Ardot R4 2:1240）：卡片内放 20 圆角的截图，下方为来源与尺寸说明。
          ContentSurface(
            padding: const EdgeInsets.all(DesignTokens.componentCardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: DesignTokens.spacingSm,
              children: [
                if (available.data != true)
                  StateNote(context.l10n.controlScreenshotUnavailable)
                else
                  ClipRSuperellipse(
                    borderRadius: BorderRadius.circular(DesignTokens.roundedLg),
                    child: Image.file(
                      File(path),
                      cacheWidth: 720,
                      height: MediaQuery.sizeOf(context).height * .45,
                      fit: BoxFit.contain,
                      semanticLabel: capture.paused
                          ? context.l10n.controlScreenshotPausedSemantics
                          : context.l10n.controlScreenshotCurrentSemantics,
                      errorBuilder: (_, _, _) => StateNote(
                        context.l10n.controlScreenshotThumbnailFailed,
                      ),
                    ),
                  ),
                if (available.data == true)
                  Text(
                    context.l10n.controlScreenshotPixels(
                      capture.width,
                      capture.height,
                    ),
                    textAlign: TextAlign.center,
                    style: caption,
                  ),
                source,
              ],
            ),
          ),
          if (available.data == true) ...[
            const SizedBox(height: DesignTokens.spacingMd),
            Text(
              context.l10n.controlScreenshotCached,
              style: AppTypography.of(context).subheadline
                  .copyWith(color: colors.textSecondary),
            ),
            if (capture.paused)
              StateNote(context.l10n.controlScreenshotPausedNote),
            if (capture.scaled)
              StateNote(context.l10n.controlScreenshotScaledNote),
            const SizedBox(height: DesignTokens.spacingXxl),
            if (supportsSystemDocumentSave) ...[
              AppButton(
                label: context.l10n.controlScreenshotSave,
                role: AppButtonRole.primary,
                icon: AppIcons.download,
                expand: true,
                onPressed: () => saving.value = true,
              ),
              const SizedBox(height: DesignTokens.spacingSm),
            ],
            if (supportsSystemFileShare)
              SystemFileShareForm(
                localPath: path,
                name: name,
                sourceLabel: deviceName(device),
                role: supportsSystemDocumentSave
                    ? AppButtonRole.secondaryOnPage
                    : AppButtonRole.primary,
              ),
          ],
        ],
      ),
    );
  }
}

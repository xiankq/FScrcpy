import 'package:material_ui/material_ui.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scrcpy_connect/widgets/buttons.dart';
import 'package:scrcpy_connect/widgets/content.dart';
import 'package:scrcpy_connect/styles/locale.dart';

/// 本机文件播放不属于只接收原始压缩包的远控媒体引擎。
class VideoPreview extends StatelessWidget {
  const VideoPreview({super.key, required this.fallback});
  final VoidCallback fallback;

  @override
  Widget build(BuildContext context) => EmptyContent(
    icon: LucideIcons.video,
    title: context.l10n.galleryVideoTitle,
    message: context.l10n.galleryVideoMessage,
    action: AppButton(
      label: context.l10n.gallerySaveOriginal,
      role: AppButtonRole.primary,
      onPressed: fallback,
    ),
  );
}

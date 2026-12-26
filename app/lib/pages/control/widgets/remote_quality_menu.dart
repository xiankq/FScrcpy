import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/control/video_quality.dart';
import 'package:fscrcpy/core/control/video_quality_policy.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/glass/glass_menu.dart';

/// 清晰度各档的长边上限和名称；0 表示原画，不设上限。
Map<int, String> clarityLabels(AppLocalizations l10n) => {
  320: l10n.controlClarity320,
  720: l10n.controlClarity720,
  1080: l10n.controlClarity1080,
  1920: l10n.controlClarity1920,
  0: l10n.controlOriginalQuality,
};

/// 在画面里直接换清晰度，选项和设备管理里的相同。没有改动时返回空。
Future<VideoQualityPatch?> showClarityMenu(
  BuildContext anchor, {
  required Preferences preferences,
  required String deviceId,
}) async {
  final box = anchor.findRenderObject()! as RenderBox;
  final current = VideoQualityPolicy.resolveQuality(
    preferences,
    deviceId,
  ).maxSize;
  int? choice;
  await showGlassActionMenu(
    context: anchor,
    targetRect: box.localToGlobal(Offset.zero) & box.size,
    actions: (context) => [
      for (final MapEntry(:key, :value) in clarityLabels(context.l10n).entries)
        GlassMenuAction(
          label: value,
          selected: key == current,
          onPressed: () => choice = key,
        ),
    ],
  );
  return choice == null || choice == current
      ? null
      : VideoQualityPatch(maxSize: choice);
}

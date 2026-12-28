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

/// 保留已保存的自定义值，0（原画或不限帧率）总在最后。
List<int> qualityChoices(Iterable<int> presets, int current) =>
    ({...presets, current}..remove(0)).toList()
      ..sort()
      ..add(0);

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
    actions: (context) {
      final labels = clarityLabels(context.l10n);
      return [
        for (final size in qualityChoices(labels.keys, current))
          GlassMenuAction(
            label: size == current
                ? context.l10n.controlCurrentClarity(labels[size] ?? '${size}P')
                : labels[size]!,
            selected: size == current,
            onPressed: () => choice = size,
          ),
      ];
    },
  );
  return choice == null || choice == current
      ? null
      : VideoQualityPatch(maxSize: choice);
}

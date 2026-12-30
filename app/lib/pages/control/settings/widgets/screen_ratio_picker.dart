import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/control/remote_display_settings.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/core/settings/settings_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/widgets/choice_picker.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/styles/locale.dart';

Future<void> chooseScreenRatio(
  BuildContext context,
  WidgetRef ref,
  String deviceId,
  DevicePreferences preferences, {
  required bool independent,
}) async {
  final source = ref.read(settingsManagementProvider);
  bool ownsScope() =>
      context.mounted &&
      identical(ref.read(settingsManagementProvider), source);
  Map<ScreenAspectRatio, String> options(AppLocalizations l10n) => {
    ScreenAspectRatio.original: l10n.controlRatioOriginal,
    ScreenAspectRatio.automatic: l10n.controlRatioAutomatic,
    ScreenAspectRatio.portrait: '9:16',
    ScreenAspectRatio.photo: '3:4',
    ScreenAspectRatio.square: '1:1',
    ScreenAspectRatio.landscape: '16:9',
    ScreenAspectRatio.custom: l10n.controlRatioCustom,
  };
  // 用记录区分取消选择和按独立窗口像素适配，不增加一种整机比例。
  final current = preferences.remoteAspectRatio ?? ScreenAspectRatio.original;
  final selected = await showChoicePicker<({ScreenAspectRatio? ratio})>(
    context: context,
    title: (l10n) => l10n.controlAspectRatio,
    options: [
      for (final ratio in ScreenAspectRatio.values) (ratio: ratio),
      if (independent) (ratio: null),
    ],
    label: (l10n, option) => option.ratio == null
        ? '${l10n.controlIndependentViews} · ${l10n.controlWindowPixels}'
        : options(l10n)[option.ratio]!,
    isSelected: (option) =>
        option.ratio ==
        (independent && RemoteDisplaySettings(preferences).usesWindowPixels
            ? null
            : current),
  );
  if (selected == null || !context.mounted || !ownsScope()) return;
  final choice =
      selected.ratio ??
      (current == ScreenAspectRatio.automatic
          ? current
          : ScreenAspectRatio.original);
  String? custom;
  if (choice == ScreenAspectRatio.custom) {
    final input = await askText(
      context,
      title: context.l10n.controlRatioCustomTitle,
      initial: preferences.remoteCustomRatio ?? '9:16',
      label: context.l10n.controlRatioCustomLabel,
    );
    if (input == null || !context.mounted || !ownsScope()) return;
    if (RemoteDisplaySettings.parseRatio(input) == null) {
      feedback(context, context.l10n.controlRatioInvalid);
      return;
    }
    custom = input
        .trim()
        .split(RegExp(r'[:：/]'))
        .map((s) => s.trim())
        .join(':');
  }
  try {
    // 同一事务保存两个字段，避免失败后把新自定义比例与旧模式混用。
    await ref
        .read(preferencesProvider.notifier)
        .updateDevice(
          deviceId,
          DevicePreferences(
            remoteAspectRatio: choice,
            fitWindowPixels: independent ? selected.ratio == null : null,
            remoteCustomRatio: custom,
          ),
        );
    if (context.mounted && ownsScope()) {
      feedback(context, context.l10n.controlRatioSaved);
    }
  } catch (error) {
    if (context.mounted && ownsScope()) {
      feedback(
        context,
        failureMessage(error, fallback: context.l10n.controlRatioSaveFailed),
      );
    }
  }
}

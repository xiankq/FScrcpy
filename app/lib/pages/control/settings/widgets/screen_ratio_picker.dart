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
  DevicePreferences preferences,
) async {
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
  final choice = await showChoicePicker<ScreenAspectRatio>(
    context: context,
    title: (AppLocalizations l10n) => l10n.controlAspectRatio,
    options: ScreenAspectRatio.values,
    label: (l10n, option) => options(l10n)[option]!,
    isSelected: (option) =>
        option == (preferences.remoteAspectRatio ?? ScreenAspectRatio.original),
  );
  if (choice == null || (!context.mounted || !ownsScope())) return;
  String? custom;
  if (choice == ScreenAspectRatio.custom) {
    final input = await askText(
      context,
      title: context.l10n.controlRatioCustomTitle,
      initial: preferences.remoteCustomRatio ?? '9:16',
      label: context.l10n.controlRatioCustomLabel,
    );
    if (input == null || (!context.mounted || !ownsScope())) return;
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

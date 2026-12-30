import 'package:fscrcpy/widgets/page_frame.dart';
import 'package:fscrcpy/widgets/device_labels.dart';
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/control/remote_display_settings.dart';
import 'package:fscrcpy/core/control/control_capabilities_provider.dart';
import 'package:fscrcpy/core/control/video_quality_policy.dart';
import 'package:fscrcpy/core/control/video_quality_provider.dart';
import 'package:fscrcpy/core/devices/models/device_snapshot.dart';
import 'package:fscrcpy/core/settings/settings_capabilities_provider.dart';
import 'package:fscrcpy/core/settings/models/preferences.dart';
import 'package:fscrcpy/core/settings/preferences_notifier.dart';
import 'package:fscrcpy/pages/control/settings/widgets/quality_option_row.dart';
import 'package:fscrcpy/pages/control/settings/widgets/screen_ratio_picker.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';
import 'package:fscrcpy/widgets/action_row.dart';
import 'package:fscrcpy/widgets/choice_picker.dart';
import 'package:fscrcpy/widgets/content.dart';
import 'package:fscrcpy/widgets/dialogs.dart';
import 'package:fscrcpy/widgets/grouped_list.dart';
import 'package:fscrcpy/widgets/banner.dart';
import 'package:fscrcpy/widgets/section_title.dart';
import 'package:fscrcpy/pages/control/widgets/remote_quality_menu.dart';
import 'package:fscrcpy/widgets/state_note.dart';
import 'package:fscrcpy/styles/locale.dart';

Map<int, String> _frameRates(AppLocalizations l10n) => {
  30: '30 FPS',
  60: '60 FPS',
  90: '90 FPS',
  120: '120 FPS',
  0: l10n.controlOriginalQuality,
};

String? _codecReason(AppLocalizations l10n, VideoCodecOption? option) {
  if (option == null) return l10n.controlCodecUnknown;
  if (option.encoders.isEmpty) return l10n.controlCodecNoEncoder;
  if (option.decoder.evidence == VideoDecoderEvidence.unavailable) {
    return l10n.controlCodecNoDecoder;
  }
  if (!option.available) return l10n.controlCodecUnverified;
  return null;
}

String _codecLabel(VideoCodec codec) => switch (codec) {
  .h264 => 'H.264',
  .h265 => 'H.265',
  .av1 => 'AV1',
  .vp8 => 'VP8',
  .vp9 => 'VP9',
};

/// 电脑和平板才可能接鼠标，手机上不列这一项。
class ControlSettingsPage extends StatelessWidget {
  const ControlSettingsPage({super.key, required this.device});
  final DeviceSnapshot device;

  @override
  Widget build(BuildContext context) => PageFrame(
    title: context.l10n.controlSettingsTitle,
    subtitle: deviceName(device),
    child: GroupedListView(
      padding: const EdgeInsets.all(DesignTokens.componentPagePadding),
      children: [ControlSettingsSection(device: device)],
    ),
  );
}

class ControlSettingsSection extends HookConsumerWidget {
  const ControlSettingsSection({super.key, required this.device});
  final DeviceSnapshot device;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsOwner = ref.watch(settingsManagementProvider);
    final quality = ref.watch(videoQualityControlProvider);
    final applying = useValueNotifier(false, [quality, device.id]);
    useValueListenable(applying);
    bool ownsQuality() =>
        context.mounted &&
        identical(ref.read(videoQualityControlProvider), quality);
    final applicationFailures = useValueNotifier<List<VideoQualityFailure>>(
      [],
      [quality, device.id],
    );
    useValueListenable(applicationFailures);
    final provider = videoQualityProvider(deviceId: device.id);
    final deviceOptions = ref.watch(provider).value;
    Future<void> refresh() => ref
        .refresh(provider.future)
        .then<void>((_) {}, onError: (Object _, StackTrace _) {});
    final settings = ref.watch(
      preferencesProvider.select((state) => state.values),
    );
    final preferences =
        settings.deviceSettings[device.id] ?? const DevicePreferences();
    final current = VideoQualityPolicy.resolveQuality(settings, device.id);
    final codecs = {
      for (final option in deviceOptions?.codecs ?? <VideoCodecOption>[])
        option.codec: option,
    };
    final codec = codecs[current.codec];
    final auto = context.l10n.settingsValueAuto;
    final encoders = <String>{
      ?current.encoder,
      for (final encoder in codec?.encoders ?? <VideoEncoder>[]) encoder.name,
    };
    final failures = applicationFailures.value;
    final failedNames = {for (final failure in failures) failure.name};
    // 日常只需要选清晰度；编码细节收起来，摘要里仍看得到当前值。
    final advanced = useState(false);
    final frameRate =
        _frameRates(context.l10n)[current.maxFps] ?? '${current.maxFps} FPS';
    Future<void> apply(VideoQualityPatch patch) async {
      if (!ownsQuality() || applying.value) return;
      applying.value = true;
      applicationFailures.value = [];
      final result = await performAction(
        context,
        () => quality.changeVideoQuality(device.id, patch),
      );
      if (!context.mounted || !ownsQuality()) return;
      applying.value = false;
      if (result != null) {
        applicationFailures.value = result.failures;
        await refresh();
      }
    }

    // 标题和选项文字在弹层里按当时的界面语言生成，打开期间切换语言会跟着换。
    Future<void> choose(
      BuildContext anchor,
      Localized title,
      Map<int, String> Function(AppLocalizations) labels,
      int selected,
      String Function(int) fallback,
      VideoQualityPatch Function(int) patch,
    ) async {
      final options = qualityChoices(labels(context.l10n).keys, selected);
      final next = await showChoicePicker<int>(
        context: context,
        anchor: anchor,
        title: title,
        options: options,
        label: (l10n, option) => labels(l10n)[option] ?? fallback(option),
        isSelected: (option) => option == selected,
      );
      if (next != null && next != selected && context.mounted) {
        await apply(patch(next));
      }
    }

    final behavior = useState(false);
    final mouse = useListenable(RendererBinding.instance.mouseTracker);
    final independent = (device.apiLevel ?? 0) >= 29;
    Future<void> saveClipboard(bool next) async {
      try {
        if (next &&
            !await confirm(
              context,
              (l10n) => l10n.devicesClipboardSyncConfirmTitle,
              (l10n) => l10n.devicesClipboardSyncConfirmMessage,
              action: (l10n) => l10n.devicesClipboardSyncConfirmAction,
            )) {
          return;
        }
        if (!context.mounted ||
            !identical(ref.read(settingsManagementProvider), settingsOwner)) {
          return;
        }
        await ref
            .read(preferencesProvider.notifier)
            .updateDevice(device.id, DevicePreferences(clipboardSync: next));
      } catch (error) {
        if (context.mounted) {
          feedback(
            context,
            failureMessage(
              error,
              fallback: context.l10n.devicesClipboardSyncFailed,
            ),
          );
        }
      }
    }

    Widget toggle(
      String title,
      IconData icon,
      bool enabled,
      DevicePreferences Function(bool) change,
    ) => ConnectSwitchRow(
      title: Text(title),
      icon: icon,
      value: enabled,
      onChanged: (next) async {
        try {
          await ref
              .read(preferencesProvider.notifier)
              .updateDevice(device.id, change(next));
        } catch (error) {
          if (context.mounted &&
              identical(ref.read(settingsManagementProvider), settingsOwner)) {
            feedback(
              context,
              failureMessage(
                error,
                fallback: context.l10n.controlSettingsSaveFailed,
              ),
            );
          }
        }
      },
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(context.l10n.controlPictureQuality),
        if (applying.value) const ContentLoadingIndicator(),
        if (failures.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: DesignTokens.spacingSm),
            child: AppBanner(
              tone: BannerTone.warning,
              message: failedNames.length == 1
                  ? context.l10n.controlSettingsWindowFailed(failedNames.single)
                  : '${context.l10n.controlSettingsPartiallyApplied(failures.length)} ${context.l10n.controlReopenAffectedWindows}',
            ),
          ),
        SettingsGroup(
          children: [
            QualityOptionRow(
              title: context.l10n.controlClarity,
              icon: LucideIcons.image,
              currentValue:
                  clarityLabels(context.l10n)[current.maxSize] ??
                  '${current.maxSize}P',
              onTap: applying.value
                  ? null
                  : (anchor) => choose(
                      anchor,
                      (l10n) => l10n.controlClarity,
                      clarityLabels,
                      current.maxSize,
                      (size) => '${size}P',
                      (size) => VideoQualityPatch(maxSize: size),
                    ),
            ),
            ActionRow(
              icon: AppIcons.viewOptions,
              title: context.l10n.controlAdvancedQuality,
              value: advanced.value
                  ? null
                  : '$frameRate · ${_codecLabel(current.codec)}',
              trailing: Icon(
                advanced.value
                    ? LucideIcons.chevronUp
                    : LucideIcons.chevronDown,
                size: DesignTokens.componentChevronSize,
              ),
              onTap: () => advanced.value = !advanced.value,
            ),
            if (advanced.value) ...[
              QualityOptionRow(
                title: context.l10n.controlFrameRateLimit,
                icon: LucideIcons.gauge,
                currentValue: frameRate,
                onTap: applying.value
                    ? null
                    : (anchor) => choose(
                        anchor,
                        (l10n) => l10n.controlFrameRateLimit,
                        _frameRates,
                        current.maxFps,
                        (fps) => '$fps FPS',
                        (fps) => VideoQualityPatch(maxFps: fps),
                      ),
              ),
              QualityOptionRow(
                title: context.l10n.controlVideoFormat,
                icon: LucideIcons.film,
                currentValue: _codecLabel(current.codec),
                onTap: applying.value
                    ? null
                    : (anchor) async {
                        final next = await showChoicePicker<VideoCodec>(
                          context: context,
                          anchor: anchor,
                          title: (l10n) => l10n.controlVideoFormat,
                          options: {
                            VideoCodec.h264,
                            VideoCodec.h265,
                            VideoCodec.av1,
                            current.codec,
                          },
                          label: (_, value) => _codecLabel(value),
                          isSelected: (value) => value == current.codec,
                          disabledReason: (l10n, value) {
                            final option = codecs[value];
                            return option == null
                                ? null
                                : _codecReason(l10n, option);
                          },
                        );
                        if (next != null && next != current.codec) {
                          await apply(VideoQualityPatch(codec: next));
                        }
                      },
              ),
              QualityOptionRow(
                title: context.l10n.controlVideoEncoder,
                icon: LucideIcons.cpu,
                currentValue: current.encoder ?? auto,
                onTap: applying.value || encoders.isEmpty
                    ? null
                    : (anchor) async {
                        final next = await showChoicePicker<({String? name})>(
                          context: context,
                          anchor: anchor,
                          title: (l10n) => l10n.controlVideoEncoder,
                          options: [
                            (name: null),
                            for (final name in encoders) (name: name),
                          ],
                          label: (l10n, value) =>
                              value.name ?? l10n.settingsValueAuto,
                          isSelected: (value) => value.name == current.encoder,
                        );
                        if (next != null && next.name != current.encoder) {
                          await apply(VideoQualityPatch(encoder: next));
                        }
                      },
              ),
              QualityOptionRow(
                title: context.l10n.controlVideoDecoder,
                icon: LucideIcons.monitor,
                currentValue: current.softwareDecoding
                    ? context.l10n.controlSoftwareDecoder
                    : context.l10n.controlAutomaticDecoder,
                onTap: applying.value
                    ? null
                    : (anchor) async {
                        final next = await showChoicePicker<bool>(
                          context: context,
                          anchor: anchor,
                          title: (l10n) => l10n.controlVideoDecoder,
                          options: const [false, true],
                          label: (l10n, value) => value
                              ? l10n.controlSoftwareDecoder
                              : l10n.controlAutomaticDecoder,
                          isSelected: (value) =>
                              value == current.softwareDecoding,
                        );
                        if (next != null && next != current.softwareDecoding) {
                          await apply(
                            VideoQualityPatch(softwareDecoding: next),
                          );
                        }
                      },
              ),
            ],
          ],
        ),
        if (deviceOptions != null)
          if (_codecReason(context.l10n, codec) case final reason?)
            StateNote(reason),
        const SizedBox(height: DesignTokens.componentListSectionGap),
        SettingsGroup(
          children: [
            ActionRow(
              icon: LucideIcons.rectangleHorizontal,
              title: context.l10n.controlAspectRatio,
              value:
                  independent &&
                      RemoteDisplaySettings(preferences).usesWindowPixels
                  ? context.l10n.controlWindowPixels
                  : RemoteDisplaySettings(preferences).label,
              onTap: () => chooseScreenRatio(
                context,
                ref,
                device.id,
                preferences,
                independent: independent,
              ),
            ),
            ConnectSwitchRow(
              title: Text(context.l10n.devicesClipboardSync),
              icon: LucideIcons.clipboard,
              value: preferences.clipboardSync ?? false,
              onChanged: saveClipboard,
            ),
            ActionRow(
              icon: LucideIcons.smartphone,
              title: context.l10n.controlScreenBehavior,
              trailing: Icon(
                behavior.value
                    ? LucideIcons.chevronUp
                    : LucideIcons.chevronDown,
                size: DesignTokens.componentChevronSize,
              ),
              onTap: () => behavior.value = !behavior.value,
            ),
            if (behavior.value) ...[
              toggle(
                context.l10n.controlShowNavigationKeys,
                LucideIcons.panelBottom,
                preferences.showNavigationBar ?? true,
                (next) => DevicePreferences(showNavigationBar: next),
              ),
              if (independent)
                ConnectSwitchRow(
                  title: Text(
                    '${context.l10n.controlIndependentViews} · ${context.l10n.controlWindowIme}',
                  ),
                  subtitle: Text(context.l10n.controlReopenWindow),
                  icon: LucideIcons.keyboard,
                  value: preferences.windowIme ?? false,
                  onChanged: (next) => performAction(
                    context,
                    () => ref
                        .read(preferencesProvider.notifier)
                        .updateDevice(
                          device.id,
                          DevicePreferences(windowIme: next),
                        ),
                  ),
                ),
              if (mouse.mouseIsConnected)
                toggle(
                  context.l10n.controlMouseShortcuts,
                  LucideIcons.mouse,
                  preferences.mouseShortcuts ?? true,
                  (next) => DevicePreferences(mouseShortcuts: next),
                ),
              toggle(
                context.l10n.controlWakeOnStart,
                LucideIcons.sun,
                preferences.wakeOnConnect ?? true,
                (next) => DevicePreferences(wakeOnConnect: next),
              ),
              toggle(
                context.l10n.controlSleepOnLastClose,
                LucideIcons.moon,
                preferences.lockOnClose ?? false,
                (next) => DevicePreferences(lockOnClose: next),
              ),
              toggle(
                context.l10n.controlStayAwake,
                LucideIcons.coffee,
                preferences.stayAwake ?? false,
                (next) => DevicePreferences(stayAwake: next),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

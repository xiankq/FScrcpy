import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/core/control/remote_display_settings.dart';
import 'package:scrcpy_connect/core/control/control_capabilities_provider.dart';
import 'package:scrcpy_connect/core/control/video_quality_policy.dart';
import 'package:scrcpy_connect/core/control/video_quality_provider.dart';
import 'package:scrcpy_connect/core/devices/models/device_snapshot.dart';
import 'package:scrcpy_connect/core/settings/settings_capabilities_provider.dart';
import 'package:scrcpy_connect/core/settings/models/preferences.dart';
import 'package:scrcpy_connect/core/settings/preferences_notifier.dart';
import 'package:scrcpy_connect/pages/control/settings/widgets/quality_option_row.dart';
import 'package:scrcpy_connect/pages/control/settings/widgets/screen_ratio_picker.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/widgets/action_row.dart';
import 'package:scrcpy_connect/widgets/choice_picker.dart';
import 'package:scrcpy_connect/widgets/content.dart';
import 'package:scrcpy_connect/widgets/dialogs.dart';
import 'package:scrcpy_connect/widgets/grouped_list.dart';
import 'package:scrcpy_connect/widgets/list_icon_badge.dart';
import 'package:scrcpy_connect/widgets/page_frame.dart';
import 'package:scrcpy_connect/widgets/section_title.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';
import 'package:scrcpy_connect/styles/locale.dart';

Map<int, String> _clarity(AppLocalizations l10n) => {
  320: l10n.controlClarity320,
  720: l10n.controlClarity720,
  1080: l10n.controlClarity1080,
  1920: l10n.controlClarity1920,
  0: l10n.controlOriginalQuality,
};

Map<int, String> _frameRates(AppLocalizations l10n) => {
  30: '30 FPS',
  60: '60 FPS',
  90: '90 FPS',
  120: '120 FPS',
  0: l10n.controlOriginalQuality,
};

/// 画面格式只有提示、没有选项：只在画面可能打不开时说明原因；可用但尚未实测时
/// 打开画面就会核验，不提示。
String? _codecReason(AppLocalizations l10n, VideoCodecOption? option) {
  if (option == null) return l10n.controlCodecUnknown;
  if (option.encoders.isEmpty) return l10n.controlCodecNoEncoder;
  if (option.decoder.evidence == VideoDecoderEvidence.unavailable) {
    return l10n.controlCodecNoDecoder;
  }
  if (!option.available) return l10n.controlCodecUnverified;
  return null;
}

class ControlSettingsPage extends HookConsumerWidget {
  const ControlSettingsPage({super.key, required this.device});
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
    // 清晰度和帧率上限只来自本机偏好；手机能力查询只补充画面格式提示和正在使用的画面。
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
    final codec = deviceOptions?.codecs
        .where((item) => item.codec == current.codec)
        .firstOrNull;
    Future<void> apply(VideoQualityPatch patch) async {
      if (!ownsQuality() || applying.value) return;
      applying.value = true;
      final result = await performAction(
        context,
        () => quality.changeVideoQuality(device.id, patch),
      );
      if (!context.mounted || !ownsQuality()) return;
      applying.value = false;
      if (result != null) {
        applicationFailures.value = result.failures;
        if (result.failures.isNotEmpty) {
          feedback(
            context,
            context.l10n.controlSettingsPartiallyApplied(
              result.failures.length,
            ),
          );
        }
        await refresh();
      }
    }

    Future<void> choose(
      String title,
      Map<int, String> labels,
      int selected,
      String Function(int) fallback,
      VideoQualityPatch Function(int) patch,
    ) async {
      // 0 表示「原画」，固定排在最后；已保存的非标准值也列出并标为选中。
      final options = ({...labels.keys, selected}..remove(0)).toList()
        ..sort()
        ..add(0);
      final next = await showChoicePicker<int>(
        context: context,
        title: title,
        options: options,
        label: (option) => labels[option] ?? fallback(option),
        isSelected: (option) => option == selected,
      );
      if (next != null && next != selected && context.mounted) {
        await apply(patch(next));
      }
    }

    Widget toggle(
      String title,
      IconData icon,
      Color color,
      bool enabled,
      DevicePreferences Function(bool) change,
    ) => ConnectSwitchRow(
      title: Text(title),
      icon: icon,
      iconColor: color,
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
    return PageFrame(
      title: context.l10n.controlSettingsTitle,
      child: GroupedListView(
        padding: const EdgeInsets.fromLTRB(
          DesignTokens.componentPagePadding,
          0,
          DesignTokens.componentPagePadding,
          DesignTokens.spacingLg,
        ),
        children: [
          if (applying.value) const ContentLoadingIndicator(),
          for (final failure in applicationFailures.value)
            StateNote(context.l10n.controlSettingsWindowFailed(failure.name)),
          SettingsGroup(
            children: [
              QualityOptionRow(
                title: context.l10n.controlClarity,
                icon: LucideIcons.image,
                currentValue:
                    _clarity(context.l10n)[current.maxSize] ??
                    '${current.maxSize}P',
                onTap: applying.value
                    ? null
                    : () => choose(
                        context.l10n.controlClarity,
                        _clarity(context.l10n),
                        current.maxSize,
                        (size) => '${size}P',
                        (size) => VideoQualityPatch(maxSize: size),
                      ),
              ),
              QualityOptionRow(
                title: context.l10n.controlFrameRateLimit,
                icon: LucideIcons.gauge,
                currentValue:
                    _frameRates(context.l10n)[current.maxFps] ??
                    '${current.maxFps} FPS',
                onTap: applying.value
                    ? null
                    : () => choose(
                        context.l10n.controlFrameRateLimit,
                        _frameRates(context.l10n),
                        current.maxFps,
                        (fps) => '$fps FPS',
                        (fps) => VideoQualityPatch(maxFps: fps),
                      ),
              ),
            ],
          ),
          if (deviceOptions != null)
            if (_codecReason(context.l10n, codec) case final reason?)
              StateNote(reason),
          if (deviceOptions?.activeSessions case final sessions?
              when sessions.isNotEmpty) ...[
            SectionTitle(context.l10n.controlActiveScreens),
            SettingsGroup(
              children: [
                for (final stream in sessions)
                  ActionRow(
                    icon: LucideIcons.monitor,
                    color: FunctionTone.device,
                    title: stream.name,
                  ),
              ],
            ),
          ],
          SectionTitle(context.l10n.controlScreenAndPhone),
          SettingsGroup(
            children: [
              toggle(
                context.l10n.controlShowNavigationKeys,
                LucideIcons.panelBottom,
                FunctionTone.device,
                preferences.showNavigationBar ?? true,
                (next) => DevicePreferences(showNavigationBar: next),
              ),
              toggle(
                context.l10n.controlWakeOnStart,
                LucideIcons.sun,
                FunctionTone.display,
                preferences.wakeOnConnect ?? true,
                (next) => DevicePreferences(wakeOnConnect: next),
              ),
              toggle(
                context.l10n.controlSleepOnLastClose,
                LucideIcons.moon,
                FunctionTone.display,
                preferences.lockOnClose ?? false,
                (next) => DevicePreferences(lockOnClose: next),
              ),
              toggle(
                context.l10n.controlStayAwake,
                LucideIcons.coffee,
                FunctionTone.utility,
                preferences.stayAwake ?? false,
                (next) => DevicePreferences(stayAwake: next),
              ),
            ],
          ),
          SectionTitle(context.l10n.controlScreenLayout),
          SettingsGroup(
            children: [
              ActionRow(
                icon: LucideIcons.rectangleHorizontal,
                color: FunctionTone.device,
                title: context.l10n.controlAspectRatio,
                value: RemoteDisplaySettings(preferences).label,
                onTap: () =>
                    chooseScreenRatio(context, ref, device.id, preferences),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

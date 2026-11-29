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

const _clarity = {
  320: '320P（流畅）',
  720: '720P（均衡）',
  1080: '1080P（清晰）',
  1920: '1920P（超清）',
  0: '原画',
};

const _frameRates = {
  30: '30 FPS',
  60: '60 FPS',
  90: '90 FPS',
  120: '120 FPS',
  0: '原画',
};

/// 画面格式只有提示、没有选项：只在画面可能打不开时说明原因；可用但尚未实测时
/// 打开画面就会核验，不提示。
String? _codecReason(VideoCodecOption? option) {
  if (option == null) return '暂时无法确认手机支持哪些画面格式。';
  if (option.encoders.isEmpty) return '手机无法使用当前的画面格式，画面可能打不开。';
  if (option.decoder.evidence == VideoDecoderEvidence.unavailable) {
    return '本机无法播放当前的画面格式，画面可能打不开。';
  }
  if (!option.available) return '暂时无法确认本机能否播放当前的画面格式。';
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
          feedback(context, '设置已保存，${result.failures.length} 个画面未能应用。');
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
              failureMessage(error, fallback: '无法保存画面设置。请稍后重试。'),
            );
          }
        }
      },
    );
    return PageFrame(
      title: '画面与控制',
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
            StateNote('${failure.name} 的画面设置未能更新。请关闭该窗口后重新打开。'),
          SettingsGroup(
            children: [
              QualityOptionRow(
                title: '清晰度',
                icon: LucideIcons.image,
                currentValue:
                    _clarity[current.maxSize] ?? '${current.maxSize}P',
                onTap: applying.value
                    ? null
                    : () => choose(
                        '清晰度',
                        _clarity,
                        current.maxSize,
                        (size) => '${size}P',
                        (size) => VideoQualityPatch(maxSize: size),
                      ),
              ),
              QualityOptionRow(
                title: '帧率上限',
                icon: LucideIcons.gauge,
                currentValue:
                    _frameRates[current.maxFps] ?? '${current.maxFps} FPS',
                onTap: applying.value
                    ? null
                    : () => choose(
                        '帧率上限',
                        _frameRates,
                        current.maxFps,
                        (fps) => '$fps FPS',
                        (fps) => VideoQualityPatch(maxFps: fps),
                      ),
              ),
            ],
          ),
          if (deviceOptions != null)
            if (_codecReason(codec) case final reason?) StateNote(reason),
          if (deviceOptions?.activeSessions case final sessions?
              when sessions.isNotEmpty) ...[
            const SectionTitle('正在使用的画面'),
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
          const SectionTitle('画面与手机屏幕'),
          SettingsGroup(
            children: [
              toggle(
                '显示导航键',
                LucideIcons.panelBottom,
                FunctionTone.device,
                preferences.showNavigationBar ?? true,
                (next) => DevicePreferences(showNavigationBar: next),
              ),
              toggle(
                '新画面启动时点亮屏幕',
                LucideIcons.sun,
                FunctionTone.display,
                preferences.wakeOnConnect ?? true,
                (next) => DevicePreferences(wakeOnConnect: next),
              ),
              toggle(
                '关闭最后画面时熄屏',
                LucideIcons.moon,
                FunctionTone.display,
                preferences.lockOnClose ?? false,
                (next) => DevicePreferences(lockOnClose: next),
              ),
              toggle(
                '保持手机唤醒',
                LucideIcons.coffee,
                FunctionTone.utility,
                preferences.stayAwake ?? false,
                (next) => DevicePreferences(stayAwake: next),
              ),
            ],
          ),
          const SectionTitle('屏幕布局'),
          SettingsGroup(
            children: [
              ActionRow(
                icon: LucideIcons.rectangleHorizontal,
                color: FunctionTone.device,
                title: '屏幕比例',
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

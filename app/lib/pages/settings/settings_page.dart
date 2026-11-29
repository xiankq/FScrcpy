import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:scrcpy_connect/core/errors/failure_message.dart';
import 'package:scrcpy_connect/core/notifications/models/system_notice.dart';
import 'package:scrcpy_connect/core/platform/background_status_provider.dart';
import 'package:scrcpy_connect/core/platform/models/background_status.dart';
import 'package:scrcpy_connect/core/platform/platform_capabilities_provider.dart';
import 'package:scrcpy_connect/core/settings/models/preferences.dart';
import 'package:scrcpy_connect/core/settings/preferences_notifier.dart';
import 'package:scrcpy_connect/core/settings/settings_capabilities_provider.dart';
import 'package:scrcpy_connect/router/app_router.dart';
import 'package:scrcpy_connect/styles/generated/design_tokens.g.dart';
import 'package:scrcpy_connect/widgets/choice_picker.dart';
import 'package:scrcpy_connect/widgets/dialogs.dart';
import 'package:scrcpy_connect/widgets/form_controls.dart';
import 'package:scrcpy_connect/widgets/glass/glass_preferences.dart';
import 'package:scrcpy_connect/widgets/grouped_list.dart';
import 'package:scrcpy_connect/widgets/list_icon_badge.dart';
import 'package:scrcpy_connect/widgets/list_row.dart';
import 'package:scrcpy_connect/widgets/page_frame.dart';
import 'package:scrcpy_connect/widgets/section_title.dart';
import 'package:scrcpy_connect/widgets/state_note.dart';
import 'package:scrcpy_connect/widgets/system_notifications.dart';

import 'widgets/settings_row.dart';

class SettingsPage extends HookConsumerWidget {
  const SettingsPage({super.key, this.embedded = false});
  final bool embedded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final preferences = ref.watch(preferencesProvider);
    final settings = preferences.values;
    final owner = ref.watch(settingsManagementProvider);
    final controller = ref.watch(backgroundControlProvider);
    final background = ref.watch(backgroundStatusProvider);
    final alerts = useSystemNotifications(context, ref);
    useStream(alerts.changes);
    final infoReader = ref.watch(appInfoReaderProvider);
    final info = useFuture(useMemoized(infoReader, [infoReader]));
    final busy = useValueNotifier(false, [owner, controller, alerts]);
    useValueListenable(busy);

    bool current() =>
        context.mounted &&
        identical(owner, ref.read(settingsManagementProvider)) &&
        identical(controller, ref.read(backgroundControlProvider));

    Future<void> update(Future<void> Function() operation) async {
      if (busy.value) return;
      busy.value = true;
      try {
        await operation();
      } catch (error) {
        if (context.mounted && current()) {
          feedback(context, failureMessage(error, fallback: '无法保存设置。请重试。'));
        }
      } finally {
        if (current()) busy.value = false;
      }
    }

    Future<void> save(PreferenceChanges changes) =>
        ref.read(preferencesProvider.notifier).update(changes);

    // 用户打开提醒开关、被带去系统设置后，回到前台时再核对一次，允许了就替用户开启。
    final pendingAlert = useRef<SystemNotificationKind?>(null);

    Future<void> setAlert(bool enabled, {required bool isCall}) =>
        update(() async {
          final kind = isCall
              ? SystemNotificationKind.call
              : SystemNotificationKind.notification;
          if (enabled) {
            final permission = await alerts.ensurePermission(kind);
            if (!context.mounted || !current()) return;
            switch (permission) {
              case .granted:
                break;
              case .needsSettings:
                if (!await confirm(
                      context,
                      '系统没有允许提醒',
                      '在系统设置里允许邻接发送通知。回到邻接后会自动开启这项提醒。',
                      action: '去设置',
                    ) ||
                    !context.mounted ||
                    !current()) {
                  return;
                }
                if (await alerts.openSettings()) {
                  pendingAlert.value = kind;
                } else if (context.mounted && current()) {
                  feedback(context, '暂时无法打开系统通知设置。');
                }
                return;
              case .unavailable:
                final reason = alerts.status.reason;
                feedback(context, reason.isEmpty ? '系统暂未允许提醒。' : reason);
                return;
            }
          }
          await save(
            isCall
                ? PreferenceChanges(callAlerts: enabled)
                : PreferenceChanges(notificationAlerts: enabled),
          );
        });

    Future<void> setBackground(bool enabled) => update(() async {
      final result = await controller.requestBackground(
        enabled: enabled,
        askNotificationPermission: enabled,
      );
      if (!context.mounted || !current()) return;
      ref.invalidate(backgroundStatusProvider);
      if (enabled && (result.requested == false || result.stopped)) {
        feedback(context, '无法在后台保持连接。请让应用保持在前台。');
        return;
      }
      await save(PreferenceChanges(backgroundKeepAlive: enabled));
    });

    useEffect(() {
      final listener = AppLifecycleListener(
        onResume: () async {
          ref.invalidate(backgroundStatusProvider);
          final kind = pendingAlert.value;
          pendingAlert.value = null;
          if (kind == null) {
            alerts.refreshStatus();
            return;
          }
          final status = await alerts.refreshStatus();
          final channel = kind == .call
              ? status.callChannelEnabled
              : status.notificationChannelEnabled;
          if (status.permissionGranted == true && channel != false) {
            await setAlert(true, isCall: kind == .call);
          }
        },
      );
      return listener.dispose;
    }, [alerts, owner, controller]);

    final enabled = !busy.value && preferences.error == null;
    final status = background.value;
    final alertStatus = alerts.status;
    // 外观分段与标题同行；大字时放不下，移到行下方。
    final inlineAppearance =
        MediaQuery.textScalerOf(context)
            .scale(DesignTokens.typographyBodyFontSize) <=
        DesignTokens.typographyBodyFontSize * 1.3;
    final appearance = ConnectSegmentedControl<Appearance>(
      compact: inlineAppearance,
      options: const [
        (Appearance.system, '系统'),
        (Appearance.light, '浅色'),
        (Appearance.dark, '深色'),
      ],
      selected: settings.appearance,
      onSelected: enabled
          ? (next) => update(() => save(PreferenceChanges(appearance: next)))
          : null,
    );
    // 未选择过时使用本平台的默认档位，不单独提供「跟随平台」选项。
    final effectiveGlass = settings.glassEffects == GlassEffects.automatic
        ? platformGlassEffects(Theme.of(context).platform)
        : settings.glassEffects;
    Future<void> chooseGlassEffects() async {
      final selected = await showChoicePicker<GlassEffects>(
        context: context,
        title: '液态玻璃',
        options: const [
          GlassEffects.premium,
          GlassEffects.standard,
          GlassEffects.off,
        ],
        label: _glassEffectsLabel,
        isSelected: (mode) => effectiveGlass == mode,
      );
      if (selected == null || selected == effectiveGlass || !current()) {
        return;
      }
      await update(() => save(PreferenceChanges(glassEffects: selected)));
    }

    void openBackground() => const BackgroundRoute().push<void>(context);
    return PageFrame(
      root: embedded,
      title: '设置',
      child: GroupedListView(
        padding: const EdgeInsets.fromLTRB(
          DesignTokens.componentPagePadding,
          0,
          DesignTokens.componentPagePadding,
          DesignTokens.componentPagePadding,
        ),
        children: [
          if (preferences.error case final error?) StateNote(error),
          const SectionTitle('使用偏好', first: true),
          SettingsGroup(
            children: [
              if (inlineAppearance)
                SettingsRow(
                  icon: LucideIcons.sun,
                  color: FunctionTone.display,
                  title: '外观',
                  trailing: SizedBox(
                    width: _appearanceSegmentsWidth,
                    child: appearance,
                  ),
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SettingsRow(
                      icon: LucideIcons.sun,
                      color: FunctionTone.display,
                      title: '外观',
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        tileRowSeparatorIndent,
                        0,
                        DesignTokens.componentListRowPadding,
                        DesignTokens.spacingMd,
                      ),
                      child: appearance,
                    ),
                  ],
                ),
              SettingsRow(
                icon: LucideIcons.droplet,
                color: FunctionTone.display,
                title: '液态玻璃',
                value: _glassEffectsLabel(effectiveGlass),
                onTap: enabled ? chooseGlassEffects : null,
              ),
              SettingsRow(
                icon: LucideIcons.coffee,
                title: '后台保持',
                enabled: status?.supported != false || _runsInTray(status),
                // 桌面没有开关：关闭主窗口后进程留在托盘或菜单栏，一直保持。
                value: status?.supported == false
                    ? _runsInTray(status)
                          ? '始终保持'
                          : '不支持'
                    : null,
                trailing: status?.supported == false
                    ? null
                    : ConnectSwitch(
                        value: settings.backgroundKeepAlive,
                        onChanged:
                            enabled &&
                                status?.supported == true &&
                                (status!.canRequest ||
                                    settings.backgroundKeepAlive)
                            ? setBackground
                            : null,
                      ),
              ),
              SettingsRow(
                icon: LucideIcons.bell,
                color: FunctionTone.notification,
                title: '通知提醒',
                trailing: ConnectSwitch(
                  value: settings.notificationAlerts,
                  onChanged:
                      enabled &&
                          (alertStatus.supported || settings.notificationAlerts)
                      ? (value) => setAlert(value, isCall: false)
                      : null,
                ),
              ),
              SettingsRow(
                icon: LucideIcons.phone,
                color: FunctionTone.connection,
                title: '来电提醒',
                trailing: ConnectSwitch(
                  value: settings.callAlerts,
                  onChanged:
                      enabled && (alertStatus.supported || settings.callAlerts)
                      ? (value) => setAlert(value, isCall: true)
                      : null,
                ),
              ),
              SettingsRow(
                icon: LucideIcons.shieldCheck,
                title: '后台运行',
                onTap: openBackground,
              ),
            ],
          ),
          const SectionTitle('本机数据'),
          SettingsGroup(
            children: [
              SettingsRow(
                icon: LucideIcons.hardDrive,
                color: FunctionTone.media,
                title: '媒体暂存',
                onTap: () => const MediaCacheRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.archive,
                color: FunctionTone.archive,
                title: '设备记录与恢复',
                onTap: () => const DataPreferencesRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.keyRound,
                color: FunctionTone.connection,
                title: '授权密钥',
                onTap: () => const AdbIdentityRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.scrollText,
                title: '运行日志',
                onTap: () => const RuntimeLogsRoute().push<void>(context),
              ),
              SettingsRow(
                icon: LucideIcons.info,
                title: '关于与更新',
                value: info.data?.version,
                onTap: () => const AppUpdatesRoute().push<void>(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

String _glassEffectsLabel(GlassEffects mode) => switch (mode) {
  GlassEffects.automatic || GlassEffects.premium => '极致',
  GlassEffects.standard => '标准',
  GlassEffects.off => '关闭',
};

/// 行尾外观分段宽度：三个两字标签的紧凑分段。
const _appearanceSegmentsWidth = 156.0;

bool _runsInTray(BackgroundStatus? status) =>
    const {'macos', 'windows', 'linux'}.contains(status?.platform);

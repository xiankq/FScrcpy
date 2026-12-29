import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/styles/generated/design_tokens.g.dart';

/// 画面工具的一组动作：桌面窗口的顶部工具条和手机、平板的把手面板共用。
/// 动作为空表示当前不可用。
@immutable
class RemoteTools {
  const RemoteTools({
    required this.onExit,
    required this.deviceLabel,
    this.connectionLabel,
    this.independent = false,
    this.phoneScreenOff = false,
    this.keyboardActive = false,
    this.onScreenOff,
    this.onWorkbench,
    this.onLock,
    this.onScreenshot,
    this.onConvert,
    this.onMoveToPhone,
    this.onKeyboard,
    this.onRotate,
    this.onRefresh,
    this.readOnly = false,
    this.onSwitchWindow,
    this.onQuality,
  });

  final VoidCallback onExit;
  final VoidCallback? onWorkbench;
  final String deviceLabel;
  final String? connectionLabel;
  final bool independent;
  final bool readOnly;
  final VoidCallback? onRefresh;

  /// 手机屏幕已由主控关闭，画面仍在播放。
  final bool phoneScreenOff;

  /// 正在用本机输入法。
  final bool keyboardActive;
  final VoidCallback? onScreenOff, onLock, onScreenshot, onConvert;
  final VoidCallback? onMoveToPhone, onKeyboard, onRotate, onSwitchWindow;

  /// 从给定控件展开清晰度选项。
  final Future<void> Function(BuildContext anchor)? onQuality;

  RemoteToolItem screenOffTool(AppLocalizations l10n) => RemoteToolItem(
    icon: phoneScreenOff ? LucideIcons.sun : LucideIcons.monitorOff,
    label: phoneScreenOff
        ? l10n.controlPhoneScreenOn
        : l10n.controlPhoneScreenOff,
    onPressed: onScreenOff,
  );

  RemoteToolItem lockTool(AppLocalizations l10n) => RemoteToolItem(
    icon: LucideIcons.lock,
    label: l10n.controlSleep,
    onPressed: onLock,
  );

  RemoteToolItem screenshotTool(AppLocalizations l10n) => RemoteToolItem(
    icon: LucideIcons.camera,
    label: l10n.controlScreenshot,
    onPressed: onScreenshot,
  );

  RemoteToolItem windowTool(AppLocalizations l10n) => independent
      ? RemoteToolItem(
          icon: AppIcons.navigationDevices,
          label: l10n.controlMoveToPhoneScreen,
          onPressed: onMoveToPhone,
        )
      : RemoteToolItem(
          icon: LucideIcons.appWindow,
          label: l10n.controlConvertToAppWindow,
          onPressed: onConvert,
        );

  RemoteToolItem refreshTool(AppLocalizations l10n) => RemoteToolItem(
    icon: AppIcons.refresh,
    label: l10n.controlVideoRetry,
    onPressed: onRefresh,
  );

  RemoteToolItem rotateTool(AppLocalizations l10n) => RemoteToolItem(
    icon: LucideIcons.rotateCw,
    label: l10n.controlRotate,
    onPressed: onRotate,
  );

  RemoteToolItem? switchTool(AppLocalizations l10n) => onSwitchWindow == null
      ? null
      : RemoteToolItem(
          icon: LucideIcons.layoutGrid,
          label: l10n.controlSwitchWindow,
          onPressed: onSwitchWindow,
        );
}

@immutable
class RemoteToolItem {
  const RemoteToolItem({
    required this.icon,
    required this.label,
    this.onPressed,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
}

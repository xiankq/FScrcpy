import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:fscrcpy/core/settings/app_locale.dart';

part 'background_status.freezed.dart';
part 'background_status.g.dart';

/// 谁停止了后台保持：用户在系统通知里停止，或系统结束了服务／进程。
enum BackgroundStopReason { user, system }

@freezed
abstract class BackgroundStatus with _$BackgroundStatus {
  // Freezed 将构造器上的序列化选项转给生成类。
  // ignore: invalid_annotation_target
  @JsonSerializable(checked: true)
  const factory BackgroundStatus({
    @Default(false) bool supported,
    @Default(false) bool canRequest,
    @Default(false) bool running,
    @Default(false) bool stopped,
    BackgroundStopReason? stopReason,

    /// 电池优化或「限制后台」生效；null 表示宿主没有这项事实。
    bool? batteryRestricted,

    /// 宿主能直接打开厂商的自启动管理页。
    @Default(false) bool autostartSettings,
    bool? connectionRequested,
    bool? audioRequested,
    bool? mediaPlaybackReady,
    bool? notificationPermission,
    bool? requested,
    String? platform,

    /// 宿主未能启动后台保持（系统拒绝前台服务等）。
    bool? failed,
  }) = _BackgroundStatus;
  const BackgroundStatus._();

  factory BackgroundStatus.fromJson(Map<String, dynamic> json) =>
      _$BackgroundStatusFromJson(json);

  /// 宿主只报告事实；标题和说明在读取时按当前界面语言生成，
  /// 应用内选的语言和系统语言不同、或状态读取后切换了语言时都一致。
  String get title => switch (platform) {
    'ios' => l10n.sysBackgroundIosTitle,
    'macos' || 'windows' || 'linux' => l10n.sysBackgroundDesktopTitle,
    null || 'android' when supported =>
      running
          ? l10n.sysBackgroundAndroidTitleRunning
          : stopped
          ? l10n.sysBackgroundAndroidTitleStopped
          : failed ?? false
          ? l10n.sysBackgroundAndroidTitleRestricted
          : connectionRequested ?? false
          ? l10n.sysBackgroundAndroidTitleStarting
          : l10n.sysBackgroundAndroidTitleIdle,
    null || 'android' => l10n.sysBackgroundDefaultTitle,
    _ => l10n.sysBackgroundUnknownTitle,
  };

  String get reason {
    final battery = batteryRestricted ?? false;
    return switch (platform) {
      'ios' => l10n.sysBackgroundIosReason,
      'macos' => l10n.sysBackgroundMacosReason,
      'windows' => l10n.sysBackgroundWindowsReason,
      'linux' => l10n.sysBackgroundLinuxReason,
      null || 'android' when supported => switch (stopReason) {
        BackgroundStopReason.user => l10n.sysBackgroundAndroidReasonUser,
        BackgroundStopReason.system when battery =>
          l10n.sysBackgroundAndroidReasonSystemBattery,
        BackgroundStopReason.system => l10n.sysBackgroundAndroidReasonSystem,
        null when failed ?? false => l10n.sysBackgroundAndroidReasonFailure,
        null when running && battery =>
          l10n.sysBackgroundAndroidReasonRunningBattery,
        null when running => l10n.sysBackgroundAndroidReasonRunning,
        null when connectionRequested ?? false =>
          l10n.sysBackgroundAndroidReasonRequested,
        null => l10n.sysBackgroundAndroidReasonOff,
      },
      null || 'android' => l10n.sysBackgroundDefaultReason,
      _ => l10n.sysBackgroundUnknownReason,
    };
  }
}

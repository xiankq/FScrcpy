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
    @Default('') String title,
    @Default('') String reason,
  }) = _BackgroundStatus;

  /// Android 宿主只报告事实；标题和说明按当前界面语言在这里生成，
  /// 这样应用内选的语言和系统语言不同时也一致。
  factory BackgroundStatus.fromJson(Map<String, dynamic> json) =>
      _described(_$BackgroundStatusFromJson(json));
}

BackgroundStatus _described(BackgroundStatus facts) {
  if (!facts.supported) {
    return facts.copyWith(
      title: l10n.sysBackgroundDefaultTitle,
      reason: l10n.sysBackgroundDefaultReason,
    );
  }
  final failed = facts.failed ?? false;
  final requested = facts.connectionRequested ?? false;
  final battery = facts.batteryRestricted ?? false;
  return facts.copyWith(
    title: facts.running
        ? l10n.sysBackgroundAndroidTitleRunning
        : facts.stopped
        ? l10n.sysBackgroundAndroidTitleStopped
        : failed
        ? l10n.sysBackgroundAndroidTitleRestricted
        : requested
        ? l10n.sysBackgroundAndroidTitleStarting
        : l10n.sysBackgroundAndroidTitleIdle,
    reason: switch (facts.stopReason) {
      BackgroundStopReason.user => l10n.sysBackgroundAndroidReasonUser,
      BackgroundStopReason.system when battery =>
        l10n.sysBackgroundAndroidReasonSystemBattery,
      BackgroundStopReason.system => l10n.sysBackgroundAndroidReasonSystem,
      null when failed => l10n.sysBackgroundAndroidReasonFailure,
      null when facts.running && battery =>
        l10n.sysBackgroundAndroidReasonRunningBattery,
      null when facts.running => l10n.sysBackgroundAndroidReasonRunning,
      null when requested => l10n.sysBackgroundAndroidReasonRequested,
      null => l10n.sysBackgroundAndroidReasonOff,
    },
  );
}

import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:scrcpy_connect/core/settings/app_locale.dart';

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
    @Default('系统后台条件') String title,
    @Default('尚未确认本机后台能力。请保持 App 在前台，并核对活动的实际状态。') String reason,
  }) = _BackgroundStatus;

  /// 宿主没有给出标题或说明时，按当前界面语言补默认文案。
  factory BackgroundStatus.fromJson(Map<String, dynamic> json) =>
      _$BackgroundStatusFromJson({
        'title': l10n.sysBackgroundDefaultTitle,
        'reason': l10n.sysBackgroundDefaultReason,
        ...json,
      });
}

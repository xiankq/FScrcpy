import 'package:fscrcpy/core/settings/app_text.dart';

enum SystemNotificationKind { notification, call }

/// 申请系统提醒权限的结果。
enum AlertPermission {
  /// 系统允许，且对应的提醒渠道没有被关闭。
  granted,

  /// 系统没有允许，也不会再弹出申请框；用户要在系统设置里打开。
  needsSettings,

  /// 这台主控不能显示系统提醒。
  unavailable,
}

const systemNotificationIdMin = 100000;
const systemNotificationIdMax = 199999;

class SystemNotificationStatus {
  const SystemNotificationStatus({
    this.supported = false,
    this.permissionGranted,
    this.notificationChannelEnabled,
    this.callChannelEnabled,
    this.canRequest = false,
    this.canOpenSettings = false,
    this.reason,
  });
  final bool supported;
  final bool? permissionGranted;
  final bool? notificationChannelEnabled;
  final bool? callChannelEnabled;
  final bool canRequest;
  final bool canOpenSettings;

  bool allows(SystemNotificationKind kind) =>
      supported &&
      permissionGranted == true &&
      (kind == .call ? callChannelEnabled : notificationChannelEnabled) !=
          false;

  /// 给用户看的说明；没有可说明的情况时为 null。
  final AppText? reason;
}

class SystemNotice {
  const SystemNotice({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.payload,
  });
  final int id;
  final SystemNotificationKind kind;
  final String title;
  final String body;
  final String payload;
}

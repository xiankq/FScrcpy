import 'package:flutter/widgets.dart';
import 'package:fscrcpy/core/devices/device_notifications.dart';
import 'package:fscrcpy/core/errors/failure_message.dart';
import 'package:fscrcpy/core/errors/request_failure.dart';
import 'package:fscrcpy/router/navigation.dart';
import 'package:fscrcpy/styles/locale.dart';
import 'package:fscrcpy/widgets/dialogs.dart';

/// 在手机上打开一条通知，并接上手机屏幕继续处理。通知卡片和系统提醒共用。
///
/// 没有打开时说明原因并返回 false。[current] 在等待期间核对发起处是否仍有效。
Future<bool> openPhoneNotification(
  BuildContext context,
  DeviceNotifications notifications, {
  required String deviceId,
  required String notificationId,
  required bool Function() current,
}) async {
  try {
    final result = await notifications.openNotification(
      deviceId,
      notificationId,
    );
    if (!context.mounted || !current()) return true;
    if (!result.located) {
      feedback(context, context.l10n.pagesNotificationOriginalMissing);
    }
  } catch (error) {
    if (!context.mounted || !current()) return true;
    feedback(
      context,
      failureMessage(
        error,
        fallback: context.l10n.pagesNotificationOpenOnPhoneFailed,
      ),
    );
    // 手机锁着时仍打开屏幕，让用户在画面里解锁。
    if (error is! RequestFailure || error.code != 'authentication_required') {
      return false;
    }
  }
  await openRemoteRoute(context, deviceId: deviceId);
  return true;
}

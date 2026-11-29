import 'package:scrcpy_connect/core/control/models/video_session.dart';
import 'package:scrcpy_connect/core/control/remote_control.dart';
import 'package:scrcpy_connect/core/media/video_sessions.dart';

/// [Android 休眠键](https://developer.android.com/reference/android/view/KeyEvent#KEYCODE_SLEEP)。
const _keycodeSleep = 223;

/// 「关闭最后画面时熄屏」的唯一关口，页面内关闭、系统关闭窗口和工作台关闭窗口都经过这里。
/// 调用方确认用户开启了该偏好且状态已核验，并在停止会话之前调用：
/// 停止后这台手机可能已没有控制通道。
final class LastScreenSleep {
  const LastScreenSleep({required this.control, required this.videos});

  final RemoteControl control;
  final VideoSessions videos;

  /// 被关闭的画面是这台设备唯一的活跃画面（暂停或在后台的也算）且捕获仍在运行时，
  /// 向它发送休眠键并返回 true。是否还有其他画面以会话所有者的清单为准，
  /// 它覆盖所有系统窗口和引擎。读取或发送失败原样抛出，调用方仍须继续停止会话。
  Future<bool> sleepIfLast(
    String deviceId,
    bool Function(VideoSessionSnapshot session) closing,
  ) async {
    final active = [
      for (final view in await videos.readVideoSessions(deviceId: deviceId))
        if (view.deviceId == deviceId &&
            !view.session.recordOnly &&
            view.session.status != .stopping &&
            view.session.live)
          view.session,
    ];
    if (active.length != 1 || !closing(active.single)) return false;
    final session = active.single;
    if (session.status != .streaming && session.status != .paused) {
      return false;
    }
    for (final action in [ControlKeyAction.down, ControlKeyAction.up]) {
      await control.sendControl(
        ControlTarget(
          sessionId: session.sessionId,
          captureGeneration: session.captureGeneration,
        ),
        ControlAction.key(_keycodeSleep, action: action),
      );
    }
    return true;
  }
}

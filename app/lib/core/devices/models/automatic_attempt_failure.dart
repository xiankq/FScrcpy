/// 一次自动重连尝试的失败，只交给诊断；用户可见的状态仍以设备记录为准。
final class AutomaticAttemptFailure {
  const AutomaticAttemptFailure({
    required this.deviceId,
    required this.error,
    required this.stage,
    required this.retrying,
    this.cleanupUnconfirmed = false,
  });

  final String deviceId;

  /// 原始失败；诊断只取其中的错误码和类型，不写异常正文。
  final Object error;

  /// 失败所在阶段：`prepare`（选择身份、等待上一条连接收尾）、`open`（拨号与握手）、
  /// `verify`（核对设备身份）、`admit`（恢复上次残留、准入）。
  final String stage;

  /// 连接意图是否保留：true 时按退避继续自动尝试，false 时暂停等用户处理。
  final bool retrying;

  /// 本次候选连接的回收也没有确认完成。
  final bool cleanupUnconfirmed;
}

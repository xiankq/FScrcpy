import 'package:fscrcpy/core/settings/app_text.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:fscrcpy/core/devices/models/device_setup_receipt.dart';

part 'usb_setup_state.freezed.dart';

enum UsbSetupPhase {
  idle,
  checking,

  /// 主控公钥已提交，手机正在显示「允许 USB 调试吗？」，等用户点「允许」。
  awaitingApproval,
  cancelling,
  completed,
  cancelled,
  failed,

  /// 握手已向手机提交主控公钥，但手机上没有点「允许」（拒绝、未处理或超时）。
  authorizationRequired,
  cleanupRequired,
}

@freezed
abstract class UsbSetupState with _$UsbSetupState {
  const UsbSetupState._();
  const factory UsbSetupState({
    @Default(UsbSetupPhase.idle) UsbSetupPhase phase,
    UsbSetupResult? result,
    AppText? message,
  }) = _UsbSetupState;

  bool get hasPendingAttempt => switch (phase) {
    .checking || .awaitingApproval || .cancelling || .cleanupRequired => true,
    _ => false,
  };
}

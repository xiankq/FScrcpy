#ifndef RUNNER_DESKTOP_DROP_H_
#define RUNNER_DESKTOP_DROP_H_

#include <flutter/binary_messenger.h>
#include <flutter/encodable_value.h>
#include <flutter/method_channel.h>
#include <windows.h>

#include <memory>

// 注册 com.fscrcpy.app/desktop_drop：接收从资源管理器等拖进窗口的本地文件和文件夹，
// 是否接收由 Dart 决定。主窗口对 Dart 报告为 0；手机窗口由 Dart 用 HWND 登记。
// 线程必须先调用 OleInitialize。
class DesktopDrop {
 public:
  DesktopDrop(flutter::BinaryMessenger* messenger, HWND main_window);
  ~DesktopDrop();

 private:
  // 登记过的窗口各持一份，窗口晚于本对象销毁时仍可用。
  std::shared_ptr<flutter::MethodChannel<flutter::EncodableValue>> channel_;
};

#endif  // RUNNER_DESKTOP_DROP_H_

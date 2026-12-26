#ifndef RUNNER_BACKGROUND_TRAY_H_
#define RUNNER_BACKGROUND_TRAY_H_

#include <flutter/binary_messenger.h>
#include <windows.h>

// 已有 FScrcpy 在运行时返回 true，并请它显示主窗口；调用方应直接退出。
// 互斥体在进程结束前一直持有。
bool ActivateRunningInstance();

// 主窗口关闭时隐藏到通知区域，进程继续运行；托盘菜单的「退出 FScrcpy」经 Dart 同意后才结束。
// 同时注册 com.fscrcpy.app/desktop_tray，由 Dart 给出菜单里按设备分组的条目。
void InstallBackgroundTray(HWND window, flutter::BinaryMessenger* messenger);

#endif  // RUNNER_BACKGROUND_TRAY_H_

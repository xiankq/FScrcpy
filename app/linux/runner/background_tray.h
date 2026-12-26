#ifndef RUNNER_BACKGROUND_TRAY_H_
#define RUNNER_BACKGROUND_TRAY_H_

#include <flutter_linux/flutter_linux.h>
#include <gtk/gtk.h>

// 系统有 AppIndicator 库时放一个托盘图标，主窗口关闭改为隐藏，进程继续运行；
// 托盘菜单的「退出 FScrcpy」经 Dart 同意后才退出。没有该库时保持原来的关闭即退出。
// 有托盘时注册 com.fscrcpy.app/desktop_tray，由 Dart 给出菜单里按设备分组的条目。
// 必须在视图实现之前调用：Flutter 实现视图时才接管关闭事件，这里要先拿到它。
void install_background_tray(GtkWindow* window, FlBinaryMessenger* messenger,
                             const gchar* icon_theme_path);

#endif  // RUNNER_BACKGROUND_TRAY_H_

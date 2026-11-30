#ifndef RUNNER_BACKGROUND_TRAY_H_
#define RUNNER_BACKGROUND_TRAY_H_

#include <gtk/gtk.h>

// 系统有 AppIndicator 库时放一个托盘图标，主窗口关闭改为隐藏，进程继续运行；
// 托盘菜单的「退出 FScrcpy」才真正退出。没有该库时保持原来的关闭即退出。
void install_background_tray(GApplication* application, GtkWindow* window,
                             const gchar* icon_theme_path);

#endif  // RUNNER_BACKGROUND_TRAY_H_

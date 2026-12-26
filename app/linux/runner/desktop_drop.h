#ifndef RUNNER_DESKTOP_DROP_H_
#define RUNNER_DESKTOP_DROP_H_

#include <flutter_linux/flutter_linux.h>

// 注册 com.fscrcpy.app/desktop_drop：接收从文件管理器等拖进窗口的本地文件和文件夹，
// 是否接收由 Dart 决定。view 是主窗口的视图，对 Dart 报告为 0；
// 手机窗口由 Dart 用 GtkWindow 地址登记。
void register_desktop_drop(FlView* view);

#endif  // RUNNER_DESKTOP_DROP_H_

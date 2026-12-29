#ifndef FLUTTER_MY_APPLICATION_H_
#define FLUTTER_MY_APPLICATION_H_

#include <gtk/gtk.h>

G_DECLARE_FINAL_TYPE(MyApplication,
                     my_application,
                     MY,
                     APPLICATION,
                     GtkApplication)

/** my_application_new：创建基于 Flutter 的应用，返回新的 MyApplication。 */
MyApplication* my_application_new();

/** 应用显示名，按系统语言取自 localized_strings.cc 的表。 */
const char* app_display_name();

// 请求到达时窗口可能已经关闭，只在现存窗口中匹配地址。
GtkWindow* find_desktop_window(gint64 address);

#endif  // FLUTTER_MY_APPLICATION_H_

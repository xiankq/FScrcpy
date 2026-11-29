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

/** 应用显示名：系统首选语言为中文时用中文名，其他语言用英文名。 */
const char* app_display_name();

/** 系统首选语言是否为中文。 */
gboolean app_prefers_chinese();

#endif  // FLUTTER_MY_APPLICATION_H_

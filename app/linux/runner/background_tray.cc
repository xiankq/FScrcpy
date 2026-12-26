#include "background_tray.h"

#include <dlfcn.h>

#include "localized_strings.h"
#include "my_application.h"

namespace {

// libayatana-appindicator / libappindicator 的 C 接口，运行时加载，不作为安装包依赖。
using IndicatorNew = gpointer (*)(const gchar*, const gchar*, int);
using IndicatorSetStatus = void (*)(gpointer, int);
using IndicatorSetMenu = void (*)(gpointer, GtkMenu*);
using IndicatorSetString = void (*)(gpointer, const gchar*);
using IndicatorSetTarget = void (*)(gpointer, GtkWidget*);
constexpr int kCategoryApplicationStatus = 0;
constexpr int kStatusActive = 1;
constexpr char kItemIdKey[] = "id";

struct Tray {
  GtkWindow* window;
  FlMethodChannel* channel;
  gpointer indicator;
  IndicatorSetMenu set_menu;
  IndicatorSetTarget set_target;
  // 下一次关闭事件来自「退出」，要交给 Flutter 而不是隐藏窗口。
  bool quitting;
};

void show_main(GtkMenuItem*, gpointer data) {
  auto* tray = static_cast<Tray*>(data);
  gtk_widget_show(GTK_WIDGET(tray->window));
  gtk_window_present(tray->window);
}

void quit(GtkMenuItem*, gpointer data) {
  auto* tray = static_cast<Tray*>(data);
  tray->quitting = true;
  // Flutter 收到主窗口的关闭事件后询问 Dart，同意时结束整个应用，包括仍开着的远控窗口。
  gtk_window_close(tray->window);
}

gboolean hide_on_close(GtkWidget* widget, GdkEvent*, gpointer data) {
  auto* tray = static_cast<Tray*>(data);
  if (tray->quitting) {
    // 只放行这一次；Dart 取消退出后，关闭按钮仍是隐藏。
    tray->quitting = false;
    return FALSE;
  }
  gtk_widget_hide(widget);
  return TRUE;
}

void select_item(GtkMenuItem* item, gpointer data) {
  g_autoptr(FlValue) arguments = fl_value_new_map();
  fl_value_set_string_take(
      arguments, "id",
      fl_value_new_string(static_cast<const gchar*>(
          g_object_get_data(G_OBJECT(item), kItemIdKey))));
  fl_method_channel_invoke_method(static_cast<Tray*>(data)->channel, "select",
                                  arguments, nullptr, nullptr, nullptr);
}

const gchar* string_field(FlValue* map, const gchar* name) {
  FlValue* value = fl_value_get_type(map) == FL_VALUE_TYPE_MAP
                       ? fl_value_lookup_string(map, name)
                       : nullptr;
  return value != nullptr && fl_value_get_type(value) == FL_VALUE_TYPE_STRING
             ? fl_value_get_string(value)
             : "";
}

// 字段缺失或类型不符时返回空指针。
FlValue* list_field(FlValue* map, const gchar* name) {
  FlValue* value = map != nullptr && fl_value_get_type(map) == FL_VALUE_TYPE_MAP
                       ? fl_value_lookup_string(map, name)
                       : nullptr;
  return value != nullptr && fl_value_get_type(value) == FL_VALUE_TYPE_LIST
             ? value
             : nullptr;
}

GtkWidget* group_menu(Tray* tray, FlValue* items) {
  GtkWidget* menu = gtk_menu_new();
  const size_t count = items == nullptr ? 0 : fl_value_get_length(items);
  for (size_t i = 0; i < count; i++) {
    FlValue* item = fl_value_get_list_value(items, i);
    const gchar* id = string_field(item, "id");
    const gchar* title = string_field(item, "title");
    GtkWidget* entry;
    if (*id == '\0' && g_str_equal(title, "-")) {
      entry = gtk_separator_menu_item_new();
    } else {
      // with_label 不解析快捷键标记，标题里的下划线原样显示。
      entry = gtk_menu_item_new_with_label(title);
      g_object_set_data_full(G_OBJECT(entry), kItemIdKey, g_strdup(id), g_free);
      g_signal_connect(entry, "activate", G_CALLBACK(select_item), tray);
    }
    gtk_menu_shell_append(GTK_MENU_SHELL(menu), entry);
  }
  return menu;
}

// 重建整个菜单并交给托盘。条目由 Dart 整体替换，不逐项对比增删。
void build_menu(Tray* tray, FlValue* groups) {
  GtkWidget* menu = gtk_menu_new();
  // 菜单文字跟随系统语言，见 localized_strings.cc。
  const LocalizedStrings* strings = app_localized_strings();
  GtkWidget* show = gtk_menu_item_new_with_label(strings->tray_show);
  GtkWidget* exit = gtk_menu_item_new_with_label(strings->tray_quit);
  g_signal_connect(show, "activate", G_CALLBACK(show_main), tray);
  g_signal_connect(exit, "activate", G_CALLBACK(quit), tray);
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), show);
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), gtk_separator_menu_item_new());
  const size_t count = groups == nullptr ? 0 : fl_value_get_length(groups);
  for (size_t i = 0; i < count; i++) {
    FlValue* group = fl_value_get_list_value(groups, i);
    GtkWidget* entry =
        gtk_menu_item_new_with_label(string_field(group, "title"));
    gtk_menu_item_set_submenu(GTK_MENU_ITEM(entry),
                              group_menu(tray, list_field(group, "items")));
    gtk_menu_shell_append(GTK_MENU_SHELL(menu), entry);
  }
  if (count > 0) {
    gtk_menu_shell_append(GTK_MENU_SHELL(menu), gtk_separator_menu_item_new());
  }
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), exit);
  gtk_widget_show_all(menu);
  tray->set_menu(tray->indicator, GTK_MENU(menu));
  // 支持中键的托盘里，中键直接显示主窗口。
  if (tray->set_target != nullptr) tray->set_target(tray->indicator, show);
}

void handle_method(FlMethodChannel*, FlMethodCall* call, gpointer data) {
  auto* tray = static_cast<Tray*>(data);
  const gchar* method = fl_method_call_get_name(call);
  if (g_str_equal(method, "update")) {
    build_menu(tray, list_field(fl_method_call_get_args(call), "groups"));
  } else {
    fl_method_call_respond_not_implemented(call, nullptr);
    return;
  }
  fl_method_call_respond_success(call, nullptr, nullptr);
}

void* open_library() {
  static const char* const kNames[] = {"libayatana-appindicator3.so.1",
                                       "libappindicator3.so.1"};
  for (const char* name : kNames) {
    if (void* library = dlopen(name, RTLD_NOW | RTLD_LOCAL)) return library;
  }
  return nullptr;
}

}  // namespace

void install_background_tray(GtkWindow* window, FlBinaryMessenger* messenger,
                             const gchar* icon_theme_path) {
  void* library = open_library();
  if (library == nullptr) {
    g_message("AppIndicator is unavailable; closing the window quits.");
    return;
  }
  auto indicator_new =
      reinterpret_cast<IndicatorNew>(dlsym(library, "app_indicator_new"));
  auto set_status = reinterpret_cast<IndicatorSetStatus>(
      dlsym(library, "app_indicator_set_status"));
  auto set_menu = reinterpret_cast<IndicatorSetMenu>(
      dlsym(library, "app_indicator_set_menu"));
  auto set_title = reinterpret_cast<IndicatorSetString>(
      dlsym(library, "app_indicator_set_title"));
  auto set_theme_path = reinterpret_cast<IndicatorSetString>(
      dlsym(library, "app_indicator_set_icon_theme_path"));
  auto set_target = reinterpret_cast<IndicatorSetTarget>(
      dlsym(library, "app_indicator_set_secondary_activate_target"));
  if (indicator_new == nullptr || set_status == nullptr ||
      set_menu == nullptr) {
    g_message("AppIndicator is incomplete; closing the window quits.");
    dlclose(library);
    return;
  }

  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  // 进程存活期间一直使用，不释放。
  auto* tray = new Tray{
      window,
      fl_method_channel_new(messenger, "com.fscrcpy.app/desktop_tray",
                            FL_METHOD_CODEC(codec)),
      nullptr,
      set_menu,
      set_target,
      false};
  tray->indicator =
      indicator_new(APPLICATION_ID, APPLICATION_ID, kCategoryApplicationStatus);
  if (set_theme_path != nullptr && icon_theme_path != nullptr) {
    set_theme_path(tray->indicator, icon_theme_path);
  }
  if (set_title != nullptr) set_title(tray->indicator, app_display_name());
  build_menu(tray, nullptr);
  set_status(tray->indicator, kStatusActive);

  g_signal_connect(window, "delete-event", G_CALLBACK(hide_on_close), tray);
  fl_method_channel_set_method_call_handler(tray->channel, handle_method, tray,
                                            nullptr);
}

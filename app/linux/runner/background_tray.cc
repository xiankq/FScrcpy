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

struct Tray {
  GApplication* application;
  GtkWindow* window;
  gpointer indicator;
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
  // 先走主窗口原有的关闭流程，再结束仍开着的远控窗口。
  gtk_window_close(tray->window);
  g_application_quit(tray->application);
}

gboolean hide_on_close(GtkWidget* widget, GdkEvent*, gpointer data) {
  auto* tray = static_cast<Tray*>(data);
  if (tray->quitting) return FALSE;
  gtk_widget_hide(widget);
  return TRUE;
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

void install_background_tray(GApplication* application, GtkWindow* window,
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

  // 进程存活期间一直使用，不释放。
  auto* tray = new Tray{application, window, nullptr, false};
  GtkWidget* menu = gtk_menu_new();
  // 菜单文字跟随系统语言，见 localized_strings.cc。
  const LocalizedStrings* strings = app_localized_strings();
  GtkWidget* show = gtk_menu_item_new_with_label(strings->tray_show);
  GtkWidget* exit = gtk_menu_item_new_with_label(strings->tray_quit);
  g_signal_connect(show, "activate", G_CALLBACK(show_main), tray);
  g_signal_connect(exit, "activate", G_CALLBACK(quit), tray);
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), show);
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), gtk_separator_menu_item_new());
  gtk_menu_shell_append(GTK_MENU_SHELL(menu), exit);
  gtk_widget_show_all(menu);

  tray->indicator =
      indicator_new(APPLICATION_ID, APPLICATION_ID, kCategoryApplicationStatus);
  if (set_theme_path != nullptr && icon_theme_path != nullptr) {
    set_theme_path(tray->indicator, icon_theme_path);
  }
  if (set_title != nullptr) set_title(tray->indicator, app_display_name());
  set_menu(tray->indicator, GTK_MENU(menu));
  // 支持中键的托盘里，中键直接显示主窗口。
  if (set_target != nullptr) set_target(tray->indicator, show);
  set_status(tray->indicator, kStatusActive);

  g_signal_connect(window, "delete-event", G_CALLBACK(hide_on_close), tray);
}

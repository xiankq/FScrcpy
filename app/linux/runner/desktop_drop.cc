#include "desktop_drop.h"

#include <string>
#include <vector>

namespace {

constexpr char kDataKey[] = "desktop-drop";

struct DesktopDrop {
  GtkWidget* view;
  gint64 window;
  FlMethodChannel* channel;
  GCancellable* cancellable;
  // 停在窗口上的拖放；为空表示没有。
  GdkDragContext* context = nullptr;
  guint32 time = 0;
  gint x = 0;
  gint y = 0;
  // 拖来的内容要向来源应用索取，取到之前不知道有没有本地文件。
  std::vector<std::string> paths;
  // 已把位置报给 Dart。
  bool reported = false;
  // Dart 最近一次的答复。
  bool accepted = false;
  guint pending_leave = 0;
};

FlValue* position_value(DesktopDrop* self) {
  FlValue* value = fl_value_new_map();
  fl_value_set_string_take(value, "window", fl_value_new_int(self->window));
  fl_value_set_string_take(value, "x", fl_value_new_float(self->x));
  fl_value_set_string_take(value, "y", fl_value_new_float(self->y));
  return value;
}

void update_status(DesktopDrop* self) {
  gdk_drag_status(self->context,
                  self->accepted ? GDK_ACTION_COPY
                                 : static_cast<GdkDragAction>(0),
                  self->time);
}

void forget_drag(DesktopDrop* self) {
  if (self->pending_leave != 0) g_source_remove(self->pending_leave);
  self->pending_leave = 0;
  g_clear_object(&self->context);
  self->paths.clear();
  self->reported = false;
  self->accepted = false;
}

void leave(DesktopDrop* self) {
  const bool reported = self->reported;
  forget_drag(self);
  if (!reported) return;
  g_autoptr(FlValue) value = fl_value_new_map();
  fl_value_set_string_take(value, "window", fl_value_new_int(self->window));
  fl_method_channel_invoke_method(self->channel, "leave", value, nullptr,
                                  nullptr, nullptr);
}

void over_answered(GObject* channel, GAsyncResult* result, gpointer data) {
  g_autoptr(GError) error = nullptr;
  g_autoptr(FlMethodResponse) response =
      fl_method_channel_invoke_method_finish(FL_METHOD_CHANNEL(channel), result,
                                             &error);
  // 窗口已销毁，data 不再有效。
  if (g_error_matches(error, G_IO_ERROR, G_IO_ERROR_CANCELLED)) return;
  auto* self = static_cast<DesktopDrop*>(data);
  if (!self->reported || self->pending_leave != 0) return;
  FlValue* answer = response == nullptr
                        ? nullptr
                        : fl_method_response_get_result(response, nullptr);
  const bool accepted = answer != nullptr &&
                        fl_value_get_type(answer) == FL_VALUE_TYPE_BOOL &&
                        fl_value_get_bool(answer);
  if (accepted == self->accepted) return;
  self->accepted = accepted;
  // 指针停住时不会再有移动事件，答复变了就主动更新光标。
  update_status(self);
}

void report_position(DesktopDrop* self) {
  self->reported = true;
  g_autoptr(FlValue) value = position_value(self);
  fl_method_channel_invoke_method(self->channel, "over", value,
                                  self->cancellable, over_answered, self);
}

gboolean drag_motion(GtkWidget* widget, GdkDragContext* context, gint x, gint y,
                     guint time, gpointer data) {
  auto* self = static_cast<DesktopDrop*>(data);
  const GdkAtom target = gtk_drag_dest_find_target(widget, context, nullptr);
  if (target == GDK_NONE) return FALSE;
  // 上一次拖放刚离开又有新的进入时，先把离开报完。
  if (self->pending_leave != 0) leave(self);
  const bool entered = self->context == nullptr;
  const bool moved = entered || x != self->x || y != self->y;
  self->x = x;
  self->y = y;
  self->time = time;
  if (entered) {
    self->context = GDK_DRAG_CONTEXT(g_object_ref(context));
    gtk_drag_get_data(widget, context, target, time);
  } else if (moved && !self->paths.empty()) {
    report_position(self);
  }
  update_status(self);
  return TRUE;
}

void drag_data_received(GtkWidget*, GdkDragContext* context, gint, gint,
                        GtkSelectionData* selection, guint, guint,
                        gpointer data) {
  auto* self = static_cast<DesktopDrop*>(data);
  if (context != self->context || self->reported) return;
  g_auto(GStrv) uris = gtk_selection_data_get_uris(selection);
  for (gchar** uri = uris; uri != nullptr && *uri != nullptr; uri++) {
    // 网页链接等不是本地文件，转换失败。
    g_autofree gchar* path = g_filename_from_uri(*uri, nullptr, nullptr);
    if (path != nullptr && g_utf8_validate(path, -1, nullptr)) {
      self->paths.emplace_back(path);
    }
  }
  if (!self->paths.empty()) report_position(self);
}

void drag_leave(GtkWidget*, GdkDragContext*, guint, gpointer data) {
  auto* self = static_cast<DesktopDrop*>(data);
  if (self->context == nullptr || self->pending_leave != 0) return;
  // GTK 在放下之前也会先发一次离开，紧接着才是放下；等这一轮事件处理完再判断。
  self->pending_leave = g_idle_add(
      +[](gpointer data) -> gboolean {
        auto* self = static_cast<DesktopDrop*>(data);
        self->pending_leave = 0;
        leave(self);
        return G_SOURCE_REMOVE;
      },
      self);
}

gboolean drag_drop(GtkWidget*, GdkDragContext* context, gint x, gint y,
                   guint time, gpointer data) {
  auto* self = static_cast<DesktopDrop*>(data);
  if (context != self->context) return FALSE;
  const bool accepted = self->accepted;
  if (accepted) {
    self->x = x;
    self->y = y;
    g_autoptr(FlValue) value = position_value(self);
    FlValue* paths = fl_value_new_list();
    for (const std::string& path : self->paths) {
      fl_value_append_take(paths, fl_value_new_string(path.c_str()));
    }
    fl_value_set_string_take(value, "paths", paths);
    forget_drag(self);
    fl_method_channel_invoke_method(self->channel, "drop", value, nullptr,
                                    nullptr, nullptr);
  } else {
    leave(self);
  }
  gtk_drag_finish(context, accepted, FALSE, time);
  return TRUE;
}

void dispose(gpointer data) {
  auto* self = static_cast<DesktopDrop*>(data);
  forget_drag(self);
  g_cancellable_cancel(self->cancellable);
  g_signal_handlers_disconnect_by_data(self->view, self);
  if (self->window == 0) {
    fl_method_channel_set_method_call_handler(self->channel, nullptr, nullptr,
                                              nullptr);
  }
  g_object_unref(self->cancellable);
  g_object_unref(self->channel);
  delete self;
}

void attach(FlView* view, gint64 window, FlMethodChannel* channel) {
  GtkWidget* widget = GTK_WIDGET(view);
  if (g_object_get_data(G_OBJECT(widget), kDataKey) != nullptr) return;
  auto* self = new DesktopDrop{widget, window,
                               FL_METHOD_CHANNEL(g_object_ref(channel)),
                               g_cancellable_new()};
  // 不用 GTK 的默认处理：是否接收要等 Dart 答复，由这里自己回报状态。
  gtk_drag_dest_set(widget, static_cast<GtkDestDefaults>(0), nullptr, 0,
                    GDK_ACTION_COPY);
  gtk_drag_dest_add_uri_targets(widget);
  g_signal_connect(widget, "drag-motion", G_CALLBACK(drag_motion), self);
  g_signal_connect(widget, "drag-data-received", G_CALLBACK(drag_data_received),
                   self);
  g_signal_connect(widget, "drag-leave", G_CALLBACK(drag_leave), self);
  g_signal_connect(widget, "drag-drop", G_CALLBACK(drag_drop), self);
  g_object_set_data_full(G_OBJECT(widget), kDataKey, self, dispose);
  g_signal_connect(widget, "destroy",
                   G_CALLBACK(+[](GtkWidget* widget, gpointer) {
                     // 在视图释放引擎之前注销 messenger 与 GTK 回调。
                     g_object_set_data(G_OBJECT(widget), kDataKey, nullptr);
                   }),
                   nullptr);
}

// 请求到达时窗口可能已经关闭，只与现有窗口比对，不直接解引用。
FlView* find_view(gint64 window) {
  g_autoptr(GList) windows = gtk_window_list_toplevels();
  for (GList* link = windows; link != nullptr; link = link->next) {
    if (reinterpret_cast<gint64>(link->data) != window) continue;
    GtkWidget* child = gtk_bin_get_child(GTK_BIN(link->data));
    return FL_IS_VIEW(child) ? FL_VIEW(child) : nullptr;
  }
  return nullptr;
}

void handle_method(FlMethodChannel* channel, FlMethodCall* call, gpointer) {
  if (!g_str_equal(fl_method_call_get_name(call), "register")) {
    fl_method_call_respond_not_implemented(call, nullptr);
    return;
  }
  FlValue* arguments = fl_method_call_get_args(call);
  FlValue* window = fl_value_get_type(arguments) == FL_VALUE_TYPE_MAP
                        ? fl_value_lookup_string(arguments, "window")
                        : nullptr;
  if (window == nullptr || fl_value_get_type(window) != FL_VALUE_TYPE_INT) {
    fl_method_call_respond_error(call, "bad_args", "Missing window", nullptr,
                                 nullptr);
    return;
  }
  const gint64 handle = fl_value_get_int(window);
  if (FlView* view = find_view(handle)) attach(view, handle, channel);
  fl_method_call_respond_success(call, nullptr, nullptr);
}

}  // namespace

void register_desktop_drop(FlView* view) {
  g_autoptr(FlStandardMethodCodec) codec = fl_standard_method_codec_new();
  g_autoptr(FlMethodChannel) channel = fl_method_channel_new(
      fl_engine_get_binary_messenger(fl_view_get_engine(view)),
      "com.fscrcpy.app/desktop_drop", FL_METHOD_CODEC(codec));
  fl_method_channel_set_method_call_handler(channel, handle_method, nullptr,
                                            nullptr);
  attach(view, 0, channel);
}

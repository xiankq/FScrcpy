#include "background_tray.h"

#include <commctrl.h>
#include <flutter/method_channel.h>
#include <flutter/standard_method_codec.h>
#include <shellapi.h>

#include <memory>
#include <string>
#include <string_view>
#include <utility>
#include <vector>

#include "localized_strings.h"
#include "resource.h"
#include "utils.h"

namespace {

using Channel = flutter::MethodChannel<flutter::EncodableValue>;
using Value = flutter::EncodableValue;

constexpr UINT_PTR kTraySubclass = 3;
constexpr UINT kTrayMessage = WM_APP + 0x51;
constexpr UINT kQuitAnswerMessage = WM_APP + 0x52;
constexpr UINT kTrayIconId = 1;
constexpr UINT kShowCommand = 1;
constexpr UINT kQuitCommand = 2;
constexpr UINT kFirstItemCommand = 100;
constexpr wchar_t kInstanceMutex[] = L"Local\\com.fscrcpy.app";
constexpr wchar_t kShowMessage[] = L"com.fscrcpy.app.show";

UINT ShowMessage() {
  static const UINT message = RegisterWindowMessageW(kShowMessage);
  return message;
}

UINT TaskbarCreatedMessage() {
  static const UINT message = RegisterWindowMessageW(L"TaskbarCreated");
  return message;
}

// 标题已是菜单文字：其中的 & 不当作快捷键标记。
struct TrayItem {
  std::string id;
  std::wstring title;
};

struct TrayGroup {
  std::wstring title;
  std::vector<TrayItem> items;
};

struct Tray {
  HWND window;
  flutter::BinaryMessenger* messenger;
  std::unique_ptr<Channel> channel;
  std::vector<TrayGroup> groups;
  // 已请求退出，正在等 Dart 答复。
  bool quitting = false;
};

std::wstring MenuText(const std::string& title) {
  std::wstring text;
  for (const wchar_t character : Utf16FromUtf8(title)) {
    text += character;
    if (character == L'&') text += character;
  }
  return text;
}

std::string StringField(const flutter::EncodableMap& map, const char* name) {
  const auto field = map.find(Value(name));
  if (field == map.end()) return {};
  const auto* text = std::get_if<std::string>(&field->second);
  return text ? *text : std::string();
}

// 字段缺失或类型不符时视为空列表。
flutter::EncodableList ListField(const Value* value, const char* name) {
  const auto* map =
      value ? std::get_if<flutter::EncodableMap>(value) : nullptr;
  if (!map) return {};
  const auto field = map->find(Value(name));
  if (field == map->end()) return {};
  const auto* list = std::get_if<flutter::EncodableList>(&field->second);
  return list ? *list : flutter::EncodableList();
}

std::vector<TrayGroup> DecodeGroups(const Value* arguments) {
  std::vector<TrayGroup> groups;
  for (const Value& group : ListField(arguments, "groups")) {
    TrayGroup decoded{
        MenuText(StringField(std::get<flutter::EncodableMap>(group), "title")),
        {}};
    for (const Value& item : ListField(&group, "items")) {
      const auto& fields = std::get<flutter::EncodableMap>(item);
      decoded.items.push_back(
          {StringField(fields, "id"), MenuText(StringField(fields, "title"))});
    }
    groups.push_back(std::move(decoded));
  }
  return groups;
}

NOTIFYICONDATAW IconData(HWND window) {
  NOTIFYICONDATAW data{};
  data.cbSize = sizeof(data);
  data.hWnd = window;
  data.uID = kTrayIconId;
  return data;
}

void AddIcon(HWND window) {
  auto data = IconData(window);
  data.uFlags = NIF_ICON | NIF_MESSAGE | NIF_TIP | NIF_SHOWTIP;
  data.uCallbackMessage = kTrayMessage;
  // LoadIconMetric 只在 comctl32 v6 里有；运行器清单没有声明 v6，用 LoadImage。
  data.hIcon = static_cast<HICON>(LoadImageW(
      GetModuleHandle(nullptr), MAKEINTRESOURCEW(IDI_APP_ICON), IMAGE_ICON,
      GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON),
      LR_DEFAULTCOLOR));
  wcscpy_s(data.szTip, CurrentStrings().app_name);
  Shell_NotifyIconW(NIM_ADD, &data);
  data.uVersion = NOTIFYICON_VERSION_4;
  Shell_NotifyIconW(NIM_SETVERSION, &data);
  if (data.hIcon) DestroyIcon(data.hIcon);
}

void RemoveIcon(HWND window) {
  auto data = IconData(window);
  Shell_NotifyIconW(NIM_DELETE, &data);
}

void ShowMain(HWND window) {
  ShowWindow(window, IsIconic(window) ? SW_RESTORE : SW_SHOW);
  SetForegroundWindow(window);
}

void Quit(Tray* tray) {
  if (tray->quitting) return;
  tray->quitting = true;
  // 引擎只在进程剩最后一个窗口时才为 WM_CLOSE 询问 Dart，开着手机窗口就会直接结束。
  // 这里发出引擎所用的同一条请求，由 Dart 收尾后决定是否退出。
  static constexpr std::string_view kRequest =
      R"({"method":"System.requestAppExit","args":{"type":"cancelable"}})";
  tray->messenger->Send(
      "flutter/platform", reinterpret_cast<const uint8_t*>(kRequest.data()),
      kRequest.size(),
      [window = tray->window](const uint8_t* reply, size_t size) {
        const std::string_view answer(reinterpret_cast<const char*>(reply),
                                      size);
        // 没有答复或出错时照常退出，与引擎一致。
        const bool cancelled = answer.find(R"("response":"cancel")") !=
                               std::string_view::npos;
        // 此刻还在引擎的回调里，等回到消息循环再销毁窗口。
        PostMessageW(window, kQuitAnswerMessage, cancelled ? FALSE : TRUE, 0);
      });
}

void ShowMenu(Tray* tray, POINT anchor) {
  HMENU menu = CreatePopupMenu();
  if (!menu) return;
  // 托盘文字跟随系统界面语言，见 localized_strings.cpp。
  const LocalizedStrings& strings = CurrentStrings();
  AppendMenuW(menu, MF_STRING, kShowCommand, strings.tray_show);
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  // 菜单开着时条目可能更新，命令号对应的是打开时的这一份。
  std::vector<std::string> ids;
  for (const TrayGroup& group : tray->groups) {
    HMENU submenu = CreatePopupMenu();
    if (!submenu) continue;
    for (const TrayItem& item : group.items) {
      if (item.id.empty() && item.title == L"-") {
        AppendMenuW(submenu, MF_SEPARATOR, 0, nullptr);
      } else {
        AppendMenuW(submenu, MF_STRING, kFirstItemCommand + ids.size(),
                    item.title.c_str());
        ids.push_back(item.id);
      }
    }
    // 子菜单随上级菜单一起销毁。
    AppendMenuW(menu, MF_POPUP, reinterpret_cast<UINT_PTR>(submenu),
                group.title.c_str());
  }
  if (!tray->groups.empty()) AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  AppendMenuW(menu, MF_STRING, kQuitCommand, strings.tray_quit);
  SetMenuDefaultItem(menu, kShowCommand, FALSE);
  // 菜单在点外面时能收起，需要先让主窗口成为前台。
  SetForegroundWindow(tray->window);
  const UINT command = TrackPopupMenuEx(
      menu,
      TPM_RETURNCMD | TPM_NONOTIFY | TPM_RIGHTBUTTON |
          (GetSystemMetrics(SM_MENUDROPALIGNMENT) ? TPM_RIGHTALIGN
                                                  : TPM_LEFTALIGN),
      anchor.x, anchor.y, tray->window, nullptr);
  DestroyMenu(menu);
  PostMessage(tray->window, WM_NULL, 0, 0);
  if (command == kShowCommand) ShowMain(tray->window);
  if (command == kQuitCommand) Quit(tray);
  if (command >= kFirstItemCommand) {
    tray->channel->InvokeMethod(
        "select", std::make_unique<Value>(flutter::EncodableMap{
                      {Value("id"), Value(ids[command - kFirstItemCommand])}}));
  }
}

LRESULT CALLBACK TrayProc(HWND window, UINT message, WPARAM wparam,
                          LPARAM lparam, UINT_PTR id, DWORD_PTR data) {
  auto* tray = reinterpret_cast<Tray*>(data);
  if (message == ShowMessage()) {
    ShowMain(window);
    return 0;
  }
  if (message == TaskbarCreatedMessage()) {
    // 资源管理器重启后通知区域是空的，重新放回图标。
    AddIcon(window);
    return DefSubclassProc(window, message, wparam, lparam);
  }
  switch (message) {
    case WM_CLOSE:
      ShowWindow(window, SW_HIDE);
      return 0;
    case kQuitAnswerMessage:
      tray->quitting = false;
      // 与 WM_CLOSE 的默认处理相同；不再经过 WM_CLOSE，引擎就不会重复询问。
      if (wparam) DestroyWindow(window);
      return 0;
    case kTrayMessage:
      switch (LOWORD(lparam)) {
        case NIN_SELECT:
        case NIN_KEYSELECT:
        case WM_LBUTTONUP:
          ShowMain(window);
          return 0;
        case WM_CONTEXTMENU:
          ShowMenu(tray, POINT{static_cast<short>(LOWORD(wparam)),
                               static_cast<short>(HIWORD(wparam))});
          return 0;
      }
      return 0;
    case WM_DESTROY: {
      RemoveIcon(window);
      RemoveWindowSubclass(window, TrayProc, id);
      std::unique_ptr<Tray> owned(tray);
      owned->channel->SetMethodCallHandler(nullptr);
      break;
    }
  }
  return DefSubclassProc(window, message, wparam, lparam);
}

}  // namespace

bool ActivateRunningInstance() {
  // 句柄故意不关闭：持有到进程结束，后启动的实例才能发现它。
  CreateMutexW(nullptr, FALSE, kInstanceMutex);
  if (GetLastError() != ERROR_ALREADY_EXISTS) return false;
  AllowSetForegroundWindow(ASFW_ANY);
  // 广播也会送到隐藏的顶层窗口；只有主窗口认得这条消息。
  PostMessageW(HWND_BROADCAST, ShowMessage(), 0, 0);
  return true;
}

void InstallBackgroundTray(HWND window, flutter::BinaryMessenger* messenger) {
  auto tray = std::make_unique<Tray>(
      Tray{window, messenger,
           std::make_unique<Channel>(
               messenger, "com.fscrcpy.app/desktop_tray",
               &flutter::StandardMethodCodec::GetInstance())});
  if (!SetWindowSubclass(window, TrayProc, kTraySubclass,
                         reinterpret_cast<DWORD_PTR>(tray.get()))) {
    return;
  }
  Tray* state = tray.release();  // Owned until WM_DESTROY.
  state->channel->SetMethodCallHandler([state](const auto& call, auto result) {
    if (call.method_name() == "update") {
      state->groups = DecodeGroups(call.arguments());
      result->Success();
    } else {
      result->NotImplemented();
    }
  });
  // 广播来自同一用户的另一个进程；放行这条注册消息。
  ChangeWindowMessageFilterEx(window, ShowMessage(), MSGFLT_ALLOW, nullptr);
  AddIcon(window);
}

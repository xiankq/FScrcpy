#include "background_tray.h"

#include <commctrl.h>
#include <shellapi.h>

#include <memory>

#include "resource.h"

namespace {

constexpr UINT_PTR kTraySubclass = 3;
constexpr UINT kTrayMessage = WM_APP + 0x51;
constexpr UINT kTrayIconId = 1;
constexpr UINT kShowCommand = 1;
constexpr UINT kQuitCommand = 2;
constexpr wchar_t kInstanceMutex[] = L"Local\\dev.scrcpyconnect.fscrcpy";
constexpr wchar_t kShowMessage[] = L"dev.scrcpyconnect.fscrcpy.show";

UINT ShowMessage() {
  static const UINT message = RegisterWindowMessageW(kShowMessage);
  return message;
}

UINT TaskbarCreatedMessage() {
  static const UINT message = RegisterWindowMessageW(L"TaskbarCreated");
  return message;
}

struct Tray {
  HWND window;
  bool quitting = false;
};

// 托盘文字跟随系统界面语言：中文系统用中文，其他用英文。
bool Chinese() { return PRIMARYLANGID(GetUserDefaultUILanguage()) == LANG_CHINESE; }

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
  wcscpy_s(data.szTip, Chinese() ? L"\u5b89\u5353\u4e92\u8054" : L"Fscrcpy");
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
  tray->quitting = true;
  // 走原有关闭流程：Flutter 先做有序关闭，再结束进程。
  PostMessage(tray->window, WM_CLOSE, 0, 0);
}

void ShowMenu(Tray* tray, POINT anchor) {
  HMENU menu = CreatePopupMenu();
  if (!menu) return;
  const bool chinese = Chinese();
  AppendMenuW(menu, MF_STRING, kShowCommand,
              chinese ? L"\u663e\u793a\u5b89\u5353\u4e92\u8054" : L"Show Fscrcpy");
  AppendMenuW(menu, MF_SEPARATOR, 0, nullptr);
  AppendMenuW(menu, MF_STRING, kQuitCommand,
              chinese ? L"\u9000\u51fa\u5b89\u5353\u4e92\u8054" : L"Quit Fscrcpy");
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
      if (tray->quitting) break;
      ShowWindow(window, SW_HIDE);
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

void InstallBackgroundTray(HWND window) {
  auto tray = std::make_unique<Tray>(Tray{window});
  if (!SetWindowSubclass(window, TrayProc, kTraySubclass,
                         reinterpret_cast<DWORD_PTR>(tray.get()))) {
    return;
  }
  tray.release();  // Owned until WM_DESTROY.
  // 广播来自同一用户的另一个进程；放行这条注册消息。
  ChangeWindowMessageFilterEx(window, ShowMessage(), MSGFLT_ALLOW, nullptr);
  AddIcon(window);
}

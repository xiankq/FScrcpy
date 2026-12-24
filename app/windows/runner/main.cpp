#include <flutter/dart_project.h>
#include <flutter/flutter_view_controller.h>
#include <windows.h>

#include "background_tray.h"
#include "flutter_window.h"
#include "localized_strings.h"
#include "utils.h"

int APIENTRY wWinMain(_In_ HINSTANCE instance, _In_opt_ HINSTANCE prev,
                      _In_ wchar_t *command_line, _In_ int show_command) {
  // 已在运行（可能只在托盘里）时，让那个实例显示主窗口，自己不再启动。
  if (ActivateRunningInstance()) {
    return EXIT_SUCCESS;
  }

  // 存在控制台时附着；通过调试器运行时创建控制台。
  if (!::AttachConsole(ATTACH_PARENT_PROCESS) && ::IsDebuggerPresent()) {
    CreateAndAttachConsole();
  }

  // 初始化 COM，供运行库和插件使用。
  ::CoInitializeEx(nullptr, COINIT_APARTMENTTHREADED);

  flutter::DartProject project(L"data");
  // Windows 主窗口使用 Skia，避免 Impeller 在首次绘制设备页时长时间占用光栅线程。
  project.set_impeller_switch(flutter::ImpellerSwitch::Disabled);

  std::vector<std::string> command_line_arguments =
      GetCommandLineArguments();

  project.set_dart_entrypoint_arguments(std::move(command_line_arguments));

  FlutterWindow window(project);
  Win32Window::Point origin(10, 10);
  Win32Window::Size size(1280, 720);
  if (!window.Create(CurrentStrings().app_name, origin, size)) {
    return EXIT_FAILURE;
  }
  window.SetQuitOnClose(true);
  InstallBackgroundTray(window.GetHandle());

  ::MSG msg;
  while (::GetMessage(&msg, nullptr, 0, 0)) {
    ::TranslateMessage(&msg);
    ::DispatchMessage(&msg);
  }

  ::CoUninitialize();
  return EXIT_SUCCESS;
}

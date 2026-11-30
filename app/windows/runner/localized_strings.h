#ifndef RUNNER_LOCALIZED_STRINGS_H_
#define RUNNER_LOCALIZED_STRINGS_H_

// 运行器自己显示的文字（窗口标题、托盘），按系统界面语言从
// localized_strings.cpp 的表里取；表里没有的语言用英文。
struct LocalizedStrings {
  // 表的键：zh-Hans、zh-Hant，其余语言为小写语言代码（如 ja、pt）。
  const wchar_t* language;
  const wchar_t* app_name;
  const wchar_t* tray_show;
  const wchar_t* tray_quit;
};

// 按 Windows 首选界面语言的先后挑第一个表里有的语言。
const LocalizedStrings& CurrentStrings();

#endif  // RUNNER_LOCALIZED_STRINGS_H_

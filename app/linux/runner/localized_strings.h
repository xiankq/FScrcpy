#ifndef RUNNER_LOCALIZED_STRINGS_H_
#define RUNNER_LOCALIZED_STRINGS_H_

// 运行器自己显示的文字（窗口标题、托盘），按系统语言从
// localized_strings.cc 的表里取；表里没有的语言用英文。文字为 UTF-8。
typedef struct {
  // 表的键：zh-Hans、zh-Hant，其余语言为小写语言代码（如 ja、pt）。
  const char* language;
  const char* app_name;
  const char* tray_show;
  const char* tray_quit;
} LocalizedStrings;

// 按 g_get_language_names() 的先后挑第一个表里有的语言。
const LocalizedStrings* app_localized_strings();

#endif  // RUNNER_LOCALIZED_STRINGS_H_

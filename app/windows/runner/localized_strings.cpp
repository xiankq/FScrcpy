#include "localized_strings.h"

#include <windows.h>

#include <cwchar>
#include <cwctype>
#include <string>
#include <vector>

namespace {

// 加语言：在下面加一行。键见 LocalizedStrings::language；
// 非 ASCII 文字写成 Unicode 转义（反斜杠、u、四位十六进制），避免源文件编码问题。第一行英文是兜底。
const LocalizedStrings kStrings[] = {
    {L"en", L"Fscrcpy", L"Show Fscrcpy", L"Quit Fscrcpy"},
    // 安卓互联 / 显示安卓互联 / 退出安卓互联
    {L"zh-Hans", L"\u5b89\u5353\u4e92\u8054",
     L"\u663e\u793a\u5b89\u5353\u4e92\u8054",
     L"\u9000\u51fa\u5b89\u5353\u4e92\u8054"},
    // 待补：zh-Hant、ja、ko、es、fr、de、pt（巴西葡萄牙语）、ru。
};

// 语言标签（如 zh-Hant-TW、zh-CN、en-US）转成表的键：
// 中文带 Hant 字形或台湾、香港、澳门地区为 zh-Hant，其他中文为 zh-Hans；
// 其余语言只看语言代码。
std::wstring KeyFor(const wchar_t* tag) {
  std::vector<std::wstring> parts(1);
  for (const wchar_t* c = tag; *c != L'\0'; ++c) {
    if (*c == L'-' || *c == L'_') {
      parts.emplace_back();
    } else {
      parts.back().push_back(static_cast<wchar_t>(std::towlower(*c)));
    }
  }
  if (parts[0] != L"zh") return parts[0];
  for (size_t i = 1; i < parts.size(); ++i) {
    if (parts[i] == L"hant") return L"zh-Hant";
    if (parts[i] == L"hans") return L"zh-Hans";
  }
  for (size_t i = 1; i < parts.size(); ++i) {
    if (parts[i] == L"tw" || parts[i] == L"hk" || parts[i] == L"mo") {
      return L"zh-Hant";
    }
  }
  return L"zh-Hans";
}

const LocalizedStrings* Find(const std::wstring& key) {
  for (const LocalizedStrings& entry : kStrings) {
    if (key == entry.language) return &entry;
  }
  return nullptr;
}

const LocalizedStrings& Resolve() {
  ULONG count = 0;
  ULONG size = 0;
  if (GetUserPreferredUILanguages(MUI_LANGUAGE_NAME, &count, nullptr, &size) &&
      size > 0) {
    // 结果是以两个 NUL 结尾的多字符串，如 L"zh-CN\0en-US\0\0"。
    std::vector<wchar_t> buffer(size + 1, L'\0');
    if (GetUserPreferredUILanguages(MUI_LANGUAGE_NAME, &count, buffer.data(),
                                    &size)) {
      for (const wchar_t* tag = buffer.data(); *tag != L'\0';
           tag += std::wcslen(tag) + 1) {
        if (const LocalizedStrings* entry = Find(KeyFor(tag))) return *entry;
      }
    }
  }
  return kStrings[0];
}

}  // namespace

const LocalizedStrings& CurrentStrings() {
  static const LocalizedStrings& strings = Resolve();
  return strings;
}

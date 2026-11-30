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
    {L"en", L"FScrcpy", L"Show FScrcpy", L"Quit FScrcpy"},
    // 安卓互联 / 显示安卓互联 / 退出安卓互联
    {L"zh-Hans", L"\u5b89\u5353\u4e92\u8054",
     L"\u663e\u793a\u5b89\u5353\u4e92\u8054",
     L"\u9000\u51fa\u5b89\u5353\u4e92\u8054"},
    // 安卓互聯 / 顯示安卓互聯 / 結束安卓互聯
    {L"zh-Hant", L"\u5b89\u5353\u4e92\u806f",
     L"\u986f\u793a\u5b89\u5353\u4e92\u806f",
     L"\u7d50\u675f\u5b89\u5353\u4e92\u806f"},
    // FScrcpy / FScrcpy を表示 / FScrcpy を終了
    {L"ja", L"FScrcpy",
     L"FScrcpy \u3092\u8868\u793a",
     L"FScrcpy \u3092\u7d42\u4e86"},
    // FScrcpy / FScrcpy 보기 / FScrcpy 종료
    {L"ko", L"FScrcpy", L"FScrcpy \ubcf4\uae30", L"FScrcpy \uc885\ub8cc"},
    {L"es", L"FScrcpy", L"Mostrar FScrcpy", L"Salir de FScrcpy"},
    {L"fr", L"FScrcpy", L"Afficher FScrcpy", L"Quitter FScrcpy"},
    {L"de", L"FScrcpy", L"FScrcpy anzeigen", L"FScrcpy beenden"},
    {L"pt", L"FScrcpy", L"Mostrar FScrcpy", L"Sair do FScrcpy"},
    // FScrcpy / Показать FScrcpy / Выйти из FScrcpy
    {L"ru", L"FScrcpy",
     L"\u041f\u043e\u043a\u0430\u0437\u0430\u0442\u044c FScrcpy",
     L"\u0412\u044b\u0439\u0442\u0438 \u0438\u0437 FScrcpy"},
    // FScrcpy / Hiện FScrcpy / Thoát FScrcpy
    {L"vi", L"FScrcpy", L"Hi\u1ec7n FScrcpy", L"Tho\u00e1t FScrcpy"},
    // FScrcpy / แสดง FScrcpy / ออกจาก FScrcpy
    {L"th", L"FScrcpy",
     L"\u0e41\u0e2a\u0e14\u0e07 FScrcpy",
     L"\u0e2d\u0e2d\u0e01\u0e08\u0e32\u0e01 FScrcpy"},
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

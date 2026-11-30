#include "localized_strings.h"

#include <glib.h>

#include <cstring>

namespace {

// 加语言：在下面加一行，键见 LocalizedStrings::language。第一行英文是兜底。
const LocalizedStrings kStrings[] = {
    {"en", "Fscrcpy", "Show Fscrcpy", "Quit Fscrcpy"},
    {"zh-Hans", "安卓互联", "显示安卓互联", "退出安卓互联"},
    {"zh-Hant", "安卓互聯", "顯示安卓互聯", "結束安卓互聯"},
    {"ja", "Fscrcpy", "Fscrcpy を表示", "Fscrcpy を終了"},
    {"ko", "Fscrcpy", "Fscrcpy 보기", "Fscrcpy 종료"},
    {"es", "Fscrcpy", "Mostrar Fscrcpy", "Salir de Fscrcpy"},
    {"fr", "Fscrcpy", "Afficher Fscrcpy", "Quitter Fscrcpy"},
    {"de", "Fscrcpy", "Fscrcpy anzeigen", "Fscrcpy beenden"},
    {"pt", "Fscrcpy", "Mostrar Fscrcpy", "Sair do Fscrcpy"},
    {"ru", "Fscrcpy", "Показать Fscrcpy", "Выйти из Fscrcpy"},
    {"vi", "Fscrcpy", "Hiện Fscrcpy", "Thoát Fscrcpy"},
    {"th", "Fscrcpy", "แสดง Fscrcpy", "ออกจาก Fscrcpy"},
};

// 语言名（如 zh_TW.UTF-8、zh_CN、en_US@euro、C）转成表的键：
// 中文带 Hant 字形或台湾、香港、澳门地区为 zh-Hant，其他中文为 zh-Hans；
// 其余语言只看语言代码。返回值由调用方释放。
gchar* key_for(const gchar* name) {
  gchar* tag = g_ascii_strdown(name, -1);
  // 编码和修饰符不参与匹配。
  tag[strcspn(tag, ".@")] = '\0';
  gchar** parts = g_strsplit_set(tag, "_-", -1);
  g_free(tag);
  gchar* key = nullptr;
  if (parts[0] == nullptr) {
    key = g_strdup("");
  } else if (strcmp(parts[0], "zh") != 0) {
    key = g_strdup(parts[0]);
  } else {
    gboolean traditional = FALSE;
    gboolean script = FALSE;
    for (int i = 1; parts[i] != nullptr; i++) {
      if (strcmp(parts[i], "hant") == 0) {
        traditional = TRUE;
        script = TRUE;
      } else if (strcmp(parts[i], "hans") == 0) {
        script = TRUE;
      }
    }
    for (int i = 1; !script && parts[i] != nullptr; i++) {
      if (strcmp(parts[i], "tw") == 0 || strcmp(parts[i], "hk") == 0 ||
          strcmp(parts[i], "mo") == 0) {
        traditional = TRUE;
      }
    }
    key = g_strdup(traditional ? "zh-Hant" : "zh-Hans");
  }
  g_strfreev(parts);
  return key;
}

const LocalizedStrings* find(const gchar* key) {
  for (const LocalizedStrings& entry : kStrings) {
    if (strcmp(key, entry.language) == 0) return &entry;
  }
  return nullptr;
}

const LocalizedStrings* resolve() {
  const gchar* const* names = g_get_language_names();
  for (int i = 0; names[i] != nullptr; i++) {
    gchar* key = key_for(names[i]);
    const LocalizedStrings* entry = find(key);
    g_free(key);
    if (entry != nullptr) return entry;
  }
  return &kStrings[0];
}

}  // namespace

const LocalizedStrings* app_localized_strings() {
  static const LocalizedStrings* strings = resolve();
  return strings;
}

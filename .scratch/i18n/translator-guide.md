# Translator guide (temporary, for the translation agents)

You translate the UI of **Fscrcpy** (Simplified Chinese name 安卓互联): a desktop/mobile app that remotely controls and transfers files to/from Android phones over ADB (USB, Wi-Fi "wireless debugging", pairing codes, QR codes). Users: ordinary people and power users, not only developers.

## Sources

- English source: `app/l10n_parts/<area>_en.json` (areas: app, control_widgets, core_content, core_system, pages_devices, pages_files, pages_settings). The English is a polished, concise UI text — translate from it.
- Simplified Chinese original: `app/l10n_parts/<area>_zh.json` — the authoritative meaning. When English and Chinese differ in nuance, follow the Chinese meaning, keep the English brevity.
- Placeholders/metadata live in the zh files (`"@key": {"placeholders": ...}`); do not copy `@` entries into your files.

## Output

- One file per area: `app/l10n_parts/<area>_<lang>.json` — a flat JSON object with exactly the same keys as `<area>_en.json` (no `@` keys), UTF-8, `ensure_ascii=False` style (real characters, not \u escapes), 2-space indent.
- Native strings (Android/Apple/Windows/Linux system UI): see the native section below.
- Check with `cd app && python3 l10n_parts/check_lang.py <lang>` until it prints OK. Do NOT run `merge.py` and do NOT touch `lib/l10n/**` (other agents run in parallel).

## Style: 信、达、雅 — faithful, fluent, elegant; never word-for-word

- Write what a native product writer at Apple/Google would put in system UI for that language. Natural word order, idiomatic terms, consistent voice (the language's normal UI register: e.g. です/ます style in Japanese UI sentences but noun phrases for labels; 합니다/해요 consistency in Korean — use the polite 합쇼체/해요체 consistently as Android/iOS do; formal "vous" in French; "Sie" is old-fashioned in modern German app UI — use the neutral/imperative style Apple/Google use in German (avoid addressing where possible; when needed use "du"-free neutral forms like infinitive imperatives "Gerät hinzufügen"); Spanish neutral (not Spain-only slang), "tú" is acceptable as Google does; Portuguese impersonal (no "tu"/"você"); Russian formal "вы" lower-case as in Android).
- **Length matters.** Buttons, segmented controls, tabs, chips, navigation labels, list-row titles, section titles, short status words must fit on one line on a 360 pt wide phone. Budget: for any string the English source has ≤ 3 words, aim for ≤ English length + 30 % (CJK: about ≤ 6 full-width characters for buttons/tabs/segments). Prefer the shortest natural system term (e.g. German "Auto" over "Automatisch" in a 3-way segment; Russian "Авто"). Never break meaning to save length; if impossible, choose a shorter synonym or rephrase.
- Sentences (descriptions, notes, errors): clear and complete, but trim filler.
- Keep product name: Simplified Chinese 安卓互联, **Traditional Chinese 安卓互聯**, every other language **Fscrcpy** (never translate or transliterate it).
- Don't translate: placeholders, code/format tokens, `ADB`, `USB`, `IP`, `QR`, `scrcpy`, `Wi-Fi`, `HTTPS`, file extensions, key names like `Esc`, version strings.
- Typography: use the language's quotes and punctuation (「」 in Japanese and Traditional Chinese; « » with non-breaking spaces in French — use a normal space if unsure; „…“ in German; «…» in Russian; “…” in English/Spanish/Portuguese). Full-width punctuation in CJK. Ellipsis "…" single character. No double spaces.
- Units/numbers: keep placeholders; don't hard-code thousand separators.

## Terminology (use the official Android/Apple term in each language)

| Concept | Notes |
| --- | --- |
| Wireless debugging / USB debugging / Developer options / Pair device with pairing code | Use the exact wording of Android's Settings in that language (e.g. ja ワイヤレス デバッグ / USB デバッグ / 開発者向けオプション / ペア設定コード; ko 무선 디버깅 / USB 디버깅 / 개발자 옵션 / 페어링 코드; zh_Hant 無線偵錯 / USB 偵錯 / 開發人員選項 / 配對碼; de Debugging über WLAN / USB-Debugging / Entwickleroptionen / Kopplungscode; fr Débogage sans fil / Débogage USB / Options pour les développeurs / code d'association; es Depuración inalámbrica / Depuración por USB / Opciones para desarrolladores / código de vinculación; pt Depuração sem fios / Depuração USB / Opções de programador / pt-PT Android pairing term; ru Отладка по Wi-Fi / Отладка по USB / Параметры разработчика / код подключения). |
| Liquid Glass (visual effect setting) | Apple's term. ja リキッドグラス; zh_Hant 液態玻璃; others keep "Liquid Glass". Levels: Maximum / Standard / Off — short words. |
| Appearance: System / Light / Dark | Use the OS's own short labels (ja 自動/ライト/ダーク; ko 자동/라이트/다크; zh_Hant 自動/淺色/深色; de Auto/Hell/Dunkel; fr Auto/Clair/Sombre; es Auto/Claro/Oscuro; pt Auto/Claro/Escuro; ru Авто/Светлая/Тёмная). Must fit one line next to the "Appearance" label. |
| Language option "System" | "follow system" meaning, short (ja システム, de System, ...). |
| phone (the controlled Android device) | the everyday word for phone: ja スマートフォン ("device" = デバイス); ko 휴대전화; de Smartphone; fr téléphone; es teléfono; pt telemóvel; ru телефон; zh_Hant 手機. |
| this device / this computer (the controlling side) | ja このデバイス / このコンピュータ, etc. |
| phone screen (mirror window of the whole phone) | e.g. ja スマートフォンの画面, de Smartphone-Bildschirm, fr écran du téléphone. |
| app window (a single phone app opened in its own window) | short. |
| workbench (device home page with shortcuts) | the device's home page with status and shortcuts. Choose one natural term for your language and use it everywhere. |
| Files / Gallery / Notifications / Calls / Transfers / Settings / Devices | standard app section names (ja ファイル/ギャラリー/通知/通話/転送/設定/デバイス ...). |
| authorize / authorization key | as in Android's USB debugging prompt ("Allow USB debugging?" → each language's Android wording for "Allow"). |
| Tap / Click | the source uses "tap" for touch; keep the language's standard verb. |

## ICU plurals and selects

- Keep the ICU structure valid: `{count, plural, ...}` / `{x, select, ...}`. Placeholder names unchanged.
- Use the categories your language needs (CLDR): ja, ko, zh_Hant, vi, th: only `other`; de, es: `one` and `other`; fr and pt: `one` and `other` with `one` covering 0 and 1; ru: `one`, `few`, `many`, `other`. You may add `=0` / `=1` exact cases. If the English uses plural but your language doesn't inflect, simplify to `{count, plural, other{…{count}…}}` or plain text with `{count}`.
- `select` branch keys (e.g. month numbers in date messages) must stay identical; translate only the branch text. For date/month messages follow the language's natural date order (e.g. ja `{month}月{day}日`, de `{day}. {month-name}`, ru genitive month names "1 января").

## Language notes

- Each language ships exactly one version for every region. Prefer wording that is natural in all regions: Spanish neutral (Spain + Latin America), Portuguese European-based but readable in Brazil (no "tu"/"você"; impersonal or imperative forms), French neutral, Traditional Chinese for Taiwan, Hong Kong and Macau together.
- **th (Thai):** no spaces between words inside a phrase; use spaces only between phrases/sentences as Thai UI does; Android Thai terms.
- **vi:** follow Android's official Vietnamese terms.

## Temp files

If you need scratch files, put them under `/tmp/l10n-<lang>/` (your language code) — other translators run in parallel.

## Native strings

`app/l10n_parts/native/en.json` (path may differ — check the main agent's note in your task) lists strings shown by Android/Apple/Windows/Linux system UI (app name, notifications, tray menu, permission prompts). Write `native/<lang>.json` with the same keys. Same style rules; Android notification channel names and tray menu items must be short.

## Done criteria

- `python3 l10n_parts/check_lang.py <lang>` OK.
- Self-review pass: read your whole file once more as a native speaker; fix literalness, inconsistency of terms, wrong register, overlong labels. Spot-check 30 random keys against the Chinese meaning.
- Reply with: number of keys, terms you chose for the glossary concepts, any source strings that seemed wrong/ambiguous (key + why).

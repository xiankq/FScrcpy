# Flutter 应用开发

从仓库根目录按[开发环境说明](../CONTRIBUTING.md#准备开发环境)恢复依赖。在 `app/` 内运行 `flutter run` 或 `flutter test --no-pub`。目录、依赖和文件命名见[应用代码规则](lib/AGENTS.md)，生成和打包见[仓库脚本](../scripts/README.md)。

## 窗口宿主

各宿主把可用边界、方向、安全区、折叠保留区、窗口模式、输入能力和窗口身份交给 [`WindowEnvironment`](lib/core/platform/window_environment.dart)，布局按当前窗口的数据重排。用户可见的行为见[窗口交互](../designs/prod/interaction-rules.md#屏幕窗口与输入)和[平台差异](../designs/prod/compatibility.md#窗口与形态适配目标)。

| 平台 | 实现入口 |
| --- | --- |
| Android | [`WindowEnvironmentBridge.kt`](android/app/src/main/kotlin/com/fscrcpy/app/WindowEnvironmentBridge.kt) 读取 WindowManager 的折叠特征，以 `FoldingFeature.isSeparating` 标记分隔窗格。[`IndependentWindowActivity.kt`](android/app/src/main/kotlin/com/fscrcpy/app/IndependentWindowActivity.kt) 承载独立画面。 |
| iOS / iPadOS | [`AppDelegate.swift`](ios/Runner/AppDelegate.swift) 提供 UIKit Scene 的几何数据并提交独立窗口请求。[`foldable_window_environment.dart`](lib/core/platform/foldable_window_environment.dart) 合并 iPhone Duo 的外屏、内屏和折叠数据。 |
| macOS、Windows、Linux | [`desktop_remote_window.dart`](lib/router/desktop_remote_window.dart) 封装 Flutter 3.50 实验性的单引擎窗口 API。远控窗口与主窗口共享连接和会话。 |

HarmonyOS 当前只有 Flutter 布局接口。接入宿主时，由 `windowSizeChange` 更新尺寸、`windowStatusChange` 更新窗口模式、`foldStatusChange` 触发姿态刷新。API 12+ 可使用 `FoldSplitContainer`。

## 界面本地化

- 在 widget 的 `build` 中用 `context.l10n` 生成界面文字。能力层交付 `AppText`，界面用 `context.text(value)` 解析。用户原文（如设备名和文件名）用 `AppText.verbatim`。
- 持久化数据保存标识和参数。留在状态里的失败用 `failureText`，当场提示用 `failureMessage`，异常原文用于诊断。全局 `l10n` 用于当场交付且不再保留的系统文案或诊断说明。
- `confirm`、`confirmConnectionChange` 和 `showChoicePicker` 等弹层接收 `Localized` 回调，`AppText` 可传 `value.of`。切换语言时，已打开的页面和弹层按新语言显示。
- 数字、文件大小、百分比和日期用 [`locale_format.dart`](lib/core/settings/locale_format.dart)。数量文案用 ICU 复数，错误码、诊断事件名和协议命令保留原值。

Flutter 文案源文件在 `l10n_parts/<模块>_<语言>.json`，键名带模块前缀，简体中文是模板。修改源文件时同步所有语言，再生成 `lib/l10n/`。从 `app/` 运行：

```sh
python3 l10n_parts/check_lang.py en  # 可选，先单独核对一种语言
python3 l10n_parts/merge.py --strict
```

系统通知、托盘、菜单栏和权限说明从 [`l10n_parts/native/`](l10n_parts/native/) 修改，再同步到对应的原生资源，例如 Android 的 `res/values*/strings.xml` 或 Apple 宿主的 `*.lproj`。翻译写法见[贡献指南](../CONTRIBUTING.md#翻译界面)。改动后按[布局检查](../test/README.md#布局检查)检查各语言下的单行标签。

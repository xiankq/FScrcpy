# Flutter 应用

按[开发环境](../CONTRIBUTING.md#准备开发环境)恢复依赖，在 `app/` 运行 `flutter run` 或 `flutter test --no-pub`。[代码规则](lib/AGENTS.md) · [打包](../scripts/README.md)

## 窗口宿主

布局使用当前视图的 [WindowEnvironment](lib/core/platform/window_environment.dart)。[Android](android/app/src/main/kotlin/com/fscrcpy/app/WindowEnvironmentBridge.kt) 和 [Apple](ios/Runner/AppDelegate.swift) 提供窗口信息，[折叠适配](lib/core/platform/foldable_window_environment.dart)合并保留区。[桌面窗口](lib/router/desktop_remote_window.dart)共享引擎和设备连接。

## 界面本地化

- 界面用 `context.l10n`，状态保留 `AppText`，显示时调用 `context.text(value)`。原文用 `AppText.verbatim`，弹层传 `Localized` 回调。可持久化数据只保存标识和参数。
- 失败状态用 `failureText`，即时提示用 `failureMessage`。数字和日期用 [locale_format.dart](lib/core/settings/locale_format.dart)。
- 同步修改 `l10n_parts/<模块>_<语言>.json`，以简体中文为模板。在 `app/` 运行 `dart l10n_parts/merge.dart --strict`。系统文案从 [native](l10n_parts/native/) 同步到各平台资源。

# 测试

按公开行为扩展用例，只替换平台、ADB、FFI、时钟等边界。复用[夹具](../app/test/support/)，时间由 `fakeAsync` 或 `tester.pump` 推进。

## 怎么跑

仓库根目录执行。完整检查见 [check.sh](../scripts/check.sh)。

```sh
(cd app && flutter test --no-pub)
(cd app/android && ./gradlew :app:testDebugUnitTest)
flutter analyze --no-pub --fatal-infos
cargo test --workspace
```

专项测试用 `dart --disable-dart-dev <路径>` 运行。[架构](architecture_test.dart) · [构建钩子](../packages/adb/test/native_hook_test.dart) · [ADB 清理](../packages/adb/test/official_client_test.dart) · [媒体构建](../packages/media_codec/test/build_native_test.dart) · [发布](release_publish_test.dart)

macOS 文件测试先运行 `export TMPDIR="$(cd "${TMPDIR:-/tmp}" && pwd -P)"`。重连测试要求已授权的 `emulator-5554` 可通过 `127.0.0.1:5555` 访问，会在模拟器下载目录创建并清理测试文件。

```sh
cd app && flutter test --no-pub -d macos integration_test/real_device/reconnect_test.dart
```

## 布局检查

Mac 上单独运行 `cd app && flutter test --no-pub test_tools/layout_audit`。常规检查不含此项，缺真实字体时跳过。用 `LAYOUT_AUDIT_LOCALES`、`LAYOUT_AUDIT_PAGES`、`LAYOUT_AUDIT_SIZES` 筛选，`LAYOUT_AUDIT_STRESS=1` 检查极端尺寸。报告在 `app/build/layout_audit/`。

## 手动核对

同时打开整机和独立应用，核对[返回与焦点](../designs/prod/interaction-rules.md#屏幕窗口与输入)、窗口复用、独立关闭、旋转缩放和后台恢复。macOS 热重启前先关子窗口。视觉见[改稿验收](../designs/design.md#改稿验收)。

# 测试

应用和能力包的测试放在各自模块的 `test/`，仓库工具的测试放在本目录。应用测试默认使用简体中文，文字断言按 `app/test/flutter_test_config.dart` 的语言设置编写。

## 什么值得测

每个测试都要能回答：「它能抓住哪种真实会发生的错误？」答不出来就不写。

- 公开能力接口的结果：成功、失败、取消、超时、迟到的结果被丢弃、断线后恢复。
- 资源由谁创建、何时释放：例如只读传输记录时不启动 ADB server，页面退出后租约归还、原生资源只释放一次。
- 用户能看到的页面行为：点了什么之后出现什么、进入哪个页面、哪个按钮可用或禁用、读屏标签、窗口变窄时换成哪种导航。
- 无障碍回退：减少动态、降低透明度、大字号时显示的是哪种控件、内容是否还能操作。
- 状态机的关键转换：连接尝试、会话、传输任务、配对。
- 解析外部输入：平台通道消息、ADB 和 shell 输出、协议回复、旧版本保存的文件、设置导入。
- 修复缺陷时，先看现有测试能否复现或扩展。确实缺少覆盖时再添加最小复现，测试名写明要防住的行为回归。

## 不写什么

- 纯转发、getter、常量、生成代码、`copyWith`、`==`/`hashCode`。
- 视觉数值：颜色、字号、字重、圆角、间距、模糊值、像素尺寸、动画中途的透明度。视觉对照 Ardot 设计稿截图核对。
  - 例外：某个布局 bug 修复后，可以保留复现它的最小断言，例如「加载圈在去掉标题栏后的内容区居中」。只断言这个关系，不顺带断言尺寸。
- 被测对象内部的调用顺序和次数。
  - 例外：次数或顺序本身就是对外承诺时可以断言，而且要断言在进程、设备或平台边界上。例如「同一查询只读一次手机」「导入时先冻结、再保存、再恢复」「原生资源只释放一次」。
- 只换了参数的重复测试：合并成一个表驱动测试，或者只留下行为不同的那几种情况。
- 只为测试加的生产代码：`@visibleForTesting` 只用来注入依赖。测试删掉后，只有它在用的生产代码一起删掉。

## 怎么写

- 测试名写行为，例如「断线后重连成功时恢复原画面」，不写「test reconnect 1」。
- 一个测试只验证一个行为，准备、动作、断言分三段写。
- 只在进程或平台边界替换依赖：平台通道、ADB、FFI、时钟。不要用假对象重写被测对象自己的逻辑。
  - 文件读写可以直接用 `Directory.systemTemp.createTemp` 建的真实临时目录，用 `addTearDown` 删除。
- 时间用 `fakeAsync`、`tester.pump(duration)` 或注入的计时器推进，不用真实等待。
  - `Future<void>.delayed(Duration.zero)` 和 `flushProviders` 只是让出一轮微任务，不算真实等待。
  - 必须跨真实 isolate 或端口的测试才用 `tester.runAsync`，例如 `app/test/router/mobile_remote_app_test.dart`。
- 两个以上测试文件用到的假对象和夹具放在 `app/test/support/`。已有：
  - `fixed_state.dart`：固定的设备列表、恢复状态、偏好，以及 `flushProviders`。
  - `video_events.dart`：视频会话事件。
- 假 Notifier 不能有公开的可变字段，`riverpod_lint` 的 `avoid_public_notifier_properties` 会报错。要记录调用就在构造时传回调，例如 `FixedDeviceList(onRefresh: () => refreshes++)`。
- 单个测试文件超过约 400 行时，先找重复的准备代码和测实现细节的用例。边界假对象本身就长的文件（如 `device_resources_test.dart`）不用硬拆。

## 怎么跑

从仓库根目录运行下表命令。提交前运行 [`./scripts/check.sh`](../scripts/check.sh) 做完整检查，它包含生成一致性、格式、静态分析和常规宿主测试。依赖准备见[贡献指南](../CONTRIBUTING.md#检查改动)。

| 改了什么 | 命令 |
| --- | --- |
| 应用 | `cd app && flutter test --no-pub`。只测某个文件时，在 `app/` 内追加对应的 `test/..._test.dart` 路径。 |
| 静态分析 | `flutter analyze --no-pub --fatal-infos`，要求 0 个问题 |
| 架构检查规则 | `dart --disable-dart-dev scripts/check_architecture.dart` 和 `dart --disable-dart-dev test/architecture_test.dart` |
| ADB 构建钩子 | `dart --disable-dart-dev packages/adb/test/native_hook_test.dart`：不用的原生库不应被构建或打包 |
| 官方 ADB 断线清理 | `dart --disable-dart-dev packages/adb/test/official_client_test.dart` |
| 媒体库 Apple 构建脚本 | `python3 -m unittest discover -s packages/media_codec/test -p '*_test.py'` |
| 发布脚本 | `python3 -m unittest discover -s test -p 'release_publish_test.py'` |
| Rust | `cargo test --workspace`。身份测试用官方 ADB/OpenSSL 固定向量，核对公钥编码、PEM 往返和授权签名 |

macOS 的临时目录经过 `/var` 链接。单独跑涉及临时目录的测试前，先执行 `export TMPDIR="$(cd "${TMPDIR:-/tmp}" && pwd -P)"`，和 `check.sh` 保持一致。

### 平台专项测试

按改动选择单独运行：

- Android 主控 Kotlin 代码：`cd app/android && ./gradlew :app:testDebugUnitTest`。需要 [Android 开发环境](../CONTRIBUTING.md#准备开发环境)。
- 被控文件助手：在 Linux 上按[文件助手构建说明](../servers/helpers/README.md#构建)运行对应的 Cargo 单元测试。完整检查在 Linux 上检查该 crate 的格式和 Clippy。

### 断线重连集成测试

在 macOS 上启动 Android 模拟器，确认本机 `adb devices` 显示 `emulator-5554` 在线，且其 adbd 可通过 `127.0.0.1:5555` 访问。测试使用本机已获授权的 ADB 密钥，在模拟器的下载目录创建并清理本次运行专用的测试文件。

```sh
cd app && flutter test --no-pub -d macos integration_test/real_device/reconnect_test.dart
```

## 布局检查

改了文案、加了语言或改了列表行、按钮、分段这类共享控件后，在 Mac 上跑一遍布局检查，找出不该换行或被截断的文字。它是本地工具，不在 `flutter test` 默认范围里（目录 `app/test_tools/`），也不进 `check.sh`；找不到真实字体时整组跳过。

```sh
cd app && flutter test --no-pub test_tools/layout_audit
```

工具用测试替身打开真实路由和页面，覆盖手机、平板、桌面及大字号场景。它报告溢出、断词、截断、单行标签换行或缩小，以及控件因宽度不足改为上下排列的情况。报告按语言、页面和尺寸写入 `app/build/layout_audit/` 下的 `report.md` 和 `report.json`，终端输出按优先级去重。根据 ARB 键找到对应译文，标为 `(data)` 的设备名、文件名等用户数据通过布局处理。

环境变量：

- `LAYOUT_AUDIT_LOCALES=en,de`：只查这些语言；默认查 `app/lib/l10n/` 下每个 `app_<语言>.arb`。
- `LAYOUT_AUDIT_PAGES=settings,files`、`LAYOUT_AUDIT_SIZES=390x844,@1.3`：按场景名、尺寸标签的子串筛选。
- `LAYOUT_AUDIT_STRESS=1` 改测 360×780 双倍字号、320×568 放大 30% 和 1080×480 桌面矮窗口。对话框和长说明允许滚动，滚动后仍需能点到目标。
- `LAYOUT_AUDIT_FONT=sf|roboto|<字体文件>`：拉丁字体，默认 SF Pro（`/System/Library/Fonts/SFNS.ttf`），没有时用 Flutter SDK 自带的 Roboto。
- `LAYOUT_AUDIT_OUT=/tmp/layout-audit`：将报告写到指定目录。
- `LAYOUT_AUDIT_DUMP=/tmp/texts.md`：追加写出每次渲染看到的全部文字，用来确认场景真的打开了要查的界面。

工具用 `FontLoader` 加载实际字体，替换 Flutter 测试默认的等宽方块。字体与真机存在细小宽度差异时，在目标设备上确认临界布局。

## 手动核对

材质和动效的实际渲染按[改稿验收](../designs/design.md#改稿验收)核对。多窗口行为在真机或桌面宿主上核对。

多窗口：

1. 连接一台手机，打开它的「手机屏幕」，再从应用列表打开一个独立应用窗口。
   - Android：系统最近任务里出现两个任务，名称分别对应手机屏幕和该应用。
   - iPad：在台前调度或分屏中出现两个窗口。
   - iPhone：不开新窗口，在应用内进入页面，返回键回到上一页。
2. 再次打开第 1 步里的同一个窗口。系统聚焦原窗口，不新建窗口。
3. 用系统按钮关闭其中一个窗口。另一个窗口的画面继续更新，点击和键盘输入仍然有效，设备仍是已连接。
4. macOS 用 Flutter 3.50 调试时，先关闭远控子窗口再热重启。
5. 在电脑上拖动远控窗口标题栏，位置改变时尺寸应保持不变。分别拖四条边和四个角，确认画面等比缩放、鼠标松开后窗口不跳动。切换底部导航栏、旋转手机后重复操作。用窗口缩放快捷键放大、缩小和恢复，核对恢复后的大小与首次打开一致。部分 Linux 窗口管理器在拖动停稳后才调整比例。

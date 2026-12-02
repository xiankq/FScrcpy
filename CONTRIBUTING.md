# 参与 FScrcpy 开发

## 反馈与讨论

先搜索已有 Issues。同一问题可以在原讨论里补充信息。新问题走「问题反馈」，每条写一个可复现的问题。新建议走「功能建议」，写清使用场景和期望结果。两种表单都接受中文或英文。[创建 Issue](https://github.com/xiankq/FScrcpy/issues/new/choose)

公开讨论请遵守[社区行为准则](CODE_OF_CONDUCT.md)。安全问题请走[私下报告](SECURITY.md)。

## 准备开发环境

基础工具：Flutter 3.50.1、按 `rust-toolchain.toml` 安装的 Rust、Node.js 22、Python 3、Meson、Ninja、NASM。运行完整检查还需要 FRB 生成器和 cargo-expand：

```sh
export PUB_HOSTED_URL=https://pub.flutter-io.cn
flutter pub get --enforce-lockfile
cargo install --locked cargo-expand --version 1.0.127
cargo install --locked flutter_rust_bridge_codegen --version 2.13.0
```

按要构建的平台再装：

| 构建目标 | 额外工具 |
| --- | --- |
| Android 主控应用 | JDK 21、SDK Platforms `android-36` 和 `android-37.0`、Build Tools 37.0.0、NDK 28.2.13676358、CMake 3.22.1。先接受 SDK 组件许可再构建。 |
| Linux x64 / ARM64 | GCC、Clang、CMake、pkg-config，以及 GTK 3、libdrm、libepoxy、libclang、libva 的开发包。ARM64 还需要发行版自带的 ADB。 |
| Windows x64 / ARM64 | Visual Studio 的「使用 C++ 的桌面开发」工作负载和对应架构的工具、Windows SDK、LLVM 的 `clang` 和 `clang-cl`、MSYS2 的 Bash、`make` 和 `diffutils`。 |
| macOS / iOS | Xcode、CocoaPods 和对应平台的 SDK。 |

## 检查改动

- 只改 Flutter 界面时，在 `app/` 下运行 `flutter test --no-pub`。
- 选择测试和人工验收项见[测试说明](test/README.md)。
- 完整检查要先编译当前电脑的 FFmpeg，例如在 Apple 芯片 Mac 上：

```sh
python3 packages/media_codec/tool/build_ffmpeg.py --platform macos --arch arm64
./scripts/check.sh
```

开发 Flutter 页面、窗口宿主和本地化时，见[应用开发说明](app/README.md)。改页面行为或视觉时，同步更新受影响的[产品规格](designs/prod/README.md)、[视觉规范与设计稿](designs/design.md#ardot-画布约定)和代码。重建被控手机上的程序时，按[被控程序构建说明](servers/README.md)准备各自的工具链。

## 翻译界面

以简体中文确认含义，为目标语言写自然、简洁的文案。系统设置名沿用系统的写法，产品名统一写作 FScrcpy。保留占位符及 ICU `select` 的分支键，按目标语言处理复数。按钮、标签页和短状态文案要在窄屏上能读全。源文件、生成命令和布局检查见[界面本地化](app/README.md#界面本地化)。

## 提交 PR

- 写清谁受影响、操作上有什么变化、跑过哪些测试。
- 改界面时附改动前后的截图。
- 改平台集成时写明在哪些平台上验证过；涉及真机的写明平台和连接方式。
- 新功能、依赖升级和清理分成不同的 PR，方便单独审查。

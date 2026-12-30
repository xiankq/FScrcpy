# 参与开发

[提交问题](https://github.com/xiankq/FScrcpy/issues/new/choose)时附复现步骤和预期结果。安全问题请[私下报告](SECURITY.md)。

## 准备开发环境

安装 Flutter 3.50.4、[Rust](rust-toolchain.toml)、[Node.js 26](.github/workflows/ci.yml)、Meson、Ninja、NASM、pkg-config 和 tar。平台依赖见 [CI 环境](.github/actions/setup-build/action.yml)。在根目录运行以下命令。

```sh
export PUB_HOSTED_URL=https://pub.flutter-io.cn
flutter pub get --enforce-lockfile
(cd app && flutter run)
```

| 构建目标 | 额外工具 |
| --- | --- |
| Android 主控应用 | JDK 21、SDK Platforms `android-36` 和 `android-37.0`、Build Tools 37.0.0、NDK 28.2.13676358、CMake 3.22.1。先接受 SDK 组件许可再构建。 |
| Linux x64 / ARM64 | GCC、Clang、CMake 3.19 或更高版本、pkg-config，以及 GTK 3、libdrm、libepoxy、libclang、libva 的开发包。ARM64 还需要发行版自带的 ADB。 |
| Windows x64 / ARM64 | Visual Studio 的「使用 C++ 的桌面开发」工作负载和对应架构的工具、CMake 3.19 或更高版本、Windows SDK、LLVM 的 `clang` 和 `clang-cl`、MSYS2 的 Bash、`make`、`pkgconf` 和 `diffutils`。 |
| macOS / iOS | 安装 Xcode 和目标 SDK，使用 Flutter 默认的 Swift Package Manager。编译 x86_64（含 macOS 通用包）需要支持 `build_version` 的 NASM 3.00 或更高版本。按[构建说明](scripts/README.md)安装所需 Rust 目标。 |

## 翻译界面

保留占位符和 ICU 分支键，复数随目标语言。按[本地化说明](app/README.md#界面本地化)生成文案，并做[布局检查](test/README.md#布局检查)。

## 提交前

```sh
cargo install --locked cargo-expand --version 1.0.132
cargo install --locked flutter_rust_bridge_codegen --version 2.13.0
./scripts/check.sh
```

首次检查会构建 FFmpeg。按 [PR 模板](.github/pull_request_template.md)说明结果。

[应用](app/README.md) · [产品](designs/prod/README.md) · [视觉](designs/design.md) · [构建](scripts/README.md) · [测试](test/README.md) · [发布](docs/releasing.md)

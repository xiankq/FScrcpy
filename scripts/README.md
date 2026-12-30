# 构建脚本

按[开发环境](../CONTRIBUTING.md#准备开发环境)准备依赖。在仓库根目录运行，参数见各脚本的 `--help`。

## 常用命令

```sh
dart scripts/generate.dart --check             # 去掉 --check 更新生成文件
dart scripts/android.dart build --abi all
dart scripts/build_host.dart ios              # 模拟器加 --simulator
./scripts/check.sh                            # 加 --android 验证调试 APK
```

- 桌面安装包用 `dart scripts/build_host.dart <平台> --arch <架构> --installers`。Windows 需 Inno Setup，Linux 打包依赖见 [Packages](../.github/workflows/package.yml)。
- Android 本地签名用 `dart scripts/android.dart init-signing` 配置。构建与 `verify` 可传 `--signer-sha256` 核对指纹。
- [设计 token](design_tokens/README.md) · [本地化](../app/README.md#界面本地化) · [被控程序](../servers/README.md) · [发布](../docs/releasing.md)

## 应用图标

修改 [SVG](../designs/assets/app-icon.svg) 后运行以下命令。

```sh
npm ci --ignore-scripts --prefix scripts/app_icons
npm run generate --prefix scripts/app_icons
npm run check --prefix scripts/app_icons
```

## 原生构建

- ADB 和 scrcpy 由 [Dart hooks](src/native_bridge.dart) 构建动态库。[媒体工作区](../rust/media_codec/Cargo.toml)独立生成 Release 静态库，同一目标的各构建模式共用产物。
- [FFmpeg](../packages/media_codec/tool/build_ffmpeg.dart) 按目标缓存到 `.dart_tool/media_codec/ffmpeg/`，真机和模拟器分开。修改 `CARGO_TARGET_DIR` 用绝对路径并重新配置 CMake。
- Apple 用 `rustup target add` 安装目标。Mac、iOS 真机、模拟器分别用 `aarch64-apple-darwin`、`aarch64-apple-ios`、`aarch64-apple-ios-sim`。通用 Mac 包另需 `x86_64-apple-darwin`。用 Flutter 或 Xcode 的 `Runner.xcworkspace` 构建。

清理前停止构建并保存报告。在 `app/` 内运行 `flutter clean`，回根目录恢复依赖。保留根目录 `build/verified/` 和 `.dart_tool/`。Cargo 清理前用 `cargo clean --dry-run` 核对范围。

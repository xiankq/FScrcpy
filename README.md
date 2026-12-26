<p align="right">简体中文 · <a href="README.en.md">English</a></p>

# FScrcpy

在电脑、平板或另一部手机上查看并操作你的 Android 手机。通过 USB 或无线调试授权后，就能打开手机屏幕、浏览文件和相册，并在两端传送文件。被控手机无需另外安装应用。

![FScrcpy 的 macOS 设备工作台与同一台 Android 设备的远控画面](docs/assets/readme/workbench-zh.jpg)

[下载 FScrcpy](https://github.com/xiankq/FScrcpy/releases) · [项目官网](https://xiankq.github.io/FScrcpy/) · [变更记录](CHANGELOG.md)

## 下载与更新

| 主控平台 | GitHub Releases 下载包 |
| --- | --- |
| Windows | 按系统架构选择 x64 或 ARM64 安装器 `.exe`，也可下载便携 `.zip`，完整解压后运行 `FScrcpy.exe`。 |
| macOS | Apple 芯片选 arm64，Intel 选 x64。打开 DMG，将 FScrcpy 拖入「应用程序」。 |
| Linux | 按系统和架构选择 AppImage、DEB、RPM 或 tar.gz。 |
| Android | 选择与手机架构对应的 APK，或下载以 `-android-universal.apk` 结尾的通用包。 |
| iOS / iPadOS | GitHub 发布页提供 Apple 芯片 Mac 的模拟器包和未签名的真机编译归档。真机安装需要自行签名。 |

桌面包已内置 ADB。Windows 安装器未签名，macOS 应用未经 Apple 公证。下载后可按发布页的 `SHA256SUMS` 或 GitHub 构建来源证明校验文件。各格式的安装、首次打开和校验方法见[下载包说明](docs/releasing.md#怎么选下载包)。

配置了更新渠道的正式包可在「设置 › 关于与更新」手动检查。发现新版后，点击「前往发布渠道」打开下载页。公开预览版请从 GitHub Releases 手动下载新版并安装。

## 第一次连接

1. 在被控 Android 手机上启用「开发者选项」。
2. 连 USB 时打开「USB 调试」并使用支持数据传输的线缆。使用 Wi‑Fi 时，将两台设备连到同一网络，在手机上打开「无线调试」。
3. 在 FScrcpy 中选择「添加设备」，用手机扫屏幕上的二维码，或在「附近设备」里点这台手机。用数据线时选「数据线」，插上后自动连接。手机出现授权请求时，先核对主控设备再允许。
4. 设备显示已连接后，打开设备工作台，选择「打开手机屏幕」「文件」或「相册」。

iPhone 和 iPad 通过无线方式连接。不同主控平台和 Android 版本支持的能力见[平台与能力](designs/prod/compatibility.md)。更多操作见[使用指南](docs/interaction-flow-manual.md)。

## 产品预览

- 用键盘、鼠标、触控板或触控操作整机画面。在支持的设备上，可以把手机应用单独打开为一个窗口。
- 浏览文件和相册，在两端互传文件，并在「传输」查看进度和结果。在电脑上把文件拖到手机画面上就能发送。
- 界面默认跟随系统语言，也可以在「设置 › 语言」中切换。

![桌面上的手机屏幕和独立应用窗口](docs/assets/readme/screen-zh.jpg)

<details>
<summary>查看文件传输和设备连接示意</summary>

![文件、相册和传输进度](docs/assets/readme/files-zh.jpg)

![扫码与附近设备、六位配对码和设备列表](docs/assets/readme/connect-zh.jpg)

</details>

## 从源码运行

按[贡献指南](CONTRIBUTING.md#准备开发环境)安装 Flutter、Rust 和目标平台所需的工具。然后在仓库根目录运行：

```sh
export PUB_HOSTED_URL=https://pub.flutter-io.cn
flutter pub get --enforce-lockfile
cd app
flutter run
```

开发应用见[目录、窗口宿主和本地化](app/README.md)，也可按需查阅[产品规格](designs/prod/README.md)、[视觉规范](designs/design.md)、[构建脚本](scripts/README.md)和[发布流程](docs/releasing.md)。

## 反馈与参与

欢迎用中文或英文[提交问题或建议](https://github.com/xiankq/FScrcpy/issues/new/choose)。涉及设备授权或私人数据的安全问题，请按[安全报告](SECURITY.md)私下提交。参与开发前可以阅读[贡献指南](CONTRIBUTING.md)和[社区行为准则](CODE_OF_CONDUCT.md)。

项目代码使用 [MIT 许可证](LICENSE)。随附的外部组件和素材沿用各自的许可证，详见[第三方声明](THIRD_PARTY_NOTICES.md)。

<p align="right">简体中文 · <a href="README.en.md">English</a></p>

# FScrcpy

用电脑、平板或手机控制已授权的 Android 设备，浏览相册、双向传文件，也可在支持的设备上单独打开应用窗口。被控设备无需安装应用。

![设备工作台与 Pixel 8 Pro 远控画面](docs/assets/readme/workbench-zh.jpg)

*左侧为使用示例数据的工作台截图，右侧为手机画面示意。*

[下载 FScrcpy](https://github.com/xiankq/FScrcpy/releases) · [项目官网](https://xiankq.github.io/FScrcpy/) · [变更记录](CHANGELOG.md)

## 快速开始

按平台[选择并校验安装包](docs/releasing.md#怎么选下载包)。Windows 安装器未签名，macOS 应用未经公证，iPhone 和 iPad 真机需自行签名。

1. 两台设备连入同一 Wi-Fi，在 FScrcpy 点「添加设备」。
2. 在被控手机打开「开发者选项 › 无线调试 › 使用二维码配对设备」，扫描 FScrcpy 显示的码。
3. 核对主控设备后允许调试，在工作台点「打开手机屏幕」。

[使用指南](docs/interaction-flow-manual.md) · [平台限制](designs/prod/compatibility.md) · [源码运行](CONTRIBUTING.md#准备开发环境)

![桌面上的手机屏幕和独立应用窗口](docs/assets/readme/screen-zh.jpg)

<details>
<summary>查看文件传输和设备连接示意</summary>

![文件、相册和传输进度](docs/assets/readme/files-zh.jpg)

![扫码与附近设备、六位配对码和设备列表](docs/assets/readme/connect-zh.jpg)

</details>

[反馈](https://github.com/xiankq/FScrcpy/issues/new/choose) · [私下报告安全问题](SECURITY.md) · [参与开发](CONTRIBUTING.md) · [行为准则](CODE_OF_CONDUCT.md) · [MIT 许可证](LICENSE) · [第三方声明](THIRD_PARTY_NOTICES.md)

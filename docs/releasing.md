# 发布 FScrcpy

## 试打包

在 GitHub **Actions › Packages › Run workflow** 为候选分支试打包，从本次运行的 **Artifacts** 下载产物。构建配置、打包工具或依赖锁变更合入 `main` 时也会自动试打包。Windows 构建耗时可用该工作流的 `windows_timing` 选项单独排查。

试打包会检验原生库和资源，并在运行器上试装 Windows 安装器及 Linux DEB。用实际设备验证启动、连接和覆盖安装。Android 试打包使用调试签名，覆盖安装的验收应使用与旧版签名一致的发布包。

## 发布前检查

- 用上一版与候选版核对覆盖安装。Android 应用 ID、Apple Bundle ID、桌面应用标识、数据目录及签名发生变化时，先验证迁移或重装流程，并在版本说明里告诉用户。
- Android 公开预览和正式版共用发布签名。`release` 环境使用 [Packages 工作流](../.github/workflows/package.yml) 声明的签名 Secrets，`ANDROID_SIGNER_SHA256` 保存证书 SHA-256 指纹。用 `apksigner verify --print-certs 旧版.apk` 核对上一版，再配置发布环境。密钥库和密码存放在密钥管理器中。
- 新增或更换分发组件、字体、截图或插画时，确认可以公开分发，并更新[第三方声明](../THIRD_PARTY_NOTICES.md)或[设计素材来源](../designs/assets/README.md)。媒体库、补丁或构建方式有变化时，按下文核对媒体源码归档并实测重新链接。
- 公开入口有变更时，用普通 GitHub 账号检查 Issues 表单和[私下安全报告](../SECURITY.md)入口。

## 发布预览版或正式版

1. 更新 `app/pubspec.yaml` 的版本和构建号。每次公开新包都递增构建号。把面向用户的变更写进 [CHANGELOG.md](../CHANGELOG.md) 对应的版本节，例如 `## 0.2.0`。
2. 将改动合入 `main`，为通过推送 CI 的候选提交创建发布标签。标签决定渠道：`v0.2.0-preview.1` 发布公开预览版，`v0.2.0` 发布正式版。有上一正式版时，正式发布的基础版本号和构建号均须高于上一版。
3. **Release** 工作流等待该提交的 **CI** 和全部打包作业成功。收到环境审核请求时核对标签和 Android 签名。工作流会生成构建来源证明，在草稿中核对上传后的文件和 SHA-256，再公开发布。
4. 从公开的发布页下载本次包，核对文件校验值并按实际提供的平台试装。Android 从上一已发布版本覆盖并打开应用，Windows 试装安装器并启动便携包，Linux 试装对应包并启动 AppImage，macOS 从下载的 DMG 安装并打开。确认原设备记录和设置仍可读取。

公开预览标记为 **Pre-release**。正式版标记为 **Latest**。两者都附带更新清单、iOS 模拟器包、未签名的真机 IPA 和真机编译归档。iOS 真机公开分发需另行配置 Apple 签名及 TestFlight 或 App Store。

GitHub 的 macOS 机器紧张时，排队约 15 分钟仍没分到机器的作业会显示为已取消，提示 `The job was not acquired by Runner`。这不是构建超时，调大 `timeout-minutes` 没有作用。[Rerun unassigned jobs](../.github/workflows/rerun.yml) 会自动重跑这类作业，最多到第 8 次，已完成的包会保留。同一次运行里还有其他失败时不会自动重跑，先处理那个失败。

上传中断时重跑失败的工作流。它会复用草稿里校验和一致的附件。已公开的版本有问题时，递增版本或构建号并发布修正版，保留旧发布供用户核对来源。

### 验证应用更新

正式 Android、Windows、macOS、Linux 和 iOS 包从 GitHub 最新正式发布读取 `release-feed.json`。清单保留历次正式版本的记录和对应下载页。每个公开预览附带只含自己的同名清单，用户打开「接收预览版更新」后，应用从仓库的发布列表找到最近一份。Actions 试打包不配置更新源。

清单由[发布脚本](../scripts/release.dart)生成，字段和校验以 [`AppRelease.fromJson`](../app/lib/core/platform/app_release.dart) 为准。每条新记录的 `installers` 以附件文件名为键，保存字节数和 SHA-256。旧客户端仍可使用原有的 `url` 打开发布页。

可在 GitHub Actions 仓库变量 `UPDATE_CDNS` 填写用英文逗号分隔的公开 HTTPS 目录，例如 `https://cdn.example.org/fscrcpy`。发布前配置镜像，让每个目录下的 `<标签>/<附件文件名>` 返回与 GitHub 相同的原始文件。工作流用 `--cdn-base` 将目录写入该版清单的 `cdns`，不会上传到 CDN。留空时只提供 GitHub 和 GH Proxy。请勿填入凭据或带查询参数的地址。

1. 以未登录状态打开 [正式版更新清单](https://github.com/xiankq/FScrcpy/releases/latest/download/release-feed.json)。首个正式版公开后，确认清单可下载，且最新记录中的版本、构建号和 GitHub 发布页与安装包一致。
2. 在已配置同一更新源的较低版本中打开「设置 › 关于与更新」，手动检查。核对「发现新版本」显示的版本与摘要，确认「下载更新」留在应用内，「前往发布页」打开该版下载页。首次正式发布时，可用配置同一地址的较低版本测试包代替旧正式包。
3. 逐个选择下载源，核对实际包名、大小、校验值。断开直连，确认自动模式切换来源。取消下载后重试，用损坏的镜像包确认无法进入安装。关闭弹窗再回到设置，检查进度和安装入口。
4. Android 点「安装更新」，核对来源授权和安装确认，取消后重试。iOS 和无适用包的版本只验收发布页入口。
5. 桌面端点「安装并重启」，确认应用在原位置重新打开。Windows 分别检查安装版的安装目录与卸载入口、便携 ZIP 的用户文件。macOS 检查 DMG 已卸载且原位置的应用已替换。Linux 分别检查 AppImage 保留文件名和执行权限、tar.gz 保留用户文件、DEB 和 RPM 的 PackageKit 授权与安装。没有 pkcon 时核对「安装更新」打开系统安装器，完成后手动重启。
6. 用临时安装目录验收取消退出、目录只读和新版启动失败。确认取消退出时不会执行待处理的文件替换，准备失败时可重试或打开发布页，便携版替换失败时能恢复原文件。重启后核对版本、设备记录和设置。

## 怎么选下载包

| 平台 | 安装与首次启动 |
| --- | --- |
| Windows | 按架构下载安装器或便携 ZIP。便携版需完整解压，再运行 `FScrcpy.exe`。从可信的发布页下载并校验来源后，若 SmartScreen 拦截，可在「更多信息」选择「仍要运行」。 |
| macOS | Apple 芯片选 arm64，Intel 选 x64。打开 DMG，将 FScrcpy 拖进「应用程序」。应用使用临时签名，未经 Apple 公证。校验来源后若系统阻止打开，先尝试启动，再在「系统设置 › 隐私与安全性」选择「仍要打开」。 |
| Linux | Debian、Ubuntu 可用 DEB，Fedora 可用 RPM。AppImage 需加执行权限，缺少 FUSE 时可设置 `APPIMAGE_EXTRACT_AND_RUN=1` 运行，也可解压 tar.gz 后运行 `bundle/fscrcpy`。 |
| Android | 不确定手机架构时选通用 APK。覆盖安装需保持签名兼容，并使用较高构建号。 |
| iOS / iPadOS | 真机下载未签名 IPA，自行签名后安装。需要原始 `Runner.app` 时下载真机编译归档。在 Apple 芯片 Mac 上解压模拟器包，把 `Runner.app` 拖进已启动的模拟器。 |

桌面包已内置 ADB。Linux 包以 Ubuntu 24.04 为构建基线。AppImage 和 tar.gz 仍需系统 GTK 3 与媒体相关库，ARM64 还需 libusb 1.0 和 zlib。在 Linux 上用 USB 时，系统需要允许当前用户访问被控手机。使用系统托盘需安装 libayatana-appindicator3。

### 校验下载

用 `SHA256SUMS` 中同名文件的值核对下载。macOS 可运行 `shasum -a 256 文件名`，Linux 用 `sha256sum 文件名`，Windows 在 PowerShell 中用 `Get-FileHash -Algorithm SHA256 文件名`。

带有 GitHub 构建来源证明的附件可用 `gh attestation verify 文件名 --repo xiankq/FScrcpy` 核对构建仓库。

## 替换 FFmpeg 后重新构建

安装包里的媒体模块静态链接了 FFmpeg。从同一个 Release 下载项目源码和对应的 `media-source.tar.gz`，其中包含上游源码、补丁、锁文件和构建脚本。

1. 按[开发环境](../CONTRIBUTING.md#准备开发环境)安装 Flutter、Rust 和平台 SDK。解压源码后，在仓库根目录使用 README 中的 Pub 镜像恢复锁定依赖。
2. 解压媒体源码归档，将其中 `upstream/` 下的归档原名复制到仓库的 `.dart_tool/media_codec/source/`。解压 FFmpeg 上游归档，先应用 `packages/media_codec/third_party/ffmpeg.lock.json` 里已有的补丁，再将你的改动保存为 Git 补丁。把补丁放进 `packages/media_codec/third_party/patches/`，并在锁文件中追加相对路径和 SHA-256。
3. 用目标平台的[构建脚本](../scripts/README.md#常用命令)重新构建。安装新包并打开一段视频或一次远控画面，确认媒体模块能正常解码。

## 项目官网

官网由 `main` 分支的 `/docs` 发布到 GitHub Pages。在仓库根目录运行 `python3 -m http.server 4173 --bind 127.0.0.1 --directory docs` 即可预览。

下载区使用 GitHub 的公开 Releases，API 不可用时读取[官网备用版本](site/release.json)。公开新版后核对官网下载入口，并同步备用记录。官网备用记录和应用读取的 `release-feed.json` 分别维护。

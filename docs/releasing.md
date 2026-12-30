# 发布 FScrcpy

## 试打包与发布

1. 在 [Packages](../.github/workflows/package.yml) 选择候选分支，从 Artifacts 取包验证启动、连接和数据迁移。试包无更新源，Android 使用调试签名。
2. 公开包递增 [构建号](../app/pubspec.yaml)，在 [CHANGELOG](../CHANGELOG.md) 的 `## X.Y.Z` 下至少写一条 `- ` 开头的变更。正式版本号也须高于上一正式版。
3. 预览和正式版共用 Android 发布签名。用 `apksigner verify --print-certs 旧版.apk` 核对 `release` 环境的 `ANDROID_SIGNER_SHA256`。新增分发内容须核对许可，更新[第三方声明](../THIRD_PARTY_NOTICES.md)和[素材来源](../designs/assets/README.md)。
4. 在 `main` 通过推送 CI 的提交上打 `vX.Y.Z-preview.N` 或 `vX.Y.Z` 标签。[Release](../.github/workflows/release.yml) 校验并发布。上传中断可重跑失败作业，已公开的包用新版本修正。
5. 从发布页下载并验证覆盖安装、设备记录和设置。应用标识、签名或目录变化须在发布说明中交代迁移方式。

## 验证应用更新

[发布脚本](../scripts/release.dart)生成 `release-feed.json`，格式见 [AppRelease](../app/lib/core/platform/app_release.dart)。[正式版清单](https://github.com/xiankq/FScrcpy/releases/latest/download/release-feed.json)保留历史版本，每份预览清单只含本版。

可选镜像在 `UPDATE_CDNS` 填入逗号分隔的公开 HTTPS 目录，不含凭据或查询参数。另行同步 `<标签>/<附件文件名>`。用旧版验证[更新流程](../designs/prod/README.md#关于与更新)，覆盖切换来源、损坏包拦截、取消和替换失败回滚。

## 怎么选下载包

| 平台 | 安装 |
| --- | --- |
| Windows | 按架构选未签名的 EXE 安装器，或完整解压便携 ZIP 后运行 `FScrcpy.exe` |
| macOS | Apple 芯片选 arm64，Intel 选 x64。从 DMG 拖入「应用程序」。应用未经 Apple 公证 |
| Linux | 选 DEB、RPM、AppImage 或 tar.gz。AppImage 需执行权限，解压版运行 `bundle/fscrcpy` |
| Android | 按架构选 APK，不确定时选通用包。覆盖安装需签名兼容 |
| iOS、iPadOS | 真机 IPA 或归档需自行签名。模拟器包仅供 Apple 芯片 Mac 使用 |

Linux 以 Ubuntu 24.04 为基线。AppImage 和 tar.gz 依赖系统 GTK 3 和媒体库，ARM64 还需 libusb 1.0 和 zlib。

对照 `SHA256SUMS` 核验文件。含构建证明的附件可运行 `gh attestation verify 文件名 --repo xiankq/FScrcpy`。

## 替换 FFmpeg 后重新构建

安装包里的媒体模块静态链接了 FFmpeg。从同一个 Release 下载项目源码和对应的 `media-source.tar.gz`，其中包含上游源码、补丁、锁文件和构建脚本。

1. 按[开发环境](../CONTRIBUTING.md#准备开发环境)安装 Flutter、Rust 和平台 SDK。在项目源码根目录恢复锁定依赖。
2. 解压媒体源码归档，将其中 `upstream/` 下的归档原名复制到仓库的 `.dart_tool/media_codec/source/`。解压 FFmpeg 上游归档，先应用 `packages/media_codec/third_party/ffmpeg.lock.json` 里已有的补丁，再将你的改动保存为 Git 补丁。把补丁放进 `packages/media_codec/third_party/patches/`，并在锁文件中追加相对路径和 SHA-256。
3. 用目标平台的[构建脚本](../scripts/README.md#常用命令)重新构建。安装新包并打开一段视频或一次远控画面，确认媒体模块能正常解码。

## 项目官网

GitHub Pages 发布 `main` 的 `/docs`。公开新版后核对下载入口并同步[官网备用记录](site/release.json)。本地预览用 `python3 -m http.server 4173 --bind 127.0.0.1 --directory docs`。

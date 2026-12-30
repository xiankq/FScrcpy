# 第三方组件和素材

随源码和安装包分发的第三方组件与素材适用各自的许可证。

| 组件 | 随仓库或安装包提供的内容 | 来源与许可 |
| --- | --- | --- |
| scrcpy | Android 被控端使用的 scrcpy server 与许可文件 | [仓库内构建说明](servers/vendor/README.md) · [scrcpy 上游许可](https://github.com/Genymobile/scrcpy/blob/master/LICENSE) |
| Android desugar_jdk_libs | scrcpy server 的 Android 兼容库、对应源码归档、许可与附加条款 | [保留的组件和材料](servers/vendor/) |
| Android SDK Platform-Tools | Windows、macOS 和 Linux x64 下载包内置的 ADB 及随附许可 | [固定版本与校验和](packages/adb/third_party/platform-tools.lock.json) · [Android SDK 条款](https://developer.android.com/studio/terms) |
| Ubuntu Android Debug Bridge | Linux ARM64 下载包内置的 ADB、配套库和随附许可 | [Ubuntu 软件包](https://packages.ubuntu.com/noble/arm64/adb) · [锁定的来源与校验和](packages/adb/third_party/platform-tools.lock.json) |
| FFmpeg 和 dav1d | 媒体解码库、随包声明、所用版本与补丁 | [依赖、来源和补丁](packages/media_codec/third_party/) · [FFmpeg 分发说明](https://ffmpeg.org/legal.html) · [dav1d 上游](https://code.videolan.org/videolan/dav1d) |
| png | 原生截图编码及压缩依赖，许可随 Flutter 应用打包 | [image-rs/png](https://github.com/image-rs/image-png) · [许可](packages/media_codec/third_party/png-LICENSE.txt) |
| nv-codec-headers / libva | Linux 媒体构建用头文件、随桌面包提供的 libva 与其声明 | [nv-codec-headers 固定版本](packages/media_codec/third_party/nv-codec-headers.lock.json) · [libva 上游](https://github.com/intel/libva) |
| 设计素材 | 设计稿中的示例照片、Android 应用图标与 MiSans 字体 | [设计素材来源](designs/assets/README.md) · [MiSans 来源与许可](designs/assets/fonts/misans/README.md) |

GitHub Release 附带媒体库的对应源码、校验文件、补丁和构建脚本。应用包保留原生依赖随附的许可。修改或替换媒体库时，请使用同一版本的项目源码和媒体源码归档。[替换 FFmpeg 后重新构建](docs/releasing.md#替换-ffmpeg-后重新构建)

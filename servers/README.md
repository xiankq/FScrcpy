# 被控临时程序

通过已授权的 ADB 部署并临时运行，手机无需安装配套 APK。

## 职责划分

| 程序 | 职责 |
| --- | --- |
| [ADB](../packages/adb/README.md) | 文件传输和普通命令 |
| [scrcpy server](vendor/README.md) | 视频、音频、输入、文本剪贴板和已安装应用列表 |
| [companion](companion/README.md) | 通知和原动作、通话观察、运行任务、图标、限大小缩略图 |
| [文件助手](helpers/README.md) | 严格的目录操作和原子写入。普通 `mv -n` 无法兼顾拒绝覆盖与准确报错 |

## 构建

在仓库根目录恢复 Flutter 依赖后，统一使用 [build.dart](build.dart)。

```sh
dart --disable-dart-dev servers/build.dart --check
dart --disable-dart-dev servers/build.dart --update companion helpers assets
dart --disable-dart-dev servers/build.dart --rebuild companion helpers
```

`--check` 离线检查，`--update` 写入产物，`--rebuild` 临时重建后逐字节比较。`assets` 最后同步到 `app/assets/servers/`。按被控设备 ABI 选择文件助手，主控拆包仍保留全部 ABI。[许可与源码](vendor/README.md#许可证与对应源码)

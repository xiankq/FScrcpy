# media_codec

[公开接口](lib/media_codec.dart)解码压缩视频并播放 48 kHz 双声道有符号 16 位 PCM。压缩包留在原生层。

## 播放与释放

1. 用 `MediaCodecController.video()` 创建控制器，等待 `open(source)`。
2. 将 `MediaCodecView.controller(controller)` 挂入可见组件树，再等待 `waitForPresentation()`。部分平台在光栅化时才导入纹理。
3. 打开失败或超时也在 `finally` 等待 `dispose()`。释放失败保留控制器重试。来源与输出分别释放，进程内标识和地址禁止持久化、跨库复用或写入日志。

分别验证解码、纹理、合成、屏幕呈现和声音。PCM 计数只表示接收量。恢复解码时依次重放参考帧，只发布最后一帧。Android 更换窗口后等解码器解除引用再释放旧窗口。

## 构建

默认按[原生构建](../../scripts/README.md#原生构建)准备 FFmpeg。外部安装用 `dart tool/build_ffmpeg.dart --platform … --arch … --prefix …`，将 `MEDIA_CODEC_FFMPEG_ROOT` 设为输出目录绝对路径。一个目录只供匹配的目标和工具链使用，iOS 模拟器加 `--sdk iphonesimulator`。[补丁与对应源码](third_party/patches/README.md)

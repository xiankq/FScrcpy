# 被控程序维护

按[职责划分](README.md#职责划分)查对应程序。改协议同步调用方，在目标 Android 版本验证。只清理本次创建的资源，未确认退出时保留标识和清理任务。

按[构建说明](README.md#构建)同步源码、清单、产物和应用资源，保留许可及对应源码。在根目录运行 `dart --disable-dart-dev servers/build.dart --check`。

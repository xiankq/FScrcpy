# scrcpy

[公开接口](lib/scrcpy.dart)提供捕获、控制和原生媒体源。窗口、重连与音频路由由应用管理。

## 创建

1. 将 [server JAR](../../servers/vendor/README.md) 字节、身份路径和数据目录传给 `createNativeScrcpyHost`。`host.adb` 与 `host.scrcpy` 必须来自同一动态库，禁止混用独立 adb 句柄。
2. 用 `ScrcpyClient.createSession` 创建会话，调用 `start()`，将 `info.source` 交给[播放器](../media_codec/README.md)。先启动应用时依次调用 `startControl()`、`sendControl()`、`awaitMedia()`。
3. 控制回执只表示对应的提交、写出或剪贴板确认。应用执行结果另行核对。

## 资源归属

- 创建者拥有捕获。`attach` 只观察，关闭只解除自身订阅。渲染器独立附着和释放媒体源。流结束但没有终止回执时结果未知。
- 在 `finally` 中等待 `session.close()`，失败时保留原对象重试。创建取消且清理失败时从 `ScrcpyCreationCleanupFailure.session` 取回对象。
- 断线后关闭只确认本机释放。核实新连接属于同一设备后用 `cleanConnectionResidue` 清理旧进程和部署文件。屏幕设置恢复单独核验。
- isolate 重启后用当前 lease 调用 `restoreNativeScrcpyHost`，按 [ADB 规则](../adb/README.md#isolate-重启后接管)认领连接，等待 `drainConnection` 后恢复业务。

## 显示与媒体

按进程创建记录确认显示器归属，编号和名称均可复用。桌面模式要求 Android 17 和系统装饰。只读预览关闭控制、声音、剪贴板和上电，源屏消失时主动关闭捕获。仅当服务端明确报告时判定发送超时。

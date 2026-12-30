# adb

[公开接口](lib/adb.dart)负责连接和设备服务。桌面随包分发[固定版本 ADB](third_party/platform-tools.lock.json)，移动端用 [Rust 直连](../../rust/adb/README.md)。设备记录和重连由应用管理。

## 连接

- 独立使用时将 `createNativeAdbApi()` 返回的绑定传给 `AdbHost.prepare`。配合 [scrcpy](../scrcpy/README.md#创建) 时用同一动态库的 `host.adb`。释放全部设备活动后再关闭宿主。
- 操作和关闭连接使用 `AdbDevice.id`。连接编号、PID、序列号和地址只用于识别。
- 直连首次使用时创建持久身份，损坏时保留原文件。后台重连用 `authorize: false`。配对结果未知时先核对，取消不会撤销已有信任。
- Android 保留 `UsbDeviceConnection` 至断开或未交付的 attempt 清理完成。需要重试清理时保留 `beginUsbFdConnection` 返回的对象。

## 操作与关闭

- 每个 session 同时限一个读者和一次写入。上传用 `finish()`，shell 用 `closeStdin()`。取消只发信号，`close()` 才等待释放。失败时用原对象重试，探针需单独关闭。
- 事件流缺终止回执时返回 `result_unknown`。区分已写出、已执行和断线。Push 中断可能留下部分文件，Pull 不覆盖已有目标。
- `adb_cleanup_unconfirmed` 需继续清理。`official_connect_result_unknown` 需确认原 [server 退出](../../rust/adb/README.md#官方-adb-进程的生命周期)才能重建宿主。

## isolate 重启后接管

用原库绑定和当前 lease 恢复宿主，等旧握手和未交付资源收尾。分别认领 server 和连接，`claimConnection` 成功后旧句柄失效。

## 本机文件

`createNativeLocalFiles()` 仅支持 Android 和 Linux，调用方指定根目录、容量与截止时间。提交未知时保留目标，禁止重放。借用的文件描述符保留到复制或关闭确认，旧 worker 和描述符清理完成后才能接管 scope。

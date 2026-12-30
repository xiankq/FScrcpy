# Android 文件助手

[助手](../../rust/adb/device_fs_helper/) 以 shell 身份执行。[主控](../../rust/adb/api/src/file_helper.rs)在本次私有目录内核验并从同一描述符执行。路径按原始字节传递，JSON 中的 `nameHex` 为文件名十六进制。

## 文件身份与恢复

- 删除和重命名使用选中时的 `identity`。先固定父目录和对象，再核验身份并原子移入同目录隔离区。再次比较设备号和 inode，重命名会改变 ctime。目标已被调换时返回 `ESTALE`。
- 递归删除不跟随符号链接，中断可能只完成一部分。重命名失败不退回复制删除。
- 失败只允许无覆盖恢复。恢复失败时向用户展示 `recoveryPathHex` 对应路径。禁止批量清理 `.interop-mutation-*`，其中可能有用户文件。结果未知先刷新核对。

## 构建

Linux 或 macOS 使用 [manifest](manifest.json) 中的 Rust 和 NDK。优先读取 `ANDROID_NDK_HOME`。[统一构建](../README.md#构建)后运行以下测试。

```sh
cargo +1.101.0 test --locked --manifest-path rust/adb/device_fs_helper/Cargo.toml
```

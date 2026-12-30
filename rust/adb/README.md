# interop-adb

[公开接口](src/lib.rs) · [Dart 调用](../../packages/adb/README.md) · [AOSP 协议](https://android.googlesource.com/platform/packages/modules/adb/+/1cf2f017d312f73b3dc53bda85ef2610e35a80e9/)

## 连接

- `Client` 克隆共用连接。取消只通知操作，等待关闭前先释放外部 writer。`is_closed()` 只反映已观察到的关闭。
- `connect_server` 绑定官方 server 返回的 transport ID，失败不回退到直连。mDNS 仅提供发现事件，调用方核实身份并选择地址。
- 配对端口与连接端口分开。`_adb-tls-connect` 显式指定 `TlsPolicy::Required`，官方 server 还需匹配发现记录。Required 拒绝明文降级，但不固定服务端证书。
- 直连提交公钥后，手机拒绝授权可能无回包。此时到期返回 `AuthorizationRequired`。Android USB 即使复制了 fd 也须保留 Java 连接对象。

## 协议约束

- 数据消费后才发 ACK，双方均支持延迟 ACK 才启用突发模式。旧协议保留校验和及协商载荷上限。USB 保留帧边界和零长度包。
- 旧 shell 合并输出，退出码未知。原始流不支持半关闭。普通文件走 [SYNC](src/sync.rs)，路径按原始字节传输。旧 STAT 无法区分无权限和不存在。
- 释放 `ReverseBinding` 后仍需 `reverse_remove`。`reverse_remove_all` 会影响其他主机建立的监听。官方 server 后端只清理原 transport 上自己的映射。

## 官方 ADB 进程的生命周期

宿主退出时回收子进程。PID 可复用，禁止按 PID 或路径认领旧进程。

| 平台 | 约束 |
| --- | --- |
| Linux、Android | 独立监督器通过控制套接字 EOF 检测宿主退出，目标随监督器死亡而退出。需要 pidfd、可执行 memfd 和 `/proc/self/fd` |
| macOS | 从用户私有临时目录执行监督器。单独强杀监督器可能遗留目标进程 |
| Windows 10+ | 创建进程时加入不可脱离的 Job，宿主退出后内核关闭 Job 并终止进程树 |

```sh
cargo test -p interop-adb
cargo test -p interop-adb-api target_dies_with_force_killed_host
```

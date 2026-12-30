# Android companion

[临时 DEX](src/com/interop/companion/Main.java) 以 shell 身份运行。[主控](../../app/lib/core/companion/companion_service.dart)通过认证后的 socket 逐行收发 JSON，按 `requestId` 匹配。凭据和通知动作仅驻留内存。

- 用 `observation.set(enabled, epoch)` 控制监听。通知由原 `contentIntent` 打开，清除不改变原应用的已读状态。
- 只能观察汇总通话状态和打开电话界面。`calls.action` 返回 `call_targeting_unavailable`，通话音频状态未知。
- 只查当前用户的运行任务。缩略图在子进程生成，清理未确认时返回 `media_cleanup_unknown`。
- socket 断开后注销监听。确认进程退出后再删 JAR。

[构建](../README.md#构建)需 JDK 21、Android SDK Platform 36 和 Build Tools 37.0.0。

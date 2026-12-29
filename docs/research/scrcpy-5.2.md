# scrcpy 5.0.1 到 5.2 对 FScrcpy 的影响

这次升级对日常控制最有价值的变化是能分清“画面已到”和“目标应用已打开”，并让窗口缩放、设备重排、声音恢复各自独立。Android 17 桌面需要显式开启，依赖被控设备的系统启动器。

分析依据是 [5.0.1 到 5.2 的上游差异](https://github.com/Genymobile/scrcpy/compare/v5.0.1...v5.2)、[5.1 发布说明](https://github.com/Genymobile/scrcpy/releases/tag/v5.1)、[5.2 发布说明](https://github.com/Genymobile/scrcpy/releases/tag/v5.2) 和本仓库的调用路径。验证使用 Android 17 只读模拟器和仓库内的服务端，协议实验不代表 Flutter 客户端端到端真机验收。

设备管理里的远控设置可对照[接入前](scrcpy-5.2/settings-before.png)和[接入后](scrcpy-5.2/settings-after.png)的界面。两图使用同一 Flutter 组件测试环境，模拟被控设备运行 Android 17，展示默认设置。

## 版本边界

[依赖升级 PR #10](https://github.com/xiankq/FScrcpy/pull/10) 保留 scrcpy 5.0.1。[窗口改动 PR #9](https://github.com/xiankq/FScrcpy/pull/9) 处理主控窗口比例。下文同时考察本地的 5.2 接入，未把两份 PR 当作已发布版本。

本地 [5.2 构建清单](../../servers/vendor/manifest.json) 对应上游提交 [ac19d5fc](https://github.com/Genymobile/scrcpy/tree/ac19d5fc07d4fa6c14afd90c9f882952f7a5b59b)。检查本地 JAR 的 `classes.dex` 能找到 `vd_name`、`vd_desktop_mode` 和音视频发送超时消息。对照[主会话启动参数](../../rust/scrcpy/src/config.rs)和[能力查询进程](../../app/lib/core/devices/scrcpy_query_process.dart)，两条启动路径都传入 5.2。新建独立显示使用短代号，只有用户主动打开手机桌面时才启用桌面参数。

## 升级后实际改变了什么

FScrcpy 将上游 Android 程序重新打包，由 Rust 直接启动、收发媒体和控制消息，Flutter 管理窗口与业务状态。上游 Linux、macOS、Windows 客户端的 SDL、录制和解码逻辑不随 JAR 更新。仓库的 API 21–23 兼容构建只解决基础运行环境问题，各能力仍受 Android 版本和设备实现限制。见[打包说明](../../servers/vendor/README.md)、[启动参数](../../rust/scrcpy/src/config.rs)、[控制会话](../../app/lib/core/control/control_session_service.dart)和[平台规格](../../designs/prod/compatibility.md)。

| 上游变化 | FScrcpy 获益及条件 |
| --- | --- |
| 5.1 在 Android 17 上调整新显示器启动应用，5.2 改为显式开启 | 5.1 的策略可能导致应用浮窗化，部分机型甚至无法启动。5.2 默认关闭。直接从 5.0.1 升级时，普通独立应用窗口仍走常规显示路径。[上游说明](https://github.com/Genymobile/scrcpy/releases/tag/v5.2) · [创建标志][vd] |
| 5.1 增加虚拟显示名称和显示器详情，列表查询不再被日志等级屏蔽。5.2 修正显示编号前缀误匹配 | 上游通过 dumpsys 兜底读取时，查询 1 不再误中 10。显示器列表与应用、编码器共用查询进程及清理机制。[显示列表][list] · [编号修正](https://github.com/Genymobile/scrcpy/commit/ca10a884) · [查询入口](../../app/lib/core/devices/scrcpy_server_queries.dart) |
| 5.1 改善旋转、捕获初始化和退出 | 主屏此前开启自动旋转时，手动旋转后延迟 10 ms 再恢复自动旋转。过早的虚拟显示缩放请求会被忽略。捕获初始化失败时释放编码器，退出时处理待写的清理状态。可直接受益，仍须核对最终画面、设备设置和进程退出。[旋转](https://github.com/Genymobile/scrcpy/commit/c2526a66) · [缩放][vd] · [释放](https://github.com/Genymobile/scrcpy/commit/946892f3) · [清理](https://github.com/Genymobile/scrcpy/commit/1b6e22a3) |
| 5.1 加入媒体写超时，修正原始音频兼容性检查和启动后错误处理 | 会改变卡顿、断流时的表现。音频与视频分用进程的设计有利于隔离故障。[媒体套接字][socket] · [原始音频][raw] · [设备音源](../../app/lib/core/media/device_audio_service.dart) |
| 5.2 修复 Quest 1 捕获 | 上游收窄对特定 Oculus 型号的兼容处理。适合作为实机回归项，不能据此宣称全部 VR 设备兼容。[设备判断](https://github.com/Genymobile/scrcpy/commit/eb5bd7eb) |

## 取舍与交付顺序

| 顺序 | 用户能感知的变化 | 先验证什么 | 相对工作量 |
| --- | --- | --- | --- |
| 1 | 窗口拖到哪里就显示在哪里，松手后文字变清晰 | 先测本地反馈和远端新帧两个时间点，再决定是否改防抖。整机维持锁定比例 | 中 |
| 2 | 打开应用失败时不误报成功、不重复打开 | 针对现有启动路径加入显示器与任务核对，另做发送超时和慢挂载测试 | 中 |
| 3 | 声音掉线时可单独重连。支持辨认外接屏及各独立窗口 | 先接只读列表与名称，再试外接屏预览。热拔插后不把输入转发到其他屏 | 中 |
| 4 | 在支持的手机上打开一个带系统桌面和浮窗的独立工作区 | 必须先解决多任务确认、焦点、关闭后的任务去向。按设备显式试用 | 高 |

第 1、2 项可并行推进。先让现有用户受益，再按设备开放新模式。工作量只按跨层改动和验证范围比较，不代表人日估算。

## P0　先分清画面就绪和应用启动成功

[启动流程](../../app/lib/core/control/control_session_service.dart)从本次进程日志取得唯一显示编号，发送一次启动请求。写入完成后标记为 `sent`。收到媒体后，还需通过[任务核对](../../app/lib/core/control/session_shell.dart)确认显示器上的目标任务可见、顶部组件属于目标应用，才标记为 `observed`。移动既有任务时还要核对原任务号。

独立应用的可见性核验要求匹配的根任务唯一且只有一个子任务。达到查询上限或超过核验时间仍不能确认时，进入待核对记录，避免把启动器、授权页或同名任务误认成成功。此策略可能增加首屏等待，在厂商修改了任务输出的手机上也可能保守地拒绝确认。多应用桌面不沿用单任务假设。

[现有规则](../../designs/prod/interaction-rules.md)要求提交后结果未知时不自动重放。首帧超时、切换桌面模式、重连都不能触发再次启动。只有确定未提交，或用户核对并结束本次尝试后，才可由用户选择另一种方式。验收覆盖同包多任务、启动器先出帧、权限弹窗、目标跑到手机主屏、提交后断线。记录每次操作的启动指令次数、目标显示器确认率和未知结果率。

## P0　拖动跟手与远端重新排版

- **整机窗口**继续在主控系统窗口层锁定视频内容比例。拖动一条边时即时联动另一边，工具条等固定区域单独计算。单纯放大不应写手机物理分辨率。上游 5.1 的[物理像素](https://github.com/Genymobile/scrcpy/commit/8b585e5f)和[高分屏修正](https://github.com/Genymobile/scrcpy/commit/154fa466)属于其客户端。FScrcpy 要测的是[本地窗口](../../app/lib/router/desktop_remote_window.dart)跨 1×、2× 屏时内容比例、光标落点及是否发生来回跳动。
- **独立应用窗口**的 flex display 在 [5.0.1 就存在](https://github.com/Genymobile/scrcpy/blob/v5.0.1/doc/virtual-display.md)。开启自动比例或像素适配后，[本地调度](../../app/lib/pages/control/remote_display_sizing.dart)每 80 ms 取最新目标，设备端[合并调整][debounce]。整机自动比例仍等拖动停稳 250 ms 再处理。
- **交互建议**拖动时本地先等比预览，结束后只同步最终有效目标。支持系统结束拖动事件的平台可比较立即提交和现有等待方案。保留输入释放、会话代际和输入法保护。设备可能按编码器约束修正尺寸，[初始化前的命令也可能被忽略][vd]。用新帧实际几何更新输入映射，避免按请求尺寸提前映射。目标未确认时不要让旧请求覆盖新会话。

**为什么窗口变大，文字可能没有更清晰？** 以净内容区从 480 × 800 放大到 720 × 1200 逻辑像素为例。按当前自动比例算法，两次目标均为 1152 × 1920。若[画质上限](../../app/lib/core/control/virtual_display_policy.dart)为 1280，则两次均收敛到 768 × 1280。在 2× 屏幕上，后一窗口实际有 1440 × 2400 个物理像素。即使拖边完全跟手，也可能在放大一张像素较少的画面。

「独立窗口」的「适配窗口像素」默认关闭。开启后，原始或自动比例的独立应用、手机桌面按净内容区物理像素计算，经过偶数取整、[画质上限](../../app/lib/core/control/virtual_display_policy.dart)和[密度换算](../../app/lib/core/control/session_shell.dart)。到达画质上限后，同一有效尺寸不重复下发。整机不使用这种像素换算。

[尺寸调度](../../app/lib/pages/control/remote_display_sizing.dart)在发送成功后才记住请求，失败时阻止同一目标循环重试。「刷新画面」可以重试失败尺寸并请求当前捕获重新出图。输入坐标以实际解码回执更新。

验收拆成两段。录制边缘拖动到本地窗口变化的时间，再统计停止拖动到首个匹配新比例画面的中位数和 P95。持续拖动、旋转中拖动、软键盘弹出、跨屏和切画质后检查触点、黑边和文字大小。原有[整机与独立显示策略](../../designs/prod/interaction-rules.md)分别验收。

## P0　发现主控消费太慢导致的断流

[5.1 起的 10 秒超时][socket]仅针对视频和音频套接字上发生阻塞的写操作。它不要求每 10 秒有一帧，控制通道也不受这项设置影响。本地 [forward_video](../../rust/scrcpy/src/media/video.rs) 会先等消费者附着，再继续读视频单元。[wait_attached](../../rust/scrcpy/src/media/native.rs) 最长等待 20 秒。已经附着以后，[原生媒体交付](../../rust/scrcpy/src/media/native.rs)还有 3 秒的发送等待限制。三种计时起点不同，不能把它们简单相加或用最小值预测断线。高码率动态画面、冷启动加载解码器、主控挂起或持续消费过慢时，若中间缓冲已满，设备端可能先结束发送。静止画面长时间无更新本身不能证明断流。

建议按同一捕获代际记录控制就绪、流头抵达、渲染器附着、首帧显示、最后一次收包、设备端日志和退出原因。先用运动画面与静止画面对照，注入 5、12、22 秒附着延迟，再测已附着后暂停消费、USB 和无线拥塞。只有证据支持才归因为写超时。优先验证提前准备渲染器能否缩短等待，避免简单调小本地超时或无限缓存。恢复媒体不得重放已提交的输入和应用启动。

[设备音源](../../app/lib/core/media/device_audio_service.dart)单独启动纯音频会话，视频会话明确关闭音频。上游[原始音频][raw]在流开始后遇到不可恢复的读写错误可能结束该进程。通过「重试声音」单独恢复音源，保持画面和输入不受影响，同一台设备只重建一次音源。设备声音从 Android 11 起支持，现用 [`raw/output`](../../rust/scrcpy/src/config.rs)。上游对 Android 13 [playback 模式语音用途的限制](https://github.com/Genymobile/scrcpy/commit/a41be58c)不代表可捕获通话或支持双向语音。

## P1　用显示器详情做诊断，再开放新入口

1. **只读列表。** [查询枚举](../../app/lib/core/devices/scrcpy_server_queries.dart)和[进程白名单](../../app/lib/core/devices/scrcpy_query_process.dart)支持 `list_displays`。[解析器](../../app/lib/core/devices/remote_display_parser.dart)区分无显示器、详情不可用、查询失败，处理可选密度、类型以及名称中的逗号和引号。只有外接屏与无线屏能进入只读预览。
2. **显示器身份。** [虚拟显示名称][options]仅便于识别。预览在启动前核对传输连接与最新显示列表，关闭控制、声音、上电和剪贴板。模拟器上拔掉副屏后镜像进程仍然存活，因此还要定期检查原逻辑显示编号。显示器消失或无法确认时，停止该预览，不切换主屏。
3. **Android 17 桌面模式仅对主动选择开放。** [上游要求][vd] API 37 及以上，新显示器可申请由系统切换内容模式，是否出现启动器和浮窗取决于设备。它与[禁用系统装饰互斥][guide]。FScrcpy 默认 `vdSystemDecorations: false`，保留现有单应用体验。试验模式才同时允许系统装饰和 `vd_desktop_mode=true`。保留 `vdDestroyContent: false`，逐机验证关闭时任务去向。先在同一设备上对比普通模式与试验模式的任务确认率、首个可操作画面的时间、浮窗焦点和返回手机成功率，未验证任务归属前不提供整桌面批量操作。

实现入口依次是 [Dart 配置模型](../../packages/scrcpy/lib/src/models.dart)、[原生适配](../../packages/scrcpy/lib/src/native/scrcpy_api.dart)、[Rust API](../../rust/scrcpy/api/src/api.rs)和[命令构造](../../rust/scrcpy/src/config.rs)。通过[生成脚本](../../scripts/generate.dart)同步桥接文件。名称需要限制长度、校验并转义，旧设备禁用桌面模式。新虚拟显示器本身从 [Android 10 / API 29](https://github.com/Genymobile/scrcpy/blob/v5.2/server/src/main/java/com/genymobile/scrcpy/Server.java) 起可用。

## P2　可借鉴的主控功能

| 方向 | 推荐范围 |
| --- | --- |
| 独立窗口内弹出被控设备输入法 | [旧版已支持](https://github.com/Genymobile/scrcpy/blob/v5.0.1/doc/virtual-display.md) `display_ime_policy=local`，应用和桌面共用按设备配置的开关。仍需真机覆盖中文候选框、密码输入、实体键盘及双窗口焦点，处理主控输入法和被控输入法重复弹出的问题。 |
| 每个控制会话单独选择解码器 | 上游[逐会话选择解码器](https://github.com/Genymobile/scrcpy/commit/874c107b)属于其客户端。本地[解码器](../../rust/media_codec/src/backend.rs)已有硬解失败后切软解、重放缓存、配置改变后重新选择的逻辑。双路单元测试覆盖故障隔离与配置变更后清空历史。换纹理保留本路的软解决定。真实硬件驱动故障仍要跨平台测试。 |

## 协议实验的证据与边界

| 路径 | 在 Android 17 模拟器上观察到的结果 | 仍需验证 |
| --- | --- | --- |
| 独立应用 | 设置应用在指定屏幕出现，任务可见且顶部包名正确。连续两次缩放到 450 × 900，关闭后任务回到主屏 | 厂商定制任务栈、工作资料和授权弹窗 |
| 手机桌面 | 1600 × 900 的桌面显示了系统副屏启动器，连续调整后为 1024 × 576 | 多任务自由窗口、拖放和厂商启动器 |
| 输入法 | 开启本地输入法策略和模拟器的硬件键盘下显示软键盘设置后，搜索页显示输入法，窗口归属为新虚拟屏，主屏没有输入法窗口 | 中文候选、双窗口切换、不同键盘 |
| 读端阻塞 | 1080 × 1920 动态画面暂停读取 5 秒和 12 秒，恢复读取时进程仍存活。22 秒一组出现明确的视频写超时。静止画面暂停读取 12 秒未退出 | 这是直接 socket 停读实验，不是播放器附着超时基准。缓冲和运动量会影响结果，不能把 22 秒视为固定阈值 |
| 音视频分离 | 两次建立独立的 raw 音频通道，关闭后向原视频进程刷新，均继续收到视频数据 | 实际听感、蓝牙切换与无线拥塞 |
| 副屏移除 | 通过模拟器新增的副屏报告为 virtual。直接指定编号测试了无控制通道的视频和热拔插，移除后进程仍存活 | 产品入口排除虚拟屏，真实 HDMI 与无线屏尚待验证 |

## 暂不建议纳入迭代

[产品范围](../../designs/prod/scope.md#移出产品范围)已明确移出录屏、专用相机和通用虚拟摄像头／麦克风共享。上游修复了[相机断开时打开挂起](https://github.com/Genymobile/scrcpy/commit/ff154f66)等问题，本项目仍应通过手机上的原有应用完成拍摄。

上游[给关键帧补配置](https://github.com/Genymobile/scrcpy/commit/4880d1c5)改的是官方客户端。FScrcpy 可以借此改进恢复测试。利用[现有视频配置与关键帧标记](../../rust/scrcpy/src/media/video.rs)，模拟旋转、切画质、恢复播放时先后到达的配置与视频包，验证首个可解码关键帧使用当前配置，旧尺寸数据不会导致花屏。保留这项收益不需要增加录制入口。

[vd]: https://github.com/Genymobile/scrcpy/blob/v5.2/server/src/main/java/com/genymobile/scrcpy/video/NewDisplayCapture.java
[guide]: https://github.com/Genymobile/scrcpy/blob/v5.2/doc/virtual-display.md#desktop-mode
[options]: https://github.com/Genymobile/scrcpy/blob/v5.2/server/src/main/java/com/genymobile/scrcpy/Options.java#L543-L551
[list]: https://github.com/Genymobile/scrcpy/blob/v5.2/server/src/main/java/com/genymobile/scrcpy/util/LogUtils.java#L90-L141
[debounce]: https://github.com/Genymobile/scrcpy/blob/v5.2/server/src/main/java/com/genymobile/scrcpy/display/DisplayResizeDebouncer.java
[socket]: https://github.com/Genymobile/scrcpy/blob/v5.2/server/src/main/java/com/genymobile/scrcpy/device/DesktopConnection.java
[raw]: https://github.com/Genymobile/scrcpy/blob/v5.2/server/src/main/java/com/genymobile/scrcpy/audio/AudioRawRecorder.java

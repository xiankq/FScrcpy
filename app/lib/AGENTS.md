# Flutter 应用代码

## 目录与依赖

| 目录 | 职责 |
| --- | --- |
| `bootstrap/` | 启动和依赖装配 |
| `core/<能力>/` | 能力逻辑、共享状态、持久化和平台适配 |
| `pages/<功能>/` | 页面及页面专用的控件、状态和模型，按功能归档 |
| `widgets/`、`hooks/` | 多个页面复用的控件和 Hooks |
| `router/` | 类型化路由、导航和资源解析 |
| `styles/`、`utils/` | 主题、动效、字体，以及独立于业务的纯函数 |

- `core/` 通过结果、状态和事件对外交付信息，禁止依赖视图、路由、样式和启动装配。`utils/` 保持独立。
- 各能力提供具名 Dart 操作，用不可变类型表达参数、结果和事件。把 JSON 留在协议、平台通道和持久化边界。依赖通过构造参数注入，禁止全局命令表、字符串业务分发和全应用请求回调。
- 类型归定义其规则的模块。每份状态只有一个来源，组合快照从各能力状态派生。公共生命周期和恢复模块编排各能力，具体规则留在所属能力。
- 创建资源的模块负责清理。页面负责自己的订阅和租约，并在销毁时释放。传输订阅由同一 scope 建立和关闭，收到数据后先更新状态，再发布事件。

## 命名与状态

- 文件按主公开类型或公共职责命名。应用级类型用 `App` 前缀。页面入口用 `*_page.dart`，与 Page 类名对应，直接放在功能目录下。
- 依赖和派生查询用 `*_provider.dart`，持有状态的 `*Notifier` 写在 `*_notifier.dart`，每文件一个。普通 Dart 类通过构造参数接收依赖，禁止导入 Riverpod、provider 或 notifier。
- 不可变状态和序列化类型放模块的 `models/`。接口、资源句柄和执行中的任务跟随其契约或实现。生成文件跟随源文件。
- 页面专有的派生值用 provider，页面生命周期内的异步流程用 Notifier，焦点、滚动和动画等控件状态用 Hooks。

## 页面与验证

- 路由定义在 `app_router.dart`，跳转用 `navigation.dart`，资源解析用 `route_resource_resolver.dart`。改路由后核对返回栈、深链和目标资源失效时的页面。
- 颜色和视觉尺寸使用 `AppColors`、`AppTypography` 或 `DesignTokens`，共享图标使用 `AppIcons`。改数值或图标角色时按[生成与同步](../../scripts/design_tokens/README.md)更新。
- 单行操作标签用 `SingleLineText`，文件名等用户数据用 `WordSafeText`，不可拆分的文字用 `textKeepingToken`。并排操作按钮用 `AdaptiveButtonRow`。
- 界面文案在显示时按当前语言生成，状态和持久化数据保存语义值。按[本地化约定](../README.md#界面本地化)选择接口。改文案、语言或共享控件后运行[布局检查](../../test/README.md#布局检查)。
- 已知失败返回操作和原因，Notifier 保留已有数据并发布「失败」或「待核对」，页面就地提供下一步。串行队列可以在内部捕获已处理的错误以继续执行，原调用方仍须收到失败。
- 清理和订阅失败交付状态、事件或诊断。意外错误保留堆栈，交给 `core/diagnostics/app_diagnostics.dart` 的全局处理。日志记录动作、阶段和脱敏字段。

从仓库根目录运行架构检查和 Dart 分析：

```sh
dart --disable-dart-dev scripts/check_architecture.dart
flutter analyze --no-pub --fatal-infos
```

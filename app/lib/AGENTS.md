# Flutter 应用规则

- `bootstrap/` 装配依赖。`core/` 按能力组织，只输出类型化结果、状态和事件，禁止依赖视图、路由、样式或装配。JSON 留在系统边界。普通 Dart 类用构造注入，独立于 Riverpod。用具名接口，禁止全局命令表和字符串业务分发。
- `pages/<功能>/` 放 `*_page.dart` 和页面专用代码。应用级类型以 `App` 开头，`utils/` 只放独立纯函数。跨页复用放 `widgets/` 或 `hooks/`。不可变模型放所属模块的 `models/`，生成文件跟随源文件。
- 每份状态只有一个来源。依赖与派生查询放 `*_provider.dart`，异步状态放 `*_notifier.dart`，每文件一个 Notifier。焦点、滚动和动画用 Hooks。
- 资源由创建方释放，订阅与租约在同一作用域关闭。先更新传输状态再发事件。失败保留已有数据，向调用方交付错误，清理失败记录诊断。
- 路由、跳转和资源解析分别改 `app_router.dart`、`navigation.dart`、`route_resource_resolver.dart`。核对返回栈、深链和失效资源。
- 用 `AppColors`、`AppTypography`、`DesignTokens`、`AppIcons`。单行标签、用户数据、不可拆文本和按钮组分别用 `SingleLineText`、`WordSafeText`、`textKeepingToken`、`AdaptiveButtonRow`。
- 文案按[本地化约定](../README.md#界面本地化)生成。改文案或共享控件后做[布局检查](../../test/README.md#布局检查)。根目录运行 `flutter analyze --no-pub --fatal-infos`。

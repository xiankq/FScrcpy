# 仓库开发规则

## 工程边界

- `app/` 负责页面、状态和应用流程。应用通过 `packages/` 的公开 Dart 接口调用原生能力。应用代码禁止直接导入能力包的私有实现或 FRB 生成物。
- `packages/` 提供可复用的 Flutter 能力包。对应 Rust 实现在 `rust/`，职责和调用约定见 [adb](packages/adb/README.md)、[scrcpy](packages/scrcpy/README.md)、[media_codec](packages/media_codec/README.md)。
- `servers/` 存放在被控 Android 上运行的临时程序及其构建工具，改动时读[程序维护规则](servers/AGENTS.md)。

## 编码约束

- 外部数据进入系统时校验一次，内部用类型传递。先沿用已有接口。同一职责的逻辑出现在多处时，再提取共用实现。
- 在能恢复、返回明确失败或记录诊断的那一层捕获已知错误。其余错误保留原异常和堆栈。分别表示失败、空结果、默认值和用户取消。
- Dart 在 `finally` 中安排资源清理。分别保留操作错误和清理错误。遇到少见边界或并发场景，先说明触发条件、发生概率和影响，确认后再加分支。

## 按改动查阅

| 改动 | 入口 |
| --- | --- |
| Flutter 页面、路由和状态 | [应用代码规则](app/lib/AGENTS.md) |
| 产品行为与功能范围 | [产品规格](designs/prod/README.md)、[规格写法](designs/prod/AGENTS.md) |
| 视觉、共享控件和设计 token | [设计规则](designs/AGENTS.md)、[视觉规范](designs/design.md) |
| 生成、构建、打包 | [脚本说明](scripts/README.md) |
| 测试、验收 | [测试说明](test/README.md) |
| 发布 | [发布说明](docs/releasing.md) |

同步更新受产品行为或视觉改动影响的规格、设计稿组件和代码。注释和文档写清原因、约束和用法，代码与配置中已有的清单直接引用来源。文档更新原文，变更历史交给 Git，任务结果在回复中交代。

## 检查命令

在仓库根目录运行。按改动范围选测试，新增用例前先看现有测试能否覆盖或扩展。

```sh
dart --disable-dart-dev scripts/check_architecture.dart
./scripts/check.sh
```

修改代码后运行架构检查，提交前按[开发环境说明](CONTRIBUTING.md#准备开发环境)准备依赖并运行完整检查。

## 工单与领域资料

- 探索代码前读[词表](GLOSSARY.md)和[领域文档约定](docs/agents/domain.md)。`docs/adr/` 有相关决定时一并阅读。
- 创建或处理本地工单时读[工单约定](docs/agents/issue-tracker-local.md)，分诊时读[标签映射](docs/agents/triage-labels.md)。

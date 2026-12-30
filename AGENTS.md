# 仓库规则

探索代码前读[词表](GLOSSARY.md)和相关架构决定。产品要求查[规格](designs/prod/README.md)，实际行为用代码和测试核实。原型和研究笔记不作交付依据。

- [应用](app/lib/AGENTS.md)只用 [adb](packages/adb/README.md)、[scrcpy](packages/scrcpy/README.md)、[media_codec](packages/media_codec/README.md) 等包的公开 Dart 接口，禁止导入私有实现或 FRB 生成物。原生实现在 `rust/`。改被控程序读 [servers 规则](servers/AGENTS.md)。
- 边界校验外部数据，内部传类型。先复用接口，同一职责重复后再抽取。
- 仅在能恢复、报告失败或记录诊断处捕获已知错误，其余保留原异常和堆栈。区分失败、空结果、默认值和取消。Dart 在 `finally` 清理，分别保留操作与清理错误。
- 罕见边界或并发分支先说明触发条件、概率和影响，确认后再加。
- 行为或视觉变化同步更新[规格](designs/prod/AGENTS.md)、[设计](designs/AGENTS.md)和代码。原地说明原因、约束和用法，清单引用来源，历史交给 Git，结果写在回复中。

## 检查命令

在根目录按改动选[测试](test/README.md)，优先扩展已有用例。改代码后运行 `dart --disable-dart-dev scripts/check_architecture.dart`，提交前按[开发环境](CONTRIBUTING.md#准备开发环境)准备依赖并运行 `./scripts/check.sh`。

[生成与构建](scripts/README.md) · [发布](docs/releasing.md)

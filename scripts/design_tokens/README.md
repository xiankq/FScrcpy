# 设计 token

输入为 [design.md](../../designs/design.md) 顶部配置和 [icons.json](../../designs/icons.json)。`px` 表示逻辑像素，间距需单位，无单位行高写为字符串。

```sh
npm ci --ignore-scripts --prefix scripts/design_tokens
node scripts/design_tokens/generate.mjs
npm run lint --prefix scripts/design_tokens
node scripts/design_tokens/generate.mjs --check
node scripts/design_tokens/ardot.mjs > /tmp/fscrcpy-ardot-design-system.json
```

提交生成文件。项目 [lint](lint.mjs) 校验扩展字段，错误和警告都须清零。

## 同步 Ardot

1. 用合并模式将 `variables` 传给 `apply_variables`，保留变量 ID 和绑定。
2. 图标取 `icons` 中的 Lucide SVG，合并子路径，保留「图形」名称和 `text` 描边绑定。
3. 用 `fetch_variables` 导出快照，运行 `node scripts/design_tokens/ardot.mjs --check <快照 JSONL>`。抽查母组件及明暗实例。

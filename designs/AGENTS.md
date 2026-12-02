# 设计维护规则

- 改交互行为先从[产品规格](prod/README.md)找到对应规则。改界面样式、共享控件和窗口布局时读[视觉规范](design.md)。
- 视觉 token 改 [design.md](design.md)，共享图标角色改 [icons.json](icons.json)。按[生成与同步](../scripts/design_tokens/README.md)更新 Flutter 生成文件和 Ardot 变量。
- 改 Ardot 时按[画布约定](design.md#ardot-画布约定)维护母组件和实例，并完成[改稿验收](design.md#改稿验收)。

按生成说明安装依赖后，在仓库根目录检查设计规范和生成文件：

```sh
npm run lint --prefix scripts/design_tokens
node scripts/design_tokens/generate.mjs --check
```

预览图导出到系统临时目录。提交被项目引用的素材时记录[来源与许可](assets/README.md)。

# 被控程序维护规则

- 改程序前读对应的 [vendor](vendor/README.md)、[companion](companion/README.md) 或 [helpers](helpers/README.md) 说明。新增能力先按[职责划分](README.md#职责划分)选择实现位置。
- 改协议时同步更新受影响的能力包和应用调用代码。兼容性改动在目标 Android 版本上验证方法签名、类加载和运行结果。
- 使用 `servers/build.dart` 构建。源码、`manifest.json`、已提交产物和 `app/assets/servers/` 必须一致，许可证及对应源码归档随构建输入保留。
- 部署和清理限于本次操作创建的路径、流和进程。退出未确认时保留清理任务和后续需要的标识。

在仓库根目录运行：

```sh
dart --disable-dart-dev servers/build.dart --check
```

更新产物及资源的命令见[构建说明](README.md#构建)。

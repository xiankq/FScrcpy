# scrcpy server

[manifest](manifest.json) 固定上游版本、构建输入和摘要。为兼容 API 21–23 启用 core-library desugaring，Java 和协议保持上游版本。

按[统一流程](../README.md#构建)重建 `vendor`。需 OpenJDK 21、Android SDK Platform 37.2 修订版 2 和 Build Tools 37.0.0。离线构建用 `--offline`，本地归档和 Gradle 版本须匹配清单。

## 许可证与对应源码

- scrcpy：[Apache-2.0](LICENSE-scrcpy)。
- desugar_jdk_libs 2.1.5：[GPLv2+Classpath Exception](LICENSE-desugar_jdk_libs)、[ASSEMBLY_EXCEPTION](ASSEMBLY_EXCEPTION-desugar_jdk_libs)、[附加声明](ADDITIONAL_LICENSE_INFO-desugar_jdk_libs)。固定提交 [73170c3](https://github.com/google/desugar_jdk_libs/tree/73170c345e6a762fc6a1f0301bb15218850023ef) 的完整[对应源码归档](desugar_jdk_libs-2.1.5-source.tar.gz)，摘要见 manifest。
- desugar_jdk_libs configuration：[BSD-3-Clause](LICENSE-desugar_jdk_libs_configuration)。

许可证文本已打进 JAR。发布含 desugar 库代码的二进制时，同时提供上面的完整源码归档和构建脚本。

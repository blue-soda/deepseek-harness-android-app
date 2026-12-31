# Android 应用外壳

从仓库根目录运行 `bash tools/build-apk.sh`。环境、变体和输出路径见[构建说明](../docs/BUILD.md)。

- `AndroidManifest.xml` 管理版本和权限，`variants.sh` 定义社区包名、端口、外部目录和签名文件。
- `src/com/deepseek/harness/` 是 Java 源码。MainActivity 负责载荷同步、工作区、Node 生命周期和 WebView，EngineService 负责前台保活。
- `kernel/` 固定 DSH 版本和依赖，`assets/` 包含随包技能及设备侧维护脚本。
- `build.sh` 由外层脚本设置环境后调用。编译期生成 BuildVariant.java、包名替换后的源码、载荷与清单。不要编辑生成的 out 或 staging 目录。

详见[架构](../docs/STRUCTURE.md)和[开发指南](../docs/DEVELOPMENT.md)。

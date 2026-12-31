# 编译平台

标准入口 `bash tools/build-apk.sh` 在 `ANDROID_HOME` 下选择 Build Tools 35.0.0 和 Android 36 平台。需要完整的构建工具和 JDK 17，单独一个 android.jar 无法完成打包。用 `--android-jar <路径>` 可覆盖编译平台 JAR。

`targetSdkVersion=28` 和编译时的 API 36 是两个设置。当前引擎需要从应用私有目录执行 Node，升级 target SDK 前必须重新设计二进制部署和启动方式。

详见[构建指南](../../docs/BUILD.md)。

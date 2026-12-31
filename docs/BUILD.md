# 从源码构建

以下命令在仓库根目录运行。Java 外壳直接调用 Android SDK 的 aapt、javac、d8、zipalign 和 apksigner。无需 Android Studio 或 Gradle。

## 准备环境

- Linux、Bash、Git、curl、tar、zip、unzip、Python 3.9+（含 lzma）、GNU coreutils。
- JDK 17、Node.js 26.14.0 和 npm。宿主机 Node 用于安装、校验和测试，APK 另含 Android ARM64 Node。
- 安装 Android SDK Command-line Tools，设置 `JAVA_HOME` 和 `ANDROID_HOME`，将相应工具加入 PATH。

```bash
sdkmanager "platform-tools" "platforms;android-36" "build-tools;35.0.0"
# 测试模拟器时另装
sdkmanager "emulator" "system-images;android-35;google_apis;x86_64"
avdmanager create avd -n DSH_API_35 -k "system-images;android-35;google_apis;x86_64"
```

## 构建与校验

```bash
bash tools/build-apk.sh                                      # ARM64，默认形象
bash tools/build-apk.sh --original-look                      # ARM64，原版形象
bash tools/build-apk.sh --emulator --no-emu-libs --out .cache/test.apk
node tools/test-kernel.mjs
bash tools/overlay-drift.sh
bash tools/check-doc-links.sh
bash tools/build-release.sh                                  # 本地一次生成三包
```

单包默认写入 `android-app/`，三包写入 `.cache/out/`。构建共享 staging，不能并发跑。每包附带 SHA-256 和构建信息。默认校验签名及包内文件，`tools/verify-payload.py` 还会核对内核清单、补丁、插件、配置和库架构。见[模拟器测试](TESTING.md)和[发布验收](RELEASE.md)。

## 构建输入与缓存

1. `tools/fetch-runtime.sh` 按 SHA-256 取基础运行时。组装时 `tools/install-android-node.py` 从 Termux 获取固定哈希的 Node 26.14.0、ICU 79.1 及许可。保留 `.cache/termux/debs/`，上游滚动仓库可能撤下旧包。
2. `tools/fetch-kernel.sh` 根据[内核锁文件](../android-app/kernel/README.md)运行 npm ci，缓存到 `.cache/kernel/`。只重做内核缓存可用 `DSH_KERNEL_REFRESH=1 bash tools/build-apk.sh`。
3. `android-app/build.sh` 在 staging 使用锁文件中的 diff 模块应用[内核补丁](../dsh-patches/README.md)、注册 Android 插件、注入移动端资源，并把内置 remote 放入 web profile。修改仓库源码，避免直接修改 staging。
4. 默认使用公开的 `android-app/community.jks`，仅供社区包兼容覆盖安装。公开密钥无法证明发布者身份。不同构建的时间戳和签名内容可能变化，不能假定 APK 逐字节相同。

`--clean` 重建运行时展开目录与内核缓存。首次构建需能访问 GitHub、npm 和 Termux。编译 API 36 与应用的 target SDK 28 用途不同，详见 [SDK 说明](../android-app/sdk/README.md)。

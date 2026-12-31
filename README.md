# DeepSeek Harness for Android

Android 社区版将 DSH 的 Node 引擎、Web 前端和 Android 工具打进同一 APK。Java 外壳在本机启动引擎，WebView 连接本地服务。部分手机操作需授权无障碍、Shizuku 或 root。

本分支源自 `woaiys3/deepseek-harness-android-app`。当前构建为 **1.26.1-community**，内核为 **DSH 0.4.0-rc.2**（候选版）。构建与验证方法见[文档索引](docs/README.md)。

## 特性

| 方面 | 说明 |
|---|---|
| 🐟 卡通形象 | 悬浮球/头像换成卡通大肥鱼立绘，配套应用图标与启动页 |
| 🫧 悬浮窗 | 小人常驻屏幕边缘，头顶状态气泡（思考中 / 正在调用工具 / 任务已完成 / 摸鱼中…）；面板精简为「打开 / 控制台 / 退出」 |
| 🖥️ 终端可用 | 打包 Android 预编译的 node-pty，换用真 bash，终端端到端可用 |
| 🎨 UI | 控制台 / 引导页 / 启动页跟随同一套深浅色，并与 DSH 页面同色调 |
| 🧰 工具增强 | 内置 44 个安卓工具（应用 / 通知 / 设置 / 剪贴板 / 无障碍 / 虚拟屏 / 特权 / 浏览器，见 [`plugins/README.md`](plugins/README.md)） |
| 🧩 自开发技能 | 随包带 `dsh-self-customization` 技能，让 AI 知道「该怎么改自己」 |
| 🔌 内置 remote 插件 | 默认内置 [ds-harness-remote](https://github.com/blue-soda/ds-harness-remote/)（远程访问 + DeepSeek 账号登录） |

## 安装

下载 [Releases](https://github.com/blue-soda/deepseek-harness-android-app/releases)：

| 包 | 用于 |
|---|---|
| `DeepSeekHarness-community-<版本>-arm64.apk` | **真机**（arm64，Android 7.0+） |
| `DeepSeekHarness-community-<版本>-arm64-original-look.apk` | 同上，但用原版图标 / 悬浮窗形象 |
| `DeepSeekHarness-community-<版本>-x86_64.apk` | **仅模拟器**（镜像须支持 `ndk_translation`，并按[测试说明](docs/TESTING.md)补库） |

包名 `com.deepseek.harness.community`。三包使用相同包名，安装会互相覆盖。使用同名 `.apk.sha256` 校验下载，公开的社区签名密钥不能证明发布者身份。

**首次启动**会解压约两万个文件，建议保持前台。模型和远程连接需另行配置。默认配置允许引擎在应用权限范围内执行命令，无原生沙箱隔离。请仅打开可信工作区并按需授权。

## 镜像与网络

运行时基础归档的下载代理和设备端工具镜像见 [`config/mirrors.env`](config/mirrors.env)。内核与新版 Node 的构建来源另见[构建指南](docs/BUILD.md)。

设备内 npm/pnpm 走 `registry.npmmirror.com`、pip 走清华源；如何关掉见该文件注释。

## 构建 / 测试 / 发版

```bash
bash tools/build-apk.sh --emulator --out .cache/out/x64.apk   # 模拟器包（x86_64）
bash tools/build-apk.sh                                        # 真机包（arm64）
bash tools/build-release.sh                                    # 一次出三包
```

需要 JDK 17、Android SDK、Node.js、npm、Python 和网络，详见[构建指南](docs/BUILD.md)。

| 主题 | 文档 |
|---|---|
| 仓库结构与运行时布局 | [docs/STRUCTURE.md](docs/STRUCTURE.md) |
| 构建（从零到出包） | [docs/BUILD.md](docs/BUILD.md) |
| **测试方法**（模拟器 / 真机 / 日志取证 / 工具回归） | [docs/TESTING.md](docs/TESTING.md) |
| **运维手册**（端口 / 令牌 / 完整性自愈 / 重启） | [docs/OPS.md](docs/OPS.md) |
| **发版流程**与验收 | [docs/RELEASE.md](docs/RELEASE.md) |
| 迭代落点（Java / 插件 / 前端补丁） | [docs/DEVELOPMENT.md](docs/DEVELOPMENT.md) |
| 排障（用户版 + 开发侧已知坑） | [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) |

## 致谢与许可

- 历史上游：`woaiys3/deepseek-harness-android-app`
- 内置插件：[ds-harness-remote](https://github.com/blue-soda/ds-harness-remote/)
- [Operit](https://github.com/AAswordman/Operit) —— 虚拟屏（vscreen）移植来源，LGPL-3.0，见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)
- [Shizuku](https://github.com/RikkaApps/Shizuku) —— 免 Root 特权通道
- [AOSP apksig](https://android.googlesource.com/platform/tools/apksig) —— 设备内 APK 签名 / 校验（Apache-2.0）
- Termux 分发的 GNU 工具集与 Java 工具（aapt2 / ecj / dx 等），许可随包在 `runtime/share/doc/*/COPYING*`
- 本仓库源码主体为 [MIT](LICENSE)（例外与依赖许可见 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md)）

> 本仓库是**源码与配置仓库**，不含 APK 二进制与私有签名密钥（社区公开密钥除外）；安装包见 Releases。

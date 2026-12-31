# plugins/ —— 手机端 Android 工具插件

本目录是 5 个 Android 工具插件在**本仓库的事实标准源码**。它们不是 DSH 官方内核包；构建时由 `dsh-patches/apply.mjs` 复制进内核树并登记到 `@deepseek-ai/dsh` 的依赖里。历史来源及与上游项目的核对见 [HISTORY.md](HISTORY.md)。

## 插件清单

| 插件 | 工具数 | 能力 | 前提 |
|---|---:|---|---|
| `dsh-tool-android` | 10 | 应用列表/启动、通知、系统设置、剪贴板、打开 Intent/URL、APK 信息等 | 基础权限；部分操作需要 Shizuku 或 root |
| `dsh-tool-accessibility` | 15 | 读屏、截图、找文字、点击/输入/滚动/手势、状态查询 | 无障碍服务 |
| `dsh-tool-browser` | 10 | 内置浏览器的结构化 DOM 快照、查找、点击、输入、导航、标签页 | App 内浏览器宿主 |
| `dsh-tool-shizuku` | 1 | 特权 shell（`pm`/`am`/`settings`/`input` 等） | Shizuku 或 root |
| `dsh-tool-vscreen` | 8 | 虚拟屏创建/启动/截图/点击/滑动/按键/关闭 | 无障碍服务 + Shizuku 或 root |

合计 **44** 个工具。无特权通道时，部分工具会按设计不注册（例如 `tool-vscreen` 会写一条 warn 并跳过）。

## 如何启用

`config/cordis.patch.yml` 的 `insert:` 列出全部 5 个插件；构建时：

1. `dsh-patches/apply.mjs` 扫描 `plugins/dsh-tool-*`，把 `package.json` 里的包名写进 `@deepseek-ai/dsh` 的 `dependencies`；
2. 把各插件的 `lib/` 和 `package.json` 复制到 `dshroot/lib/node_modules/@deepseek-ai/<插件名>/`（当前是 hoisted 扁平布局）；
3. 引擎启动时按 `config/cordis.patch.yml` 挂载。

修改插件后不需要手工编辑 DSH 的 `package.json`，重新构建即可。`plugins/` 是唯一真源，不要改 staging 或设备上的副本。

## 权限与审批

- App 启动引擎时注入 `ROOT_AVAILABLE`、`SHIZUKU_AVAILABLE` 等环境变量；用户在控制台「授予权限」页配置 Shizuku 或 root。
- 默认在已授权通道下自动执行。设置 `SHIZUKU_APPROVE=ask` 后，`dsh-tool-android` 的危险操作和 `dsh-tool-shizuku` 的 shell 会逐次请求批准。
- `android_accessibility_*` 工具还需要系统「无障碍服务」处于开启状态。

## 已知限制

- `contenteditable`（DSH 聊天框、Slack 类）无法用无障碍写入：有特权时用 `shizuku_shell input keyevent 279`（粘贴剪贴板）或 `input text`，并且要先让输入框获得焦点。
- `android_accessibility_wait_stable` 对聊天流、日志、动画等动态页面必然超时；要看界面用 `see` / `find_text`。
- `android_vscreen_see` 没有 `region` 参数（传了会被忽略）；省内存请开小尺寸虚拟屏。
- Shizuku 通道以 uid 2000 运行，不能读其他 App 的私有数据或改 `/system`；需要 root 的操作请授权 root。
- ColorOS 上 `pm install` 可能受 binder 限制，需用户手动确认安装；`pm clear` / `uninstall` 通常可用。

## 开发与验证

- 每个插件的 `package.json` 声明 `@deepseek-ai/dsh-tools`、`@deepseek-ai/cordis` 等 peerDependencies；改完后重新构建，`esm-syntax-check.mjs` 会检查语法。
- 工具名和描述要说清适用边界；回归用例见 [docs/TESTING.md](../docs/TESTING.md) 第 3 节。
- 上游 Android 项目再更新这些插件时，先同步进 `plugins/` 并重新跑回归；否则构建出来的仍是本目录里的旧副本。

> 旧的「来源与维护」核对表已移到 [HISTORY.md](HISTORY.md)。

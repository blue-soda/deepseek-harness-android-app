## v1.27.0-community（2027-01-02）

- 内置 remote 插件升级到 **0.6.6**（npm 发布包 `@blue-soda/dsh-remote@0.6.6`）：Host 与浏览器桥启用 P2P（WebRTC）传输并显示连接状态，包含 0.6.4–0.6.6 的消息通道、会话续期与浏览器桥修复；内置 `dist/index.js` 重新打上 Android `webServer` 注入补丁，`tools/test-kernel.mjs` 通过。自建 Server 需同步升级到 0.6.6+ 才会启用 P2P，旧 Server/Client 保持 Relay。
- 修复悬浮窗面板一直停在「引擎状态检测中」：DSH 0.4 起未带 token 访问 `/` 返回 401、正文为 `unauthorized`，旧探测按旧文案 `dsh web authentication required` 判失败；改为与主界面一致的「端口在监听即运行」，且每次探测完成都写入探测时间。模拟器验证：`overlayEngineUp=true`，面板显示「● 引擎运行中…」。
- 模拟器验证（x86_64，1.27.0）：从 1.26.1（remote 0.6.3）覆盖安装后，profile 自动升级为 `@blue-soda/dsh-remote 0.6.6`，日志显示 `remote plugin profile: installed @blue-soda/dsh-remote 0.6.6`，插件页显示 `DeepSeek Remote v0.6.6` 并可停用/设置；remote 正常加载并输出 host identity ready（未登录，控制连接按预期报 `ACCOUNT_AUTH_REQUIRED`），无 WebServer 注入错误。

## v1.26.1-community（2026-12-31）

- 修复重新安装/覆盖安装后 remote 插件版本可能仍是旧的、且在 DSH 插件页不可见的问题：App 启动时把内置 remote 复制到 profile 的 `node_modules/@blue-soda/dsh-remote`，写入 `dependencies` 与 `dsh.profile.bundles`；已装版本低于内置 0.6.3 时覆盖，用户安装的更新版本保留，复制失败则退回内置 bundle。
- 不再同时加载旧的 `ds-harness-remote` 内置 bundle（避免重复注册）；`MainActivity.patchInstalledRemotePlugin` 继续给旧版/用户安装版补 Android 的 WebServer 注入。
- 模拟器验证（x86_64，1.26.1）：从“只有内置 bundle”和“旧 0.6.1 profile + 旧 cordis.patch 条目”两种状态启动，日志都显示 `remote plugin profile: installed @blue-soda/dsh-remote 0.6.3`，`dependencies`/`bundles` 更新为 0.6.3，插件页显示 `DeepSeek Remote 0.6.3` 并可停用/设置。
- 真机验证（OnePlus PYS110，Android 17，arm64）：在 1.26.0 上保留旧 0.6.1 profile（`dependencies=0.6.1`、`bundles` 同时挂着 `@blue-soda/dsh-remote` 与 `ds-harness-remote`），覆盖安装 1.26.1 后启动：profile 自动更新为 `@blue-soda/dsh-remote 0.6.3`、bundles 只剩 `@blue-soda/dsh-remote`，scoped 包 `version=0.6.3`；插件页显示 `DeepSeek 远程连接 v0.6.3`，可停用/设置；Remote 已授权并在线，无 WebServer 注入错误。

## v1.26.0-community（2026-12-31）

本版在 1.25.1（内核 0.3.0-rc.5）之上把内核升级到 **DSH 0.4.0-rc.2**，内置 remote 升级到 **0.6.3**，versionCode 70。

- 内核 pin、冻结锁文件与运行时清单更新到 0.4.0-rc.2；14 个 Android 补丁按新基线重新三方合并，`changes/*.patch` 与 `upstream.json` 全部重生成。0.4 调整了 DeepSeek 消息错误携带的请求标识，附件层错误归类保留，同时沿用新的 `LlmError` facts。
- 适配 0.4 的工作区存储 **version 3**：移除应用内已不再调用、会写旧 v2 结构的工作区预置代码；默认工作区继续由 workspace-controller 创建，旧安装的 `workspace.json` 由内核启动时自动迁移。实测模拟器 1.25.1 与真机 1.24.0 升级后工作区/环境记录均保留、未产生重复项。移除 0.4 已不再包含版本的欢迎文案替换，更新内核回归断言。
- 模拟器验证（DSH_API_35，x86_64 + ndk_translation，root）：1.25.1 覆盖安装与卸载后全新安装均通过；`node tools/test-emulator.mjs <apk>` 全部通过（APK 哈希、内核 0.4.0-rc.2、401 配对页、payload 完整性、node/rg/git/curl/python/bash、WebView）；插件启动日志无 incompatible / failed to import / did not activate。内置 remote 0.6.3 正常加载并输出 host identity ready；未登录，控制连接按预期报 `ACCOUNT_AUTH_REQUIRED`。终端 node-pty 冒烟（`test -t 0`）通过，WebView 进入 0.4 主界面。
- 真机验证（OnePlus PYS110，Android 17，arm64，KernelSU root）：从 1.24.0-community（DSH 0.2.2-rc.5）覆盖升级到本版；工作区与两条历史会话保留，`workspace.json` 由内核迁移到 version 3。发现旧版 runtime 遗留 18 个 ICU 78.3 文件，完整性自检报 `DRIFT`：已在 internal-patch 解压后按 payload 名单清理 runtime 孤儿（豁免运行期生成的 cacert/gitconfig 与 LINKS 别名），复测 `integrity OK 981/981, bytes=162649817/162649817, 别名=154/154`。控制台显示完整性 OK。
- 真机上用户此前通过插件管理页安装的 `@blue-soda/dsh-remote` 0.6.1 缺少 Android 的 `webServer` 注入补丁，DSH 0.4 启动时报 `connection: RPC channels require a WebServer`，remote 控制接口持续 405。新增启动期幂等兼容补丁（`patchInstalledRemotePlugin`），扫描 profile 的 `@blue-soda/dsh-remote`、`ds-harness-remote` 及 pnpm 存储目录，只补 `settings, connection, typertGateway` 这一处注入列表；真机上把原始 0.6.1 恢复后复测，App 自动补丁生效，插件启动日志无该错误、状态接口不再 405，版本保持 0.6.1。
- 内置 remote 升级到 **0.6.3**（从本机 `ds-harness-remote` 的 `packages/plugin` 构建产物替换，npm 同版本当时仍在传播）：包含 DSH 0.4.0-rc.2 适配和账号级浏览器工作区；移除 Android 客户端，Android 端继续作为 Host。内置 `dist/index.js` 重新打上 Android `webServer` 注入补丁，`tools/test-kernel.mjs` 增加防漏断言。真机测试时发现 profile 中用户安装的 0.6.1（及其 `cordis.patch.yml` 条目和 `@blue-soda/dsh-remote` 目录）仍会优先于内置包加载，远端上报 0.6.1；移除旧包后内置 0.6.3 可加载。1.26.1 进一步改为自动安装/升级 profile 依赖，使插件页可见、版本正确。
- 维护：删除 `plugins/` 下未被构建使用的嵌套旧副本和未调用的 v2 工作区预置代码；重写 `vendor/`、`plugins/` 的当前版本/布局/更新步骤，历史记录移到各自的 `HISTORY.md`；文档与脚本中的 `am start -n` 改为显式 LAUNCHER intent（App 完全退出后前者会被忽略）；同步修正 0.4 排障、开发/测试入口、贡献说明和自定制 skill 里的过期版本/分支/命令。
- 已知限制：DSH 0.4 的 `workspace` / `schedule` 存储域已是 version 3，0.3 内核不能读取升级后的文件；需要回退时先备份 `dshhome/storages/workspace.json` 与 `schedule.json`。真机未发送实际模型请求，remote 登录和虚拟屏特权链路未验证。

## v1.25.0-community（本地候选，2026-12-14）

- versionCode 68，DSH 0.3.0-rc.1，Android Node.js 26.14.0，ICU 79.1，remote 0.6.0。
- 迁移文件操作、会话存储、终端及附件等 Android 补丁。校验上游文件哈希、插件注册、包内清单和运行时库。
- 适配新版 Web 配对页，修复启动卡住、remote 路由注册时序、启动日志令牌泄露和预览版本显示。
- 未授权共享存储时使用应用专属默认工作区。串行处理解压与启动，修复 Activity 重建时文件损坏及库别名恢复顺序。
- 更新构建、模拟器、手动 CI 工作流和发布文档。验证范围见本地验收记录，尚未真机测试。

## v1.24.0（2026-11-21）

> **一句话**：内核升级到官方最新 **0.2.2-rc.5**；overlay 补丁按 rc5 全量重迁（含两处 Android 关键修复）；
> 修好「只给 root 不给 Shizuku 时虚拟屏起不来」。versionCode **67**，
> 内置 remote 插件 **0.6.0**。

### 一、内核 0.2.2-rc.1 → 0.2.2-rc.5

- `android-app/kernel/package.json` pin 到 `0.2.2-rc.5`；lock 重生成后再 `npm dedupe`，
  `zod` 保持 **1** 份（去重成果未丢），依赖包 732 个。
- rc5 有明显上游重构：`dsh-office-to-pdf` 改名 `dsh-office-kit`、
  `resolveRgPath` 从 `dsh-tool-fs-search` 抽到新包 `dsh-util-ripgrep`、
  `subprocess-local` 的 runner 文件哈希名变化、多个包新增导出。
  **旧 overlay 是 rc1 全量快照，直接套用会让插件互相判定 incompatible** ——
  本轮全部按 rc5 重新三方合并。

### 二、overlay 补丁重迁（rc5 基座 + 我们的改动）

| 包 | 我们的改动 | 处理 |
|---|---|---|
| `dsh-subprocess-local` | `platform === "android"` 复用 Linux 探针（否则一开终端就报 unsupported） | 迁到新哈希文件 `runner-launch-CKTiL8M8.js` |
| `dsh-util-ripgrep`（rc5 新增） | Android 优先用 payload 自带的 `runtime/bin/rg` | **新补丁**（rg 解析已从 fs-search 移到这里） |
| `libreoffice-kit` | `import "fontkit"` 副作用式静态导入 → 只做存在性检查（省 ~1.4 s 启动） | 按 rc5 重打 |
| `node-addon-system` | flock 原生 addon 在 Android 缺失 → 退化为空锁（否则一开会话就失败） | 按 rc5 重打 |
| `dsh-attachment-local` + `sharp-shim.js` | sharp 原生模块 → 纯 JS 图像头解析 | 保留 |
| `dsh-bash-local` | `sandboxMode` / `DSH_BASH_PATH` | 保留 |
| `dsh-fs-local` | 硬链接不支持 → 改名兜底 | 保留 |
| `dsh-storage-json` | 目录 fsync 的 EINVAL 容错 | 保留 |
| `dsh-app-boot` / `dsh-tool-web` / `dsh-tool-bash` / `dsh-session-persistence-jsonl` / `dsh-llm-deepseek` | 插件 warn 落盘、turndown 懒加载、Android 环境说明、link→rename、附件层 | 三方合并通过 |
| `dsh-client-ui-layout` | （与上游一致，无改动） | 已从 overlay 移除 |

- **删除全部 `overlay/**/package.json`**：这是本轮最隐蔽的坑 —— overlay 里残留的
  `dsh-app-boot/package.json`（版本 rc.1）会被 `getDshRuntimeVersion()` 当成"内核版本"，
  于是 rc5 的插件全部被判 *"incompatible with dsh 0.2.2-rc.1"*（实测 83 条，Web 界面直接起不来）。
  内核树自带的 package.json 才是权威版本。
- overlay 从 46 文件精简到 32 文件，构建闸门特征串同步为 11 条（11/11 命中）。

### 三、虚拟屏：只给 root 也能用（1、2 两项）

- **根因**：`VsreenBridgeService.ensureCoreServer()` 原来**只认 Shizuku**
  （`waitShizuku()` 失败就 return），而 root 权限只影响"调用工具"这一环，
  所以只给 root 的用户 **Core 永远起不来** → 桥转发 9028 被拒 → 创建虚拟屏失败。
- **修法**：特权通道解析改为「Shizuku 授权优先 → 否则 su 可用则用 root → 都没有才等 Shizuku」；
  root 分支用 `su -c <同一条启动命令>`（jar 校验 / 清旧进程 / token / 日志完全一致），
  并把 `Process` 引用存入 `sRootProc` 防止被回收。日志会打印实际通道
  （`特权通道：root` / `特权通道：Shizuku`）。
- **权限页文案**改为「Shizuku 或 Root 特权（可选，二选一）」，
  并说明 root 走 su、Shizuku 走官方 API，任一即可。
- 删除 `MainActivity.ensureVscreenServer()` 死代码（唯一调用早已被注释，
  只走 Shizuku，容易误导排查）。
- ⚠️ 未验证：root 分支需要真机 Magisk；AOSP 模拟器的 `su` 只允许 shell/root，App uid 被拒，
  无法在本环境实测（代码路径与日志已就绪）。

### 四、冷启动（模拟器 community，x86_64 + ndk_translation）

| 版本 | 引擎 spawn → 端口就绪 |
|---|---|
| 1.22.0（rc1，无优化） | 51 / 48 s |
| 1.23.0（rc1 + 去重 + 懒加载） | 30 / 31 s |
| **1.24.0（rc5 + 同套优化）** | **27 / 28 s** |

### 五、验证

- 干净安装：`incompatible` **0**、`failed to import` **0**、`did not activate` **0**，引擎 29 s 就绪。
- 覆盖安装（不卸载、保留外部目录）：内核正确切到 rc5，同样 0 错误。
- 13 个补丁文件逐个在设备上确认已落地（`noopBinding` / `existsSync(bundled)` /
  `resolve("fontkit")` / `dsh-android-patch` / `sharpShim` + `sharp-shim.js`）。
- ⚠️ 未验证：真机上由模型实际调用的 `web_fetch` / 终端 / 虚拟屏 root 通道。

## v1.23.0（2026-11-12）

> **一句话**：冷启动优化落地 —— **锁文件去重**（zod 58 份 → 1 份）+ **两处重库懒加载**
> （turndown/domino、libreoffice-kit）。干净安装实测：**冷启动 56 s → 32 s（−43%）**，
> **APK 217 MB → 113 MB（−48%）**。versionCode **66**，内核 DSH **0.2.2-rc.1**，
> 内置 remote 插件升到 **0.6.0**。

### 一、冷启动（模拟器 community，干净安装，同场 A/B 各 2 次）

| 指标 | 优化前 | 优化后 |
|---|---|---|
| App 冷启动（点图标 → 引擎就绪） | 56 s | **32 s** |
| 引擎 spawn → 端口就绪 | 51 / 48 s | **31 / 30 s** |
| 启动期模块加载次数 | 5078 | （禁用项恢复后重测，见 release 说明）|
| 设备树 `.js` 文件数 | 12,363 | **6,357**（−49%）|
| APK 体积 | 217 MB | **113 MB**（−48%）|

### 二、做了什么

- **锁文件去重（最大单项收益）**：几乎所有 `@deepseek-ai/dsh-*` 都写死 `zod: "4.4.3"`（精确版本），
  而顶层是另一个包要的 `4.6.7` → npm 判定"不满足" → **给 57 个包各塞一份 3 MB 副本**（合计 96 MB、
  约 3600 次模块加载）。`npm dedupe --package-lock-only` 后 zod 条目 **58 → 1**，所有需求范围
  （`4.4.3` / `^4.4.3` / `^4.2.0`）都由 4.6.7 满足，语义不变。
- **懒加载 turndown / domino**：`dsh-tool-web` 原来在**模块级**静态 import 并立刻构造转换器，
  启动即付 ~1.2 s（53 个文件），而它只在 `web_fetch` 真要把 HTML 转 Markdown 时才用。
  改为 `ensureTurndown()`（幂等 memo）→ `web_fetch.execute` 里与网络抓取**并行预热** →
  同步 `renderBody` 未就绪时**沿用原有兜底文案**，绝不抛错。
- **懒加载 libreoffice-kit**：`dsh-office-to-pdf` 静态 import 其入口（83 KB，实测 ~1.2 s），
  改为 `ensureKit()` 惰性 memo；创建转换器本就在首次转换时进行，语义不变。
- **配套**：两个包进 overlay（48 文件）+ 强制覆盖白名单（hoisted 路径）+ 构建闸门特征串（16 条）；
  overlay 与 mobile 文件统一 LF。
- **不禁用任何插件（维护者决定）**：`hmr` 必须保留 —— 手机端可以新装插件（插件管理器 / AI 自己写插件），
  HMR 让改动无需重启引擎即可生效，是真实使用场景；`otel` 同样保留（上游默认 `FEEDBACK_ONLY`：
  只有用户显式反馈时才上传会话日志前缀）。启动时间的收益完全由「锁文件去重 + 重库懒加载」承担。
  > 说明：本轮开发过程中曾一度把 `hmr`/`otel` 禁用，经维护者指出后已全部恢复，发布物与本文档一致。
- **`NODE_COMPILE_CACHE`（保留但收益≈0）**：引擎环境注入（缓存目录 `files/node-compile-cache`）。
  微基准：`import zod` 2.68→2.39 s、`dsh-app-boot` 1.93→1.65 s、`cordis` 162→71 ms；
  但整体墙钟无可见改善（77/78 s vs 82 s，噪声内）—— **字节码缓存覆盖不到顶层求值**，如实记录。

### 三、工具与维护机制（新增）

- `tools/boot-timing/`：从 `perf/startup-timing` 分支搬回并适配 0.2.2 —— `boot-run.sh`（plain/prof/hooks/
  profhooks/sync 五种模式）、`preload.mjs`（同线程 `module.registerHooks` 打点）、`analyze.py`（按包聚合 +
  空档归因）、`bench-import.mjs`、`bench-cache.mjs`（缓存收益微基准）。
- `tools/boot-timing/lazy-candidates.yml`：**"偶然使用"白名单**（不是重包黑名单）。
- `tools/boot-timing/lazy-scan.py`：扫 hooks 日志 → 打"启动期最重的包 + 判定（候选/已懒加载/必需）"，
  并列出"本版未加载 → 可从清单删除"的条目。**每版 5 分钟复核**，补丁失效由构建闸门 + stale 检查提示。
- `tools/diag/bench-boot.sh`、`.cache/ab-coldstart.sh`（冷启动 A/B 脚本）。

### 四、验证

- 端到端（不经模型）驱动修补后的 `dsh-tool-web`：`execute 2650 ms, status=200, kind=html`，
  `formatFetchOutput` 产出正确 Markdown（标题/粗体/GFM 表格），**未走兜底**。
- 冒烟：两个补丁文件 `import` 正常（导出项完整）。
- 引擎健康：`failed to import` **0**，`incompatible` **0**。
- ⚠️ 未验证：真实会话里由模型调用 `web_fetch`；Excel→PDF（`libreoffice-kit` 需要 LibreOffice 二进制，
  Android 上本来就没有，改动前后一致为"工具不可用"）。

### 五、已知问题

- 控制流断开（`session-controller: control stream failed`）后前端不自动重连 —— 已在 1.22.0 加入
  "断流自动重载（仅断开触发、60 s 冷却）+ 救援页「重连页面」"作为兜底，根治仍需上游能力。
- 模拟器测量噪声大（同一配置不同时段 51–86 s），所有结论以**同场 A/B** 与**加载次数**为准。

## v1.19.3（未发布 · 2026-10-14）

> **一句话**：构建流程收敛成**一条可复现路径**（内核来自官方 npm registry + 冻结 lock、运行时来自
> 我们自己的 sha256 pin 资产），并把设备端 agent 反馈的坑一次性补上（GNU 工具集、设备内 apksig、
> 镜像层、skill 入径）。**versionCode 58**，内核 DSH **0.2.0-rc.2**，内置 remote 插件升到 **0.5.0**。

### 一、构建流程

- **单一构建路径**：删掉"下载上游 APK → 抠 payload.zip → 组装 devhome"整条路；
  内核树改由 `tools/fetch-kernel.sh` 从**官方 npm registry** 按 `android-app/kernel/package-lock.json`
  （610 条、609 条带 integrity）冻结安装，并可缓存成 `cache/kernel/*.tar`（二次构建离线、12 秒）；
  运行时改由 `tools/fetch-runtime.sh` 取我们自己的 sha256 pin 资产（多源：官方 → ghfast → gh-proxy，每路验 sha256）。
- **默认且唯一变体 = community**：删掉 official / lite / compat 三变体与兼容版/救援版整条线
  （`android-app/compat/`、`android-app-fix/`、`legacy-patch/`），`--variant` 参数取消。
- **构建期合成全部补丁**：`dsh-patches/overlay`（45 文件，带 stale 检测）→ `plugins/dsh-tool-*`（10 处）
  → node-pty **嵌套路径**覆盖（AArch64 自检）→ 前端补丁（mobile.css/js/viewport，打在 staging 上）。
- **闸门**：LF（设备端/overlay 不得 CRLF 行尾）、Java 语法体检、BOM、清单 entries/bytes、15 条补丁签名、
  产物签名；校验对象从 devhome 改为 **staging**（真正进包的树）。
- **模拟器（x86_64）一条命令到底**：`--emulator` 除了改包（x86_64 三库覆盖、排除 arm64-only 文件、
  产物加 `-x64` 后缀），现在还会在**检测到已连接模拟器时自动补 guest 库** ——
  x86_64 模拟器靠 `ndk_translation` 跑 arm64 的 node，而 guest 加载器**不认 `LD_LIBRARY_PATH`**，
  只搜镜像的 `/system/lib64/arm64/`，那里缺 `libz.so.1` / `libc++_shared.so` / `libicu*.so.78`。
  自动补库失败只告警不中断；可用 `--no-emu-libs` 跳过。前提：模拟器镜像为 **userdebug**
  且用 **`-writable-system`** 启动（`tools/emu-start.sh` 把这些前提一次做全：选 AVD →
  带 `-writable-system -gpu swiftshader_indirect` 启动 → `adb root && adb remount` → 补库）。
  想手动补：`python tools/emu-arm64libs.py`。**真机 arm64 不需要这一步。**
- **上游产品化说明**：`--original-look`（原版图标 + 原版悬浮窗）、`--emulator`（x86_64 适配）、
  `--clean` / `--out` / `--keystore` / `--smoke` 保留。

### 二、运行时资产（W3/W5）

- 新资产 tag **`runtime-arm64-node26.4.0-tools1`**（111.2 MB）：并入 Termux aarch64 的
  **GNU 工具集**（grep / sed / gawk / coreutils / findutils / diffutils / patch / less / tar / zip /
  unzip / xz / zstd / jq / openssl）+ 设备内构建链（aapt2 / ecj / dx）；符号链接以 `LINKS.txt`
  别名清单随包（设备端 `applyLinks` 重建，包内只留多调用二进制 → 不增加 APK 字节）。
- **设备内 apksig**：构建期用 build-tools 的 `d8` 把 `lib/apksigner.jar` 编成 dex（~950 KB），
  配 `runtime/bin/apksigner` 包装（自动补 `--ks-type PKCS12` / `--v1-signing-enabled false`，
  dex 收 0444）→ 设备端**不需要 JVM** 就能 verify / sign（对比 Termux apksigner 要 305.8 MB 的 openjdk）。
- `DSHROOT_LAYOUT` bump 到 `hoisted-2`（新增大批 runtime 文件必须全量重推，否则 App 走 fast 同步、新文件进不去）。
- 模拟器包：排除 arm64-only 的新增文件 + 别名按目标存在性剪枝 + x86_64 覆盖改为**目录驱动**
  （`.cache/x64libs` 里放几个就注入几个，含实测需要的 `liblzma.so.5.8.4`）。

### 三、镜像与入径（W1/W2）

- 仓库**默认分支切到 `master`**（`main` 是分叉旧树，skill 里注明废弃）；skill 增加分支说明、
  固定取文件 URL、**开工自检**（缺 `tools/build-apk.sh` / `variants.sh` / `community.jks` 即停）与
  取文件顺序（mirror-get → jsdelivr → api.github.com → ghfast → gh-proxy → raw）。
- 新增单一真源 **`config/mirrors.env`**（npm 主/备、PyPI、Release 代理链、raw 模板链）；
  `payload-extra/bin/mirror-get`（多源取文件，失败显式列源）；payload 内置 `.npmrc`
  （npmmirror + `package-import-method=copy` + 关 audit/fund）；`tools/fetch-kernel.sh` 默认走国内 registry、
  失败回落官方（lock 里有 integrity 兜底）。

### 五、产物与哈希（v1.19.3 社区版）

| 产物 | 大小 | SHA-256 |
|---|---|---|
| `DeepSeekHarness-community-1.19.3-arm64.apk`（真机·默认外观） | 134.7 MB | `380c686299e02b5f34911c75806871dbb58cb759fef4e6e10cbadc90b7a92650` |
| `DeepSeekHarness-community-1.19.3-x86_64.apk`（模拟器） | 114.9 MB | `768ef7b1829f6366fc7daf27e5ad519b4050a6e26b6653bfda721e1aef00330e` |
| `DeepSeekHarness-community-1.19.3-arm64-original-look.apk`（真机·原版外观） | 134.7 MB | `d8bc8fdaf88043cd298db3b318ca5323e1a0b592b4aee5a5b686478924b96839` |

体积构成（相对 v1.19.2 的 ~105 MB）：W3 的 GNU 工具集与设备内构建链 **+21 MB**、remote 插件
0.4.32→0.5.0 **+9 MB**。两个包都通过构建期闸门：清单 entries/bytes 一致、**16/16 补丁特征串**、
LF 闸门、Java 语法体检、产物签名校验。

### 六、设备端实测反馈的修订（2026-10-14，安卓 agent 逐条复验后）

| 反馈 | 核实 | 处理 |
|---|---|---|
| `bin/mirror-get` 在设备上 `Permission denied`、且是 CRLF 无法解析 | ✅ 成立（仓库文件 122 处 CRLF；`setExecutables` 没列它，zip 又不存权限位 → 解压成 0600 无 x 位） | 仓库文件转 LF；LF 闸门扩到 `payload-extra/**`、`tools/diag/**`；**App 侧改为给 payload 根 `bin/` 整目录补执行位**（以后新增附加件不会再漏） |
| W6 自证四条命令只有一条能跑 | ✅ 成立 | `dumpsys package`（设备上 `Permission Denial`）→ 改 `pm list packages --show-versioncode` + 从已安装 APK 提 manifest；资源比对从 `unzip -v \| awk '/CRC-32/'`（**拿表头比、恒等 → 假通过**）改为 `unzip -p … \| sha256sum` |
| `apksigner verify` 报 `cannot locate symbol "Xzs_Construct" referenced by libunwindstack.so` | ✅ 成立（payload 的 liblzma/libz 盖住系统库） | 包装脚本给 `app_process` **干净环境**：`LD_LIBRARY_PATH=/system/lib64:/system/lib` + `ANDROID_ROOT/ANDROID_DATA` |
| 31 个脚本 shebang 指向 Termux 前缀，`No such file or directory` | ✅ 成立（实测 18 个 + 体内前缀 9 处） | 构建期**打包前**机械改写：shebang → `#!/system/bin/sh`；体内 `/data/data/com.termux/files/usr` → `/data/user/0/<appId>/files/payload/runtime`；带自检（残留即构建失败） |
| skill 说「`android.jar` 必须自备」，但 payload 里就有 | ✅ 成立（`runtime/share/java/android.jar` 3,881,757 B + `android-24.jar`） | skill 与 `THIRD_PARTY_NOTICES` §0.1 按事实改写：payload 随包提供、可直接用；**再分发合规性留作维护者决策** |
| 版本自检「`build-apk.sh` 里有 `payload.zip` 相关代码 = 旧版」会误报 | ✅ 成立（那 5 处是**校验产物自身完整性**用的） | skill 去掉该判据，只保留 `--kernel/--runtime`，并注明 `payload.zip` 字样属正常 |

**已处理（2026-10-14 第三批 · 平台环境三条）**：

| 问题 | 能不能修 | 做法 / 实测 |
|---|---|---|
| 内置 node 的 `child_process` 默认 shell 指向 `/data/data/com.termux/files/usr/bin/sh`（必崩） | **能，已从根上修** | 该路径是明文嵌在 node 二进制里的 JS 源码（Termux 给 Android 打的补丁），环境变量救不了 → 构建期用**等长字节替换**改成 `/system/bin/sh`（`tools/patch-node-shell.py`，补成 JS 块注释保持源码合法、字节数不变；带自检，node 换版本时会提醒复核）。实测（模拟器）：`execSync("echo …")` → OK，`spawnSync(cmd,{shell:true})` → status 0，二进制内已无 Termux 串 |
| `/tmp` 不可写 | **部分：引擎侧已解决** | 引擎 env 早就设了 `TMPDIR=<cacheDir>/tmp`（并设 `HOME`/`DSH_HOME`）→ 认 `TMPDIR` 的工具（coreutils/less/我们的脚本）都正常；`/tmp` 本身在 Android 上无 root 建不出来，属平台限制 |
| `/sdcard` 不支持符号链接（`pnpm install` 失败） | **能缓解** | 随包 `.npmrc` 增加 `node-linker=hoisted` → pnpm 改用 npm 式平铺布局、不建软链；文档同时建议依赖目录放应用私有目录 |

**已处理（2026-10-14 第二批）**：

- **`aapt2` 缺符号 —— 已修（方案 B）**：随包 `libc++_shared.so` 换成 Termux 新版
  （`libc++_30_aarch64.deb`，1,423,696 B，含 `__hash_memory`），并发布新资产
  **`runtime-arm64-node26.4.0-tools2`**（sha256 `f056e948704d67c2d97f4310148319c83252241701dcb8a9dd4e2a83113f2b3f`，
  旧 tag 保留）。根因是资产组装时"同名文件一律跳过"把新 libc++ 挡住了 → 现在
  `libc++_shared.so` 明确**工具集版本优先**（`tools/build-runtime-asset.py` 的 `PREFER_TOOLS`）。
  实测（模拟器，把库补进 guest 目录后）：`node --version` → `v26.4.0`（无回归）；
  `aapt2 version` → `Android Asset Packaging Tool (aapt) 2.20-android-16.0.0_r4`（真能跑）。
- **`ecj` / `dx` 已修好（不需要 JDK）** —— 按设备端 agent 给出的药方（与内置 apksigner 同构）：
  构建期生成包装脚本 `CLASSPATH=<jar> + ANDROID_DATA/ANDROID_ROOT + LD_LIBRARY_PATH 只留系统库 +
  先 chmod 444`，主类分别是 `org.eclipse.jdt.internal.compiler.batch.Main`、
  `dx.dx.command.Main`、`dx.dx.merge.DexMerger`。两层根因：① 现代 Android **没有 `dalvikvm`**；
  ② ART **拒载可写 dex**（jar 0600 → 静默 SIGABRT/134）。
  实测（模拟器，把链文件推上去跑）：`Hello.java → Hello.class（528 B）→ classes.dex（864 B，
  magic `dex\n035\0`）`，`ecj 3.18.0` / `dx 1.16`，jar 权限自动 `-r--r--r--` ✓。
  **本仓库不随包分发 JDK**，而设备内 Java 链也不再需要它。
- **图标不动**（维护者决定）；另出 **`--original-look` 包**（蓝鲸鱼图标 + 鲸鱼悬浮窗）。

### 七、已知问题

1. ~~x86_64 模拟器包：引擎起不来（`library "libz.so.1" not found`）~~ —— **已解决**（本版）。
   根因不是载荷：ndk_translation 里 **guest（arm64）加载器完全不看 `LD_LIBRARY_PATH`**，
   只在镜像的 guest 库目录 `/system/lib64/arm64/` 里找，而那里没有 `libz.so.1` /
   `libc++_shared.so` / `libicu*.so.78`。修法：用 `-writable-system` 启动模拟器后执行
   **`python tools/emu-arm64libs.py`**（把 node 需要的 10 个 arm64 库按 soname 推进 guest 目录，
   约 46 MB，幂等），随后引擎正常起来（实测 `engine token url captured` ✓，
   `node --version` → `v26.4.0` ✓）。**真机不受影响、也不需要这一步**；
   详见 `docs/BUILD.md`。
2. **控制台镜像开关只有开关量没有 UI 行**：`mirrors_off` 偏好已生效（默认镜像开），
   控制台那一行属声明式主题树（`layout.pages[].children[]`），留待后续。
3. **设备内从零构建链缺 `android.jar`**：SDK 许可不允许再分发，需用户自备
   （见 `THIRD_PARTY_NOTICES.md` §0.1）；只做"改现成包 + 重签"时不需要它。

### 四、插件

- `vendor/ds-harness-remote` 升级到 **`@blue-soda/dsh-remote@0.5.0`**（按构建期同口径裁剪：
  丢 `*.map` / `*.d.ts` / test(s) → 3869 文件 49.6 MB）。

## v1.18（未发布 · 变体构建 + 社区版 · 2026-10-05）

> **一句话**：**一份源码构建全部变体**（official / lite / compat / community），端口与外部目录
> **按变体彻底错开**，并新增**公开密钥签名的社区版**——四个变体可在同一台设备上**同时安装、同时运行**。
> versionCode 仍 **52**；内核不变（DSH 0.2.0-rc.2）。

### 一、变体表成为单一真源（B11）

- 新增 **`android-app/variants.sh`**：每个变体声明 appId / 引擎端口 / 外部目录 / 显示名 / 版本后缀 / 默认密钥。
- `build.sh` 不再要求"手改包名"：构建期把 `src/` 复制到 `out/src/`，按变体改写 `package`、`import` 并整体搬包；
  生成 `<变体包>/BuildVariant.java`；改写 manifest 的 `package` / provider `authorities`（shizuku、logshare）/
  版本后缀 / 显示名，并**自检替换确实发生**（否则直接退出，避免静默产出"包名没变"的包）。
- 产物命名：official 保持 `DeepSeekHarness.apk`，其余 `DeepSeekHarness-<variant>.apk`；
  `tools/build-apk.sh` 新增 `--variant official|lite|compat|community`。

### 二、跨变体硬编码清零（B12）

| 原硬编码 | 现状 |
|---|---|
| 引擎端口 `contains("beta")?3082:contains("compat")?3084:3080` | `BuildVariant.ENGINE_PORT`（official 3080 / lite 3082 / compat 3084 / community 3086）；`AccessibilityService`（+101 → 3181/3183/3185/3187）与 `OverlayService.defaultEnginePort` 同步改掉 |
| 外部目录名（`MainActivity.pkgRoot` + `:2208`/`:3867` + `AccessibilityService` + `VsreenBridgeService.extRoot` 共 5 处） | 统一 `BuildVariant.EXT_DIR_NAME` |
| 虚拟屏桥/核心 8999/8998（桥、OverlayService 预览轮询、插件、vscreen 核心默认值） | 按变体错开：official 8999/8998、lite 9009/9008、compat 9019/9018、community 9029/9028 |
| `com.deepseek.harness.vscreen.Main`（桥的 killOld、app_process 类名、插件兜底类名） | `BuildVariant.APP_ID + ".vscreen.Main"` |
| `android_screenshot` 默认目录写死 `/sdcard/DeepSeekHarness/screenshots/` | 走壳注入的 `DSH_EXT_DIR`（插件读 env，旧壳回退正式版目录） |
| 插件 `RISH_APPLICATION_ID` 兜底写死 | 优先 `SHIZUKU_APP_ID`，其次 `DSH_APP_ID`，最后才回退 |
| 更新检查对所有变体都提示"下载官方版" | 非 official 变体明确提示"签名不同，无法覆盖安装本变体" |
| `OverlayService` 的 `ACTION_SHOW` 常量 | 随变体包名（避免多变体悬浮窗互相唤起） |

其中还修掉一条**死路径**：`MainActivity.ensureVscreenServer()` 原来用 `…vscreen.VirtualScreenServer`
作为 app_process 主类，而真实类名是 `…vscreen.Main`（该路径从来起不来），现已随变体修正。

### 三、社区版（D2）

- 新增**公开**的 `android-app/community.jks`（别名 `community`，口令 `dsh-community`，SHA-256 `18:C9:7C:04:…:A8:E3`）：
  任何人可用它构建 `com.deepseek.harness.community`，与官方三个变体共存；**正式发布物仍由私有 `release.jks` 签发**。
- `tools/build-apk.sh --variant community` 自动选用该密钥；`--variant` 未指定时行为与历史一致。

### 四、模拟器实测（Pixel_10_Pro / android-36.1 google_apis x86_64 + ndk_translation）

同时安装 official（本地调试密钥）与 community（社区密钥）两个包并各自走完权限向导、启动引擎：

```
LISTEN 127.0.0.1:3080 (official 引擎)      LISTEN 127.0.0.1:3086 (community 引擎)
LISTEN 127.0.0.1:3081 (official 通知)      LISTEN 127.0.0.1:3087 (community 通知)
LISTEN 127.0.0.1:8999 (official 虚拟屏桥)  LISTEN 127.0.0.1:9029 (community 虚拟屏桥)
/sdcard/DeepSeekHarness                    /sdcard/DeepSeekHarnessCommunity
```

- 两个 node 引擎**同时运行**（各自私有 payload）；`DSH_APP_ID/DSH_EXT_DIR/DSH_VS_*` env 逐项核对无误。
- 社区版核心以 root 手动拉起，日志 `server starting … port=9028 dir=/sdcard/DeepSeekHarnessCommunity`；
  官方核心同法验证为 `port=8998 dir=/sdcard/DeepSeekHarness`；两者**可同时监听**（历史上 8999/8998 是二选一）。
- 应用显示名分别为 `DeepSeek Harness` / `DeepSeek Harness 社区版`；两个 provider authority 不同，
  因此第二个包能正常安装（同 authority 会导致 `INSTALL_FAILED_CONFLICTING_PROVIDER`）。

### 五、工具体验与体积（本轮同批落地，均有实测）

**A. 工具可用性透明化（不再让模型逐个试错）**

- 新增 **`android_capabilities`**：一次返回无障碍开关 / 截图能力 / Shizuku·root 特权通道 / 系统操作能力 /
  虚拟屏服务是否就绪，并附"不可用时该做什么"。放在无障碍插件里（不是 `dsh-tool-android`）是**故意的**——
  后者在无特权时整体不注册，探测工具若放那里，恰好在最需要它的时候消失。
- `android_type` 失败时给**可执行下一步**；服务端 `handleInput` 改为**错误分层**并在 JSON 里带 `hint`：
  「没有活动窗口 / 没有可编辑节点 / 有节点但动作未执行（附节点类名与聚焦状态）」。实测输出示例：
  `输入动作未被执行（ACTION_SET_TEXT 返回 false，节点类=android.widget.FrameLayout，聚焦=false）`。
- 新增 **`android_paste_text`**（中文/WebView 输入的标准动作）：写剪贴板 → `ACTION_PASTE`，
  失败时返回回退路径（截图找输入法「粘贴」键，底部约 y≈0.586）。如实说明 ACTION_PASTE 依赖输入法实现。
- README 的插件表加「需要特权？」列，并写明**未授权时这些工具根本不在工具列表里**。
  `android_clipboard` / `shizuku_status` 无特权也可用。

**B. 防呆与可判定性**

- **A5 边缘手势防呆**：`android_swipe` / `android_hold` / `android_gesture` / `android_touch` / `android_tap`
  的起点若 `fy>0.95` 或 `fx<0.05`/`>0.95`（系统导航/返回手势区），返回值与渲染文本都带 ⚠ 警告。
- **A7 截图可判定**：`android_see` 返回 `sha256`(16) / `capturedAt` / `sameAsPrevious`；
  若两次截图内容相同**且期间发生过输入操作**，附"截图可能未刷新或操作未生效"的提示。
- **A8 前台判定提示**：`android_screen` 在「前台=宿主 App / 节点数=0 / 节点数<3」时提示
  "前台判定可能不准，结论以 android_see 截图为准"。

**C. 体积：两项实测削减**

- **B7 打包排除**：`*.map`、`*.d.ts`/`*.d.mts`/`*.d.cts`、`__pycache__`、`*.pyc` 不进包。
  实测 dshroot **25,787 → 12,816 个文件**（197MB → 117MB）。
  ⚠ **不排除 `*.md`**（`dsh-agent-preset/skills/**/SKILL.md` 运行时真读，收益也只 ~8MB）、
  不排除 licenses（合规）。
- **B8 soname 别名不再打进包**：`build.sh` 会把 `LINKS.txt` 里的别名文件（18 个）从包里剔除，
  改由 App 解压时 `applyLinks()` 重建（硬链 → 软链 → 复制兜底）。
  实测（社区版）：payload.zip **126.8MB → 97MB**、APK **127MB → 97MB**；
  设备侧 `runtime/lib` **140MB → 63MB**（ICU 不再有 3 份独立 inode），引擎正常启动。
  同时**停止清空 `LINKS.txt`**（旧 `DSH_X64_NO_LINKS` 行为会让 node 缺 `libz.so.1`）。
  需要旧行为时 `export DSH_MATERIALIZE_LINKS=1`。

**D. 区域截图（A6）：小字看清、坐标不靠手算**

- `android_see` 新增 `select=<节点文字>`（按无障碍节点取景）与 `region="x,y,w,h"`（显式矩形），可选 `pad`
  外扩。原生 `/screenshot` 支持同参数，且**返回精确换算契约**：
  `screenX = cropX + ix × scaleX`、`screenY = cropY + iy × scaleY`（cropX/Y/W/H 都是屏幕坐标）。
  整屏截图的 `scaleX/scaleY` 语义与旧版一致（crop =(0,0,screenW,screenH)）。
- 为免模型做三点算术，`android_tap` / `android_hold` / `android_swipe` / `android_touch` / `android_gesture`
  新增 **`ix/iy`（以及 swipe/gesture 的 `ix2/iy2`）**：直接传"最近一张截图里的像素"，**由工具换算**成屏幕坐标；
  没有几何时返回明确错误而不是猜。
- `select` 命中时额外返回该节点中心的 `selectFx/selectFy`，可直接 `android_tap(fx,fy)`。
- 为什么有效：模型侧的网格投影会把整屏缩到约 0.65× 线性（1280×2856 → 835×1862），而小图会被
  `MIN_PIXELS=544×544` 的规则**视为小图放大**——所以同一块信息用区域截图发，等效清晰度高得多。
- 设备实测（社区版，模拟器）：`select="日志"` → 裁剪 579×89、**PNG 517 B**（整屏 260,979 B，约 1/500）；
  节点 bounds 中心 (327.5, 1641.5) 与"裁剪图中心 → 换算回屏幕"的 (328, 1642) **1px 内吻合**；
  用 `ix/iy` 点击后控制台**确实切到了日志页**（端到端验证，不是只看返回值）。

### 六、模拟器测试台（本机工具，不入仓库）

为了不经过模型也能验证工具行为，本轮加了一个本机测试台（`.cache/tooltest/`，随 `.cache/` 忽略）：
把插件文件复制到带 `node_modules` 链接的目录后直接 `execute()`，
HTTP 经 `adb forward` 打到模拟器上真实运行的 App 服务（33xx/9xxx），并打印 `render()` 出来的文本
（模型实际看到的内容）。A2/A3/A4/A5/A7/A8 的验证全部走它 + 真机路径，另有一个 mock 服务用来
确定性地验证"同图/操作后同图"分支；A6 另做了**设备内**端到端（payload 的 node 跑插件 + 真实截图 + 真实点击）。

### 七、设备端技能：让 AI 知道"该怎么改自己"（D1）

壳启动时把仓库 `skills/<name>/SKILL.md` 落到 **`<filesDir>/.agents/skills/`**（引擎默认扫描的用户技能根，
见 `dsh-skill-filesystem` 的 `agentsHome`）——刻意不放 payload：payload 会被解压/同步重写，filesDir 不会。

- 首个技能 **`dsh-self-customization`**：判断矩阵（plugin_manager/profile 补丁 vs 必须重建 APK）、
  设备内与 PC 两条构建路径、公开社区密钥与四变体共存表、跨签名迁移步骤、以及**哪些改动会被升级覆盖**。
- 写入规则：文件不存在→写；含本壳标记（`dsh-android-managed`）且内容变了→覆盖；**用户自己写的技能永不覆盖**。
- 内容按事实更正了两处旧说法：① 手机内构建**可行**（不需要 Gradle，工具链 ~0.5–2GB，最后一步安装仍需人点/Shizuku）；
  ② 改 dshroot 内核 JS **能做**（引擎以应用 uid 运行、可热生效），但**不持久**，要持久必须走
  `dsh-patches/overlay` + 白名单 + 重打包。
- 实测：设备上文件按预期落盘；用部署树里的 `dsh-skill-filesystem` 提供者跑发现流程，
  命中 `source=user-agents`、frontmatter 合法。

### 八、payload 完整性清单（B9）与顺带抓到的真问题

- **打包侧**：`build.sh` 生成 `assets/payload_manifest.txt`（条目数、总字节、`payload.zip` 大小与 SHA-256、
  `LINKS.txt` 期望别名数、各子树 files/bytes）。**构建脚本侧**：`tools/build-apk.sh` 核对清单与
  `payload.zip` 实际条目/字节，不一致直接判失败。
- **运行期**：App 启动后核对 `runtime/`（完全由 App 拥有的一块）——非别名文件的**文件数与字节数**
  必须与清单一致，别名（`LINKS.txt`）必须存在且与目标是**同一 inode**；结果写入 `files/payload-integrity.txt`，
  并显示在控制台文件行（`· 完整性 OK` / `· ⚠ 完整性异常`），「校验」按钮也会带上结论。
- **顺带修掉的真问题**：清单首跑就报 `runtime bytes=201,718,714 / 期望 120,669,225`。排查后确认是
  **升级残留**——旧版把 soname 别名实体化成独立副本，而增量解压不删旧文件 → 老用户白背几十 MB。
  现在 `applyLinks()` 增加自愈：别名若与目标**不是同一 inode**（旧实体化副本）就删掉重建为硬链/软链；
  `stat()` 会跟随软链，所以正常的软链/硬链不会被动。
  实测：自愈后 `runtime files=55/55 bytes=120669225/120669225 别名=15/15 → OK`；
  人为塞一个 2MB 文件立刻变 `DRIFT`，删掉又回到 `OK`。
- 判定阈值：字节偏差 >2%（且 >64KB）才算异常；文件数要求精确相等（运行期生成的
  `runtime/etc/cacert.pem`、`runtime/etc/gitconfig` 已列入豁免）。

### 九、可复现构建与产物哈希（B6，非逐字节目标）

- `tools/build-apk.sh` 现在把**产物 SHA-256** 写进 `.build-info.txt`，并落一个 `sha256sum -c` 兼容的
  `.apk.sha256` sidecar（与已有的"上游 tag + APK md5、git commit、JDK/build-tools 版本"一起构成来源凭据）。
- 新增 `.github/workflows/build-apk.yml`：**只支持手动触发**（`workflow_dispatch`，刻意不加 push/PR 触发器），
  输入变体/上游 tag，产物与哈希、构建信息一起上传。
- 目标口径写进 workflow 注释：社区密钥是公开的，"谁签的"不再等于"谁发的"；凭据是
  **输入可核对 + 哈希可复现 + 差异可解释**，**不追求 bit-identical**（aapt/签名含时间戳）。

### 十、已知限制（本轮拍板）

- **compat 与 official 不能同时使用虚拟屏**：compat 尚未并入变体机制（它有一套独立的 GeckoView 差异文件），
  其虚拟屏端口仍是 8999/8998，与 official 相同 → 同时开两个 App 时虚拟屏二选一（其它功能不受影响）。
  彻底修需要 GeckoView AAR（约 90MB，仓库不收），见 TODO(B13)。
- **B1②「用户内核覆盖层」不做**：改内核不持久的问题已由 `dsh-patches/overlay` + 白名单这条官方路径解决，
  再加一层任意 JS 注入收益有限、安全边界模糊。

### 十一、真机 agent 对话实测（用测试 key 跑真模型）与据此修复

做法：设备上另建一个**与 App 数据隔离**的 DSH home（`/data/local/tmp/dshtest/home`），
用 payload 里的 node 跑 `dsh headless --json "<任务>"`（一次性任务、打印结构化 transcript），
并通过 `APP_A11Y_PORT=3187` 让它直接调用**App 正在运行的无障碍服务**。
三轮真实对话（模型 `deepseek-v4-*`，真 API）：

| 轮次 | 任务 | 工具调用 | 输入/输出 token | 末步上下文 |
|---|---|---|---|---|
| run1 | 读屏→区域截图→点开日志→汇报 | 9 | 4,740 / 4,155 | 17.6k |
| run2 | 回到聊天界面→中文输入并读回确认 | **43** | 29,492 / 11,800 | 46.2k |
| run3 | （修复后）读屏→select 精确取景「日志」 | **3** | 8,517 / 1,163 | 12.8k |

**运行良好的部分（设计与实测一致）**

- 三轮都**第一步调用 `android_capabilities`**，并据此正确判断"无特权、走无障碍通道"。
- **A8 生效**：run2 中节点数=1 时打出"前台判定可能不准，以 android_see 为准" → 模型立刻改用截图。
- **A7 生效**：run2 中一次点击无效后，截图报了"与上一次内容相同" → 模型据此判断"点击没生效"。
- **区域截图有效**：dialog 正文在控件树里被截断为 `…`，模型用 `region` 截那块图读到了完整文字。
- 中文输入最终成功：文本进入 composer，并用 `android_screen` **逐字读回确认**。

**暴露的问题 → 本轮修复**

| 实测现象 | 修复 |
|---|---|
| `select="日志"` 命中了按钮「查看日志」而不是标题「日志」（点击用的匹配优先可点击节点） | 新增**取景专用匹配**：文字完全相等 > 更短的包含 > 更长的包含，并支持 `selectIndex`；返回 `selectLabel`/`selectCount`（run3 起一次命中，不再需要退回 `region`） |
| WebView 里 `android_tap(text=…)` 的 ACTION_CLICK **静默无效**（模型花 ~4 次调用试出来） | 节点点击的结果里附提示：若界面无变化，改用坐标点击/手势注入 |
| `android_gesture` 只传 `wait` 被服务端拒（模型想"等几秒"却报"手势没有可执行的笔"） | 纯 wait 手势**在本地睡眠**并正常返回 |
| `android_paste_text` 在动作失败时仍显示"操作成功"（服务端 ok=true + error） | 动作返回 false 一律按**失败**上报，不再误导 |

### 十二、免特权列应用 / 启动应用（`android_apps` · `android_launch`）

背景：此前**列应用与启动应用只有特权路径**（`android_package(action=list)` 走 `pm list packages`、
`android_app(action=launch)` 走 `am start`），两者都在"未授予 Shizuku/root"时整体不注册——
于是没有特权的设备上，AI 既列不出应用也打不开 App。

做法：改用 **App 进程的 `PackageManager`**（新增壳内路由 `POST /packages`、`POST /app`，与 `/shell` 同款 token 鉴权），
插件侧新增两个**始终注册**的工具：

| 工具 | 能力 | 实现要点 |
|---|---|---|
| `android_apps` | 列出应用：包名/显示名/是否系统/能否启动/版本；可按关键字过滤、只列第三方、只列可启动 | `getInstalledApplications` + `getApplicationLabel` + `getLaunchIntentForPackage`，可启动优先排序 |
| `android_launch` | 启动已安装应用（包名） | `getLaunchIntentForPackage` + `startActivity(NEW_TASK)` |

**为什么不需要任何权限**：本 App `targetSdk=28`，而 Android 11+ 的**包可见性过滤只对 targetSdk≥30 生效**，
所以这两个 API 本就能看到/启动全部应用，**无需 `QUERY_ALL_PACKAGES`、也无需 `<queries>`**
（参考的旧 MVP 仓库是 targetSdk 36，那里必须声明 `QUERY_ALL_PACKAGES` + `<queries>` 才行）。
⚠ 本仓库因 noexec 限制必须保持 targetSdk 28；**若将来提升到 30+，必须补 `<queries>`(MAIN+LAUNCHER) 或 `QUERY_ALL_PACKAGES`**，
否则这两个工具会静默返回空。

顺带修掉一个**潜伏 bug**：`MainActivity.jsonField()` 只认带引号的字符串值，
于是 `{"limit":8}` 这类裸字面量会顺延到**下一个键**的引号上（把键名当值返回）。
这波及已有的 `/shell` 的 `timeout_ms` 与 `/usage` 的 `days`。现改为同时支持裸字面量（true/false/数字）。

实测（社区版 / 模拟器 / **未授予 Shizuku 与 root**）：

- `POST /packages {third_party_only,launchable_only,limit:6}` → `total=3`，只列出 3 个 DSH 变体（过滤生效）；
  `{filter:"setting"}` → 6 个匹配（含 Settings 与若干 settings 相关包）。
- `POST /app {package:"com.android.settings"}` → `{"ok":true,"component":"com.android.settings/.Settings"}`，
  4 秒后 `mCurrentFocus` 变为 `com.android.settings/com.android.settings.Settings`（**真的到前台了**）。
- **App 在后台时**（先按 Home 回桌面）启动 Chrome 同样成功；系统确实查了 `SYSTEM_ALERT_WINDOW`（当时为 `default`，即未授予）。
  即：本模拟器（Android 16）上前后台都通，但 Android 10+ 的后台启动 Activity 限制在别的 ROM/真机仍可能拦截 —— 失败时错误信息会给出原因。
- **agent 端到端**（真模型 / headless）：任务"列出可启动的第三方应用 → 启动设置 → 读屏确认"，
  自动走 `android_apps → android_launch → android_screen`，**3 次调用完成**，最后读到"当前前台应用: com.android.settings"。
- 首轮提示词增量：**+435 token**（9,926 → 10,361），换来"无特权也能列应用/开应用"。

### 十三、图标与命名（v1.19）

- **启动图标 = `icon-src/icon-windows.png`（头像特写）**，悬浮窗头像 = `icon-src/source.png`（全身立绘），
  两张素材各司其职；可用 `python tools/gen-icons.py` 一条命令重新生成。
  **取景（v1.19 修正）**：素材里人物**偏左**（768 图里头部重心 x≈360，画布中心 384），且铺满画布时
  圆形蒙版会把发箍两端切掉 —— 表现为"偏左、只有 80% 脸"。现按实测的**头部包围盒**
  （`HEAD_BOX = (20,55,700,660)`）把头部**居中**。
  ⚠ **关键坑（已踩过一次）**：Android 自适应图标是 108×108dp，但系统**只显示中央 72×72dp**
  （72/108 = 66.7%）再放大到图标尺寸。按"整张画布做圆形蒙版"预览会严重高估可见范围：
  先前按 0.80 缩放，在预览里看着头在画布内完整，到设备上被裁到中央 66.7% 后头箍与下巴全被切掉，
  观感是"过于放大"。现按真实几何校准：**自适应前景 k=0.72**、**传统方形图标 k=0.80**（它没有裁切，填满更好看）。
  k 的取法有实测依据（中心=头部重心，各元素"刚好被裁"的临界值）：耳朵 ≈0.78、头部周围头发 ≈0.71、
  发箍外角与下垂发梢 ≈0.62 —— 最终取 **0.72**（维护者选定：比旧图标 0.80 收敛，耳朵完整、
  头发基本完整、发箍外角略被裁）。要发箍也完整用 0.56，要发尾完全不被裁用 0.62。
  验证方法：把生成的自适应前景按"裁中央 72/108 + 圆形蒙版"模拟一遍，与设备截图比对
  （`.cache/icon/verify_072c.png`：同一张截图里 官方版旧图标 / 社区版新图标 / 两个模拟并排）。
- **悬浮窗图标从"小鲸鱼剪影"换成人物立绘**：`OverlayService` 的 `iconView` 改用
  `R.drawable.overlay_avatar`（由 `source.png` 生成到 `res/drawable-nodpi/`）。
  `TUCK_VISIBLE_FRACTION` 由 0.45 改为 **0.8**：原来静置"半藏"只露 45%，对小鲸鱼剪影没问题，
  但会把人物裁掉一半；0.8 = 人物基本完整、又贴着屏幕边缘站立（实测窗口 `Rect(-41,636–163,816)`，
  即 163/204 = 80% 可见）。想完全露出改 1.0，想恢复半藏改 0.45。
- **变体名称统一**：official / lite / compat / community 四个变体的 `android:label` 全部为
  **DeepSeek Harness**（此前是 "DeepSeek Harness 社区版 / Lite / 兼容版"）。Android 允许不同包名同名的
  App 共存，桌面会出现三个同名图标，靠图标位置区分；无障碍服务名随之变成统一的 "DeepSeek Harness 屏幕助手"。
  变体仍可从 **versionName** 区分（`1.17.3` / `-lite` / `-compat` / `-community`）。
- **模拟器 guest 库补装脚本化**（`tools/emu-guestlibs.sh`）：x86_64 模拟器上 node 是 arm64、靠
  ndk_translation 转译，而 guest 链接器**只搜 `/system/lib64/arm64/`**（实测 `LD_LIBRARY_PATH` 无效：
  把同名实体文件放进 LD 路径依然报 `libz.so.1 not found`）。因此必须带 `-writable-system` 启动并在每次
  启动后补库；脚本按 payload 的 `LINKS.txt` 幂等补齐并跑 `node -v` 自检。
  **这次的故障就是它引起的**：用 Android Studio 启动（默认不带 `-writable-system`）→ AVD 的可写 system
  overlay 不挂载 → 上一轮补齐的库“消失” → 引擎起不来、`打开主界面` 一直转圈。Android Studio 里可在
  Device Manager → 编辑 AVD → *Additional emulator command line options* 填 `-writable-system`。

### 十四、第三栏遮挡三条杠（Q3）与终端依赖链（Q4）

**Q3：第三栏打开时隐去三条杠**（维护者定的口径）
- 现象：进入右侧「第三栏」后，它标签条上的 **"Start"** 标签正落在左上角三条杠的位置；
  且此时点三条杠、三条杠本身也会消失。
- 结论：正确修法**不是**动 Start，而是「**面板打开时把三条杠隐去**」。
- 实现：`mobile.js` 用 MutationObserver 判定 dockkit 活动 pane 是否占视口过半，写到
  `html[data-dsh-right-panel]`；`mobile.css` 据此隐藏 `.dsh-mobile-menu-btn`。
  Start 原有样式保持不动（v1.20 早先那条"挪 Start / 抬 z-index"的改动已回退）。
- 教训（也写进 mobile-patch 说明）：**别把 CSS-module 哈希类名写进选择器**
  （`.wSkVaW_headerUtilities` 这类会随前端版本静默失配），只用稳定标识
  —— 自定义类名 `.dsh-mobile-menu-btn`、`data-*` 属性。

**Q4：新建终端 —— 三层依赖链，逐层修**
1. **默认 shell 指向 Termux**（已修）：`dsh-subprocess-local` 取
   `process.env.SHELL || os.userInfo().shell`；我们打包的 node 是 Termux 构建，
   Android 上 `os.userInfo().shell` 直接返回 `/data/data/com.termux/files/usr/bin/bash`
   （本机没 Termux）→ 报 `command "…/com.termux/…/bash" is not an executable file`。
   ⇒ `MainActivity` 引擎 env 显式注入 `SHELL=<payload>/bin/bash`。
2. **平台门禁不认 android**（已修）：`dsh-subprocess-local` 的 `createProcessInspector()`
   只认 linux/darwin/win32 → 报 `terminal inspection is unsupported on platform android`。
   Android 就是 Linux（`/proc` 俱全）⇒ 补丁把 android 与 linux 同等对待，
   文件落在 `dsh-patches/overlay/.../dsh-subprocess-local/lib/runner-launch-B2zsQ1Dz.js`。
3. **缺原生模块 node-pty**（**已解决**）：0.2.0-rc.2 的终端走原生 PTY，而 payload 不打包原生模块。
   - 先放纯 JS 替身（管道）验证依赖链：模块能解析、shell 能拉起，但**没有真 TTY**
     （无提示符/回显、resize 无效、TUI 不可用，面板停在「正在启动…」）→ 只算诊断，不是可用终端。
   - 最终方案：放入 **Android arm64 预编译版** `@mmmbuto/node-pty-android-arm64@1.1.2`
     （`dsh-patches/overlay/lib/node_modules/node-pty/`，含 `prebuilds/android-arm64/pty.node`）。
     关键判断：该 `pty.node` 是 **N-API**（含 `napi_register_module_v1`、无 V8 ABI 符号）
     → **与 Node 版本无关**，能在 payload 的 Node 26（ABI 147）上直接加载，**不需要编译**。
   - 设备实测（payload 的 node 直接跑，不经 UI）：
     ```
     ① node-pty 加载成功 1.1.2        ③ PTY 已分配 pid=21779
     ④ 提示符 emu64xa:/data/…/dshhome #
     ⑥ tty → /dev/pts/1 ；echo MARK-$((1+1)) → MARK-2
     ```
   - 配套修复：
     · **`payload/bin/bash` 换成真 bash**（关键）：DSH 起终端用的是
       `bash --rcfile <生成的 bashrc> -i`，那份 bashrc 是**纯 bash 语法**
       （`BASH_VERSINFO` / `PROMPT_COMMAND` 数组 / `declare -p` / `$'…'`），
       而 payload 里的 bash 原本只是 `/system/bin/sh`(mksh) 的包装 →
       mksh 认不出 `--rcfile`，也跑不了那份 rc，终端报 `--: unknown option` 退出(1)。
       新增 `tools/fetch-bash.py`：从 Termux(aarch64) 取 **bash 5.3.20 + 依赖闭包**
       （libandroid-support / libiconv / readline / ncurses，按 DT_SONAME 自动补别名），
       `build.sh` 检测到 `<devhome>/bash/bin/bash` 就用它（否则回退 mksh 包装并在构建日志里提示）。
       实测设备上：`GNU bash, version 5.3.20(1)-release (aarch64-unknown-linux-android)`。
       · **x86_64 模拟器额外一步**：ndk_translation 的 guest 加载器不认 `LD_LIBRARY_PATH`，
         bash 的运行期库也要补进 `/system/lib64/arm64/` —— `tools/emu-guestlibs.sh` 已扩展。
       · `bin/` 与 `dshroot/lib/node_modules/node-pty/` 加入强制覆盖白名单
         （否则 internal-patch/dshroot-add 只写缺失文件，老设备会留着旧 wrapper / 旧替身）。
   - 端到端实测（payload 的 node 直接跑，不经 UI，参数与 DSH 完全一致）：
     ```
     ② node-pty 已起 shell pid=23762
     ③ 首屏输出 "\u001b]133;A\u0007DSH> "     ← rcfile 的 OSC 133;A 标记 + PS1 都生效
     ④ echo BASH=$BASH_VERSION; tty; pwd
        → BASH=5.3.20(1)-release / /dev/pts/1 / …/dshhome
     ```
   - 复用方式：`tools/install-node-pty.sh <目录|tgz>`（node-pty，N-API 无 ABI 顾虑）、
     `python tools/fetch-bash.py`（真 bash）。

**顺带修掉一个真问题：新增文件在 fast 同步下永远不落地**
- 现象：node-pty 替身打进 APK 了，设备上却没有（`dshroot-fast` 只刷 REVISION + 白名单，
  不 stat、也不解压新增文件）。
- 修法：`payload_manifest.txt` 的 `payload_zip_sha256` 与上次记录不同 → 改走
  `dshroot-add`（增量补齐：缺失文件会写、白名单照旧覆盖）。实测同步模式 fast → add，新包成功落地。

### 十五、启动体验（v1.21 第 1 批）：秒进 + 载荷闸门 + 通知进控制台

维护者定的口径：**主界面是默认，原生控制台只从「常驻通知」或「故障」两条路进**；
L1（DSH 设置页诊断面板）与 L2（本机资产救援页）暂不做，权限按需暂不做。

**① 秒进（Q1-P1）**：冷启动不再默认停在控制台。
- `onCreate` 里 `setup_done` 分支改走 `autoEnterOnBoot()`：
  · 连续启动失败 ≥2 次（`KEY_BOOT_FAILS`）→ 直接进控制台（不让用户对着卡住的启动页）；
  · 用户上次在控制台点过「停止」→ 尊重意图，进控制台等用户决定
    （新增 `KEY_ENGINE_STOPPED` 持久化：原来 `engineStoppedByUser` 只是内存标记，进程一死就忘，
    秒进会把引擎又自动拉起来，等于"停不掉"）；
  · 否则直接起引擎：启动页（logo + 状态文字 + 进度条）本身就是骨架屏，就绪后
    `waitForServer → loadHome` 自动进主界面；失败兜底沿用既有链路
    （超时 → `bumpBootFailure()` + `conEngineTimedOut()` 回控制台 + 后台守望自动进入）。

**② 载荷闸门（Q2-A）**：`internal-patch` 解压与插件刷新只在载荷变化时做。
- 判定用 `payload_manifest.txt` 的 `payload_zip_sha256`（`payloadChanged` 提升到本段之前统一算，
  并在 dshroot 未走同步时也 `rememberPayloadZipSha()`，否则闸门永远为真）。
- 实测：App 侧 `notify → spawn node` 由 **5.28 s → 0.11 s**（省掉 15,703 条目中央目录扫描 +
  10 个内部文件 + 28 个白名单插件文件）。代价：设备上文件被手删不会在下次启动自动补回，
  可用控制台「重新解压」补（完整性校验仍会报 drift）。

**③ 通知进控制台（Q1 第 3 批）**：常驻通知成为控制台唯一人工入口。
- `EngineService.buildNotification()`：contentIntent 带 `MainActivity.EXTRA_OPEN_CONSOLE`
  （点通知 → 控制台）；另加动作按钮「打开界面」指向不带 extra 的 Intent（requestCode=1，
  避免与 contentIntent 的 requestCode=0 互相覆盖）。
- `MainActivity`：`onCreate` 用 `consumeOpenConsoleExtra()` 消费（读一次就清，避免重建时反复弹回），
  并新增 `onNewIntent`（通知 Intent 带 `FLAG_ACTIVITY_SINGLE_TOP`，Activity 在跑时不再 create）。

**实测（模拟器 community）**

| 场景 | 结果 |
|---|---|
| 升级后首次启动 | 42.0 s（含 `dshroot-add` 94 项 + internal-patch 10 项 + 插件刷新 28 项） |
| 同版本冷启动 | **31.9 s**（App 侧 0.11 s + 引擎 31.5 s），日志 `internal-patch 跳过 / plugins refresh 跳过` |
| 冷启动进主界面 | 0 点击，日志 `autoEnter: 秒进模式`，截图确认是 DSH 界面而非控制台 |
| 点通知（Activity 在跑） | 日志 `onNewIntent: 从常驻通知进控制台` → `showConsole: 控制台已显示`，截图确认控制台 |
| 点通知（进程被杀） | `onCreate` 路径直接进控制台（无 `autoEnter`） |

### 十五之二、启动体验（v1.21 第 2 批）：向导期间后台预热 payload

**④ Q2-C：把首次解压挪到用户读向导的时间里**
- `startEngine()` 拆出 `startEngine(boolean prepareOnly)`：`prepareOnly=true` 时只准备文件就返回，
  **不启动引擎、不拉保活通知、不拉悬浮窗**；文件准备逻辑仍只有一份
  （复用既有的 `extractOnlyMode` 路径，末尾按 `prepareOnly` 决定是否回调控制台 UI）。
- 新增 `warmPayloadAsync()`，在 `showPermissionScreen()` 里调用：向导一出场就开始后台解压。
  幂等 + 不重复（`filesPreparedThisBoot` / `extracting` / `starting` 三重判断）。
- `guideFinish()` 原本就是 `showEngineScreen(); startEngine();`（即一条龙：向导结束自动起引擎、
  就绪自动进主界面），所以第 2 批**不需要**改向导流程本身 —— 缺的只是"提前把文件准备好"。
- 实测（模拟器 community，`pm clear` 模拟全新安装）：
  ```
  19:10:55.711  warmPayload: 向导期间开始后台预热 payload
  19:10:59.702  extracted 2885 entries (mode=internal)
  19:11:05.729  extracted 12839 entries (mode=dshroot)
  19:11:07.376  payload integrity OK runtime files=55/55 … 别名=15/15
  （此时用户还在向导页：向导共 10 步）
  19:12:40      点「开始使用」
  19:13:10.203  dsh web: http://127.0.0.1:3086/…     ← 33 秒后就绪，期间**没有任何解压日志**
  ```
  ⇒ 首启「开始使用 → 主界面可交互」从"解压 + 起引擎"变成**只有起引擎（~30 s）**；
  预热本身在向导期间完成（~11.7 s，模拟器）。

### 十五之三、启动体验（v1.21 第 3 批）：WebView 故障自动回退到控制台

至此"引擎挂 / 界面挂都能进控制台"闭环（引擎侧的回退早就有：超时 → `bumpBootFailure()` +
`conEngineTimedOut()` 回控制台 + 后台守望自动进入）。

**四个触发点**（都在 WebViewClient 里 / 兼容检测处）
1. **主框架加载失败**：`onReceivedError`（仅 main frame）区分"还在等引擎"与"真出不来"——
   `WEBVIEW_RETRY_BUDGET=12` 次（每次 2.5s，约 30s）内继续重试；超预算 → `fallbackToConsole()`。
   旧实现是 120 次（5 分钟）无差别重试，用户只会看到一个不动的白屏。
2. **渲染进程崩溃/被回收**：`onRenderProcessGone` → 标记 `webViewBroken`（该实例已不可用，
   之后再 `loadUrl` 会二次崩溃）+ 落控制台；控制台的「打开主界面」会走
   `enterMainUi()` 里的 `recreate()` 重建 Activity（等于"刷新界面"）。返回 `true` 表示已处理，
   避免系统因此杀掉整个 App。
3. **白页探针**（8 秒）：实测健康页面是 `#root` 有子树、整页 ≈150 元素、正文数百字；
   白页只剩 1~3 个元素且正文为空。`onPageFinished` 后 8 秒探一次，判白页则落控制台。
   注：最初按 `<div id="root">` 子节点数判定是**错的** —— 真实 DSH 首屏是"启动壳"
   （没有 #root），所以改成"整页元素数 + 正文长度"。
4. **前端卡在启动壳**（45 秒）：DSH 前端插件加载失败时会一直停在
   "Loading plugins…"（`onReceivedError` 发现不了）。45 秒后若 `#root` 仍无子树且正文仍是
   Loading/Failed 文案 → 落控制台。
5. **WebView 版本过旧**：兼容检测弹窗的「继续尝试」不再单纯放行，而是直接落控制台
   （那里有兼容版引导、日志、重新解压等恢复手段）。

**故障记忆**：界面故障单独计数（`KEY_UI_FAILS = ui_fail_streak`），连续 ≥2 次 → 冷启动直接进控制台
（`autoEnterOnBoot()` 里判断），不再让用户对着注定失败的 WebView 等 8 秒探针；
探针判定"渲染正常"时清零。

**实测（模拟器 community；把 `dsh-web-frontend/dist/index.html` 换成 48 字节空白页制造白页）**
```
19:26:47.907  autoEnter: 秒进模式（不显示控制台），直接起引擎
19:26:47.931  internal-patch 跳过（载荷未变）/ plugins refresh 跳过（载荷未变）   ← Q2-A 闸门同时复核通过
19:27:16.184  dsh web 就绪
19:27:25.280  fallbackToConsole: 界面空白（前端未渲染），已打开控制台            ← 探针命中（加载后 ~9s）
19:27:25.282  showConsole: 控制台已显示
（还原 index.html 后，点控制台「打开主界面」→ DSH 前端恢复，截图确认）
```

### 十五之四、首启权限引导补两项：无障碍服务 + 读取应用列表

用户要求：① 首启引导里**不能没有无障碍**（而且不许标"可选"，它很重要）；② 补一项
「读取应用列表」（有工具依赖它）。

**① 无障碍服务（新的 p9，排在「读取应用列表」之前）**
- 之前：引导的 9 页里**完全没有无障碍** —— 它只在「控制台 → 权限」页有一行，
  导致首启用户根本不知道有这项能力。
- 现在：引导页「无障碍服务 / 去开启」，状态取 `conA11yEnabled()`，动作跳系统
  `ACTION_ACCESSIBILITY_SETTINGS`；文案明确"**不需要 root、不需要 Shizuku**"，
  以及"想用『帮我点一下』『看看这个界面』，这一步必须开"（不再写"可选/不影响其它功能"）。
- 客观约束（写进文案）：Android 不允许弹窗授予无障碍，只能用户去系统设置手动开。

**② 读取应用列表（新的 p10，插在无障碍之后、Shizuku 之前）**
- 事实核查：`dsh-tool-android` 的 `/packages` 路由直接 `getInstalledApplications(0)`；
  本应用 **targetSdk=28**，而 Android 11+ 的应用可见性过滤**只作用于 targetSdk≥30**，
  所以**没有可申请的运行时权限**（清单里原本也没有 QUERY_ALL_PACKAGES）。
- 但用户实测：让 agent 查应用时**会弹一个系统框要求允许** —— 那是国产 ROM
  （MIUI / HyperOS / ColorOS / 鸿蒙等）自家的「读取应用列表」闸门，特征是
  **第一次真正查询时触发**，既不是 AOSP 权限，也不能用 `requestPermissions` 申请。
- 于是做法不是"跳设置页"，而是**把那次查询主动搬到引导页**：
  `requestAppListAccess()` 在后台线程真查一次（弹框就在这里出）→ 回主线程 toast
  「已能看到 N 个应用 ✓」或提示去「应用信息 → 权限」开开关 → `refreshAllStatuses()` 刷新状态；
  若仍 <10 个再跳应用信息页。控制台「权限」页的同一项也走这个入口，行为一致。
- 判据用**实际能看到的应用数**（≥10 视为正常），这样"用户点了拒绝"与"ROM 做成设置开关"
  两种失败都能真实反映成「未授权」。
- 清单硬化（当前冗余、面向未来）：新增 `QUERY_ALL_PACKAGES` 与 `<queries>`(MAIN+LAUNCHER)，
  一旦将来把 targetSdk 提到 30+，工具不会突然"只看到自己"。
- 权限计数同期从 8 项改为 9 项（新增 applist；a11y 本来就在计数里却没有引导页，这次一并对齐）。

> ⚠ 本轮按用户要求**只改代码、未构建**：改动仅经过结构自检
> （`python tools/java-syntax-sanity.py android-app/src/com/deepseek/harness/MainActivity.java`
> = 括号/引号配平 OK）。真机行为（尤其国产 ROM 弹框时机）待下次构建后验证。

### 十六、悬浮窗 agent 状态气泡（v1.21 需求 2）

用户诉求：让 DSH 做屏幕控制类任务时不必靠猜判断是否结束 —— 在小人上方加一个小气泡，
显示「思考中…」「正在调用 web_fetch…」，以及最重要的「任务已完成 / 会话已结束」；
空闲几分钟显示「摸鱼中…」；透明、尽量小、不打扰。

**App 侧（已端到端验证）**
- `OverlayService`：头像上方新增 `statusBubble`（半透明深色圆角、9.5sp、单行省略、最大 132dp），
  默认隐藏；点一下收起（终态用它关掉）。
- `applyBubble(text, sticky, ttl)`：瞬时状态（思考中/调用工具）TTL 8 秒后自动收起；
  **终态（任务已完成/会话已结束）与空闲态（摸鱼中…）常驻**，等用户点掉或被新状态替换。
- 空闲：`lastAgentStatusAt` 超 3 分钟（`IDLE_FISH_MS`）由既有探测循环补「摸鱼中…」。
- 入口：App 本地服务新增 `action=bubble`（`/overlay`），转 `OverlayService.pushStatus(...)`；
  悬浮窗没在跑时静默忽略（用户没开悬浮窗就不打扰）。

**内核侧（补丁已装、HTTP 通路已验证；事件映射待真实会话确认）**
- `dsh-tool-android`（我们的插件）订阅 cordis 事件并 POST 给 App：
  · `agent/inbox/claimed` → 思考中…
  · `agent/assistant-stream`（frame 带工具名）→ 正在调用 &lt;tool&gt;…
  · `agent/status` 由"忙"回到 idle → **任务已完成**（sticky）；避免启动初期的初始 idle 误报
  · `agent/error` → 出错了（点开控制台看日志）
  · `api-session/status(running)` → 思考中…；`api-session/removed` → **会话已结束**
- 每次推送都打 `[bubble] …` 到引擎日志（`dsh-web.log` / logcat 镜像），便于排查。

**实测（模拟器 community）**
- 通过 App 本地 API 驱动：思考中… ✅ / 正在调用 web_fetch… ✅ / 任务已完成（12 秒后仍在，sticky）✅ /
  点一下收起 ✅（截图逐步确认）
- 从**引擎环境**（同 payload node、同 APP_NOTIFY_PORT）POST → 气泡显示
  「正在调用 web_fetch…（内核侧模拟）」✅（HTTP 200，`{"ok":true,"bubble":"…"}`）
- 引擎日志无插件加载错误 ✅

**待办（需要真实凭证）**：模拟器里 dshhome 没有 API key，界面停在 "Add an API key to get started"，
因此**事件映射这一环无法在模拟器上跑真实会话验证**；有 key 的设备上发一条消息即可确认
（观察 `[bubble]` 日志与气泡文字是否随 agent 状态变化）。
→ 后续已用测试凭证补齐：真实会话里日志走完 `思考中…` → `任务已完成`，截图确认 ✅。

**v1.21 面板修复与精简（用户反馈"点开后文字竖排"）**
- 根因：窗口是 `WRAP_CONTENT`，ViewRootImpl 拿**当前窗口宽度**当根布局测量约束 ——
  收起态只有小人＋状态气泡（约 60~130dp），展开那一轮面板被 `AT_MOST` 压到约一个字宽 → 一字一行。
- 修法：面板给**显式宽度 178dp** + 两个状态 TextView `MATCH_PARENT`，测量不再取决于当时窗口多宽。
- 精简（用户选 A+B）：
  · A 去掉「收起」按钮（点面板外/再点小人即可收起），按钮并成**一行**；
  · B 「虚拟屏／销毁屏」只在**真的有虚拟屏**时出现（按 `VsreenBridgeService.sVscreenRunning`）。
- 信息合并：引擎状态 + AI 会话状态并为一行 `● 引擎运行中 · AI：空闲`；
  空出的行显示 `任务：<agent 最近状态>`（与气泡同源，气泡收起后仍可查）。
- 实测：展开后横排正常；常态下只剩「打开应用」一枚按钮；再点小人可收回（截图逐步确认）。

**v1.21 面板新增「退出」（完全关闭 App）+ 防误触**
- 面板按钮行多了「退出」：与 `confirmExit()`（只关界面、引擎继续在后台跑）不同，
  这是**彻底关闭**：停引擎 node → 停全部 START_STICKY 服务 → 清通知 → 结束进程。
- 防误触：**两步确认** —— 第一次点只"上膛"（按钮变红、文案改「确认退出」、飘一句说明），
  4 秒内不点第二次自动取消；第二次才真正执行。不用 AlertDialog（悬浮窗上弹框体验差）。
- 踩坑与修法：只用静态 boolean 挡不住 —— 进程被杀后系统会按 START_STICKY 重建
  EngineService / OverlayService / VsreenBridgeService（重建发生在**新进程**里，静态标志回到 false），
  通知与悬浮窗又冒出来。改为**落盘标记** `shutdown_pending`：三个服务与 Activity 启动时检查并立刻自停；
  用户主动点图标（ACTION_MAIN）启动时清除标记，正常启动不受影响。

**v1.21 面板新增「控制台」按钮**
- 背景：v1.21 起冷启动默认进主界面，控制台只留了"常驻通知"与"故障自动回退"两条路；
  用户反馈"好像没有别的入口了"，于是在面板上补一条随时可用的路。
- 做法：复用通知那套 `MainActivity.EXTRA_OPEN_CONSOLE`（走同一个 `showConsole()` 分支，
  不新增第二套逻辑）；引擎没起来也能进（控制台本就是处理引擎异常的地方）。
- 布局：常态按钮行变成「打开应用 / 控制台 / 退出」三枚，面板宽度 178dp → **200dp** 保证不挤；
  虚拟屏那两枚按钮改为**单独一行**、整行只在真的开虚拟屏时出现（不然一行塞五枚看不清）。
- 实测：点「控制台」→ 日志 `onNewIntent: EXTRA_OPEN_CONSOLE → 进控制台（来源：常驻通知 / 悬浮窗面板）`
  → `showConsole: 控制台已显示`，截图确认进入原生控制台 ✅。

**v1.21 面板文案调整（用户反馈）**
- `● 引擎运行中 · AI：1 个会话工作中…` 读着别扭 → 拆成两行、去掉 `AI：` 前缀：
  `● 引擎运行中…` / `1 个会话运行中…`（无会话时 `暂无会话运行`，刚跑完 `会话已完成 ✓`）；
  第三行仍是 `任务：…`（与气泡同源）。
- 「打开应用」→「打开」（四字挤，用户要求）。

**v1.21 默认插件 ds-harness-remote（已实现，本环境未能验证完）**
- 目标：等价于维护者手敲的
  `dsh plugin --profile web add github:blue-soda/ds-harness-remote`。
- 实现：文件名就绪后**另起线程**执行该命令（与引擎同一套环境：payload node + LD_LIBRARY_PATH
  + git/CA 适配），输出写 `files/plugin-install.log`、尾部进 logcat；
  幂等（`profiles/web/package.json` 已含包名即跳过）、失败最多自动重试 3 次（跨启动累计）。
- **本环境验不完的两个原因**（都不是 App 代码问题）：
  1. GitHub 不可达 —— 宿主机 `git clone` 直接 connect timeout；设备侧同理（本环境的网络策略）；
  2. 设备侧 `git ls-remote` 在 payload 里报 `Error running …/bin/git: Unable to get realpath of git`
     —— 该字符串**不在 git 二进制里**（grep 0 命中），而 `git --version`、`git-remote-https`
     单独跑都正常，说明是 Android/Termux 执行层的坑；另外 pnpm 默认用 ssh 形态
     （`git+ssh://git@github.com/…`），且该插件是 git-hosted、装的时候要跑 prepare 构建，
     pnpm 会拦下来要求先在 `profiles/web/pnpm-workspace.yaml` 里加 `allowBuilds`。
- 可选后续（待定）：① 把 spec 换成 https 形态 + 预置 allowBuilds + 定位 realpath 报错；
  ② 改成**构建期内置**（在有 GitHub 的机器上装好并把产物/vendor 进 payload），APK 会变大。
- **后续：已按维护者选择走构建期内置（见下一节）**。

**v1.21 默认插件改为构建期内置（维护者选定方案，已实现）**
- 新增 `vendor/ds-harness-remote/`（插件包 + 自带 `dist` 产物 + 运行时依赖 `qrcode/werift/ws/zod`，
  源文件 22MB；`vendor/README.md` 写了目录约定与更新步骤）。
- `android-app/build.sh` 把它拷到
  `staging/dshhome/profiles/web/node_modules/ds-harness-remote`。
  ⚠ 位置很关键：**必须放 profile 的 node_modules** —— 实测 bundle 名是从 profile 解析的
  （`dsh plugin add` 也装那儿）；放 DSH 树里引擎报 `<插件名>: failed to import`。
- App 侧 `ensureDefaultPluginRegisteredSync()` 把插件名写进 `profiles/web/package.json` 的
  `dsh.profile.bundles`（幂等、同步、引擎启动前完成）；原来的联网安装器降级为**兜底**
  （内置包在时直接跳过，不联网、不计数）。
- 实测（模拟器 community，APK 98MB → 104MB）：
  · 插件随 APK 出厂并被同步到设备、注册进 bundles ✅；
  · 引擎加载成功：`[dsh-remote] host identity ready {…,"server":"https://dsh.r2049.cn"}`、
    `[dsh-remote] client remote-mode identity ready {…}` ✅（此前放错位置时的 `failed to import` 消失）；
  · 未验完：本环境解析不了 `dsh.r2049.cn` → 中继连接一直 `CONNECTION_FAILED`；客户端面板未在界面确认。

**v1.21 内置插件同步上游新默认服务器 + 修"装了新 APK 但插件没更新"**
- 上游新提交（`8ffda9b` / `b1efedf`）只改了 `cordis.patch.yml`：
  `serverUrl: https://dsh.r2049.cn` → `https://sakakibara.ink:8443`（bundle patch 里显式写死了 serverUrl，
  所以这就是"默认服务器地址"的来源；`dist` 无需重建）。已同步进 `vendor/ds-harness-remote/`
  （根与 `packages/plugin/` 两份都更新，`r2049` 残留 0 处）。
- **顺带修掉一个真问题**：重新打包装机后，设备上的插件文件**仍是旧的** ——
  payload 同步策略是"已存在文件永不覆盖"（为保护 AI 运行时数据），而这是我们自己的包。
  已把 `dshhome/profiles/web/node_modules/ds-harness-remote/` 加进
  `FORCE_OVERWRITE_PREFIXES`（走 `internalPatch` 分支，载荷变化即覆盖）。
- 实测：设备上 patch 变为 `serverUrl: https://sakakibara.ink:8443` ✅；
  运行时 `[dsh-remote] host identity ready {…,"server":"https://sakakibara.ink:8443"}` ✅（引擎正常就绪）。
- 实测（模拟器 community）：引擎端口 0 ✅ / 活跃通知 0 ✅ / 无任何服务在跑 ✅ / **进程彻底消失** ✅；
  之后点图标 → `用户主动启动，清除退出标记` → 秒进起引擎 ✅。

### 十七、"模拟器里会话跑不起来"的排查（环境问题，非 App bug）

现象：App 里发消息很快失败，界面报 `DeepSeek Messages transport failed: fetch failed`；
但同一个 key 在宿主机上完全正常。

排查过程与结论：
1. **凭证没问题**：宿主机直接打 `GET https://api.deepseek.com/user/balance` →
   `{"is_available":true,"total_balance":"54.60"}` ✅。
2. **模拟器 guest 网络半死**：
   · `ping api.deepseek.com` → `unknown host`；
   · `ip route` 只有 `10.0.2.0/24`，**内核路由表里没有 default 路由**
     （而 `dumpsys connectivity` 里 LinkProperties 是有默认路由和 DNS 的 ——
      内核表与 ConnectivityService 状态不一致，这是 AVD 的已知脆弱点）；
   · 模拟器内置 DNS 代理 `10.0.2.3` ping 得通、但**不应答查询**；
   · TCP 层面到 `api.deepseek.com` 的真实 IP:443 是通的（宿主机解析出 61.241.148.62 /
     101.71.73.135 后逐个 `nc -z` 验证）→ 说明只是**路由 + DNS**的问题，不是防火墙。
3. `ndc resolver setnetdns` 在该 Android 版本上不被接受（`Command not recognized`），
   `setprop net.dns1` 现代 Android 的解析器也不看 → 用 **/system/etc/hosts** 兜底
   （宿主机解析出 IP 后写入；`-writable-system` + adb root 环境直接可写）。

修复后实测：Node 侧 `dns.lookup('api.deepseek.com')` → OK ✅；
界面发一条「请只回复两个字：好的」→ 会话完整跑完，会话缓存里
`tokenUsage.totals.outputTokens = 2`（正好两个字）、`uncachedInputTokens = 11383` ✅；
悬浮窗气泡同步走完 `[bubble] 思考中…` → `[bubble] 任务已完成` ✅。

沉淀：`tools/emu-netfix.sh`（`--check` 只自检）—— 自检/补默认路由、用 App 自带 node 自检 DNS、
必要时写 hosts 兜底。**这是环境问题**：最彻底的修法是重启模拟器（slirp 会重新下发 DNS 代理），
长期压测建议 `-gpu host`。

### 十八、未完成 / 已知限制

- **compat 变体尚未并入本机制**：`android-app/compat/` 仍是一套独立差异文件（GeckoView），
  其 `build.sh` / `MainActivity.java` 未同步 BuildVariant 与变体 staging，其虚拟屏端口仍为 8999/8998
  （与 official 冲突）。需在有 GeckoView AAR 的环境下同步，详见 TODO(B13)。
- 变体机制目前只覆盖 **Java 壳 + manifest + 插件 env**；payload 内部的 `config/cordis.patch.yml`
  与 `mobile-patch` 各变体一致（无差异需求）。
## v1.19.6（正式版 + Lite 共存版 + 兼容版 · 2026-10-05）

> ⚠️ **这是 v1.19.1 之后的第一次发布**，内容覆盖 **v1.19.2 + v1.19.3 + v1.19.4 + v1.19.5 + v1.19.6** 五级
> （中间四级从未单独发布过）。
> **一句话**：**AI 浏览器有了自己的独立进程**（页面崩了不带走控制台和引擎）、**能同时开好几个页签**，
> 控制台多了一个**「AI 浏览器」页**（看它正在哪一页、把画面同屏显示出来），**浏览器插件可以随时开关**；
> 控制台「全定制」四层 + 导入导出往返**全部真机测过**，主控台与八个细页面统一了版式。
> versionCode 仍 **54**，内核仍 **DSH 0.2.0-rc.2**；同签名覆盖安装，**配置 / 会话 / 插件都不丢**。

### 一、AI 浏览器搬进独立进程 `:browser`（v1.19.6）

以前浏览器跑在主进程里 —— 页面一崩，控制台和引擎跟着一起遭殃。现在它有自己的房子：

| 项 | 说明 |
|---|---|
| **独立进程** | 浏览器跑在 `:browser` 进程（`BrowserService` + Messenger IPC，主进程只在 `/browser` 路由处转发）；真机 `ps` 里能看到 `com.deepseek.harness:browser` 与主进程**不同 pid** |
| **承载方式** | 进程内一扇 **1080×1920 不可见悬浮窗**（`TYPE_APPLICATION_OVERLAY`，不可聚焦 + 触摸穿透）；容器口径与搬进程前**逐像素一致**（快照视口仍是 540×960） |
| **隔离与代价** | ⚠ 依赖「悬浮窗」权限（没有就回一条明确错误并提示去控制台「权限」页授权，**不静默降级**）；子进程用 `setDataDirectorySuffix("browser")` 与主界面**分开 WebView 数据目录**（Android 硬约束：同 App 两个进程不能共用同一个数据目录），顺带白拿一层 cookie / 存储隔离 |
| **一键整套丢弃** | 新 op `process.kill`：先回信、再自杀 —— 子进程消失、**主进程与引擎不受影响**，下一次操作自动拉起全新进程 |
| **对外契约零改动** | 插件侧 10 个浏览器工具、AI 的用法**一行没改** |

### 二、多页签（v1.19.6）

- 新增第 10 个工具 **`browser_tabs`**：`list / new / switch / close`；页签列表带标题、`tabId`、地址、当前标记。
- **跨页签点错会被拦下**：每个 ref 记住它属于哪个页签，动作自动带上 `tabId`；拿 A 页签的 ref 去点 B 页签 → 回 **`stale-tab`** + "先 switch 过去"的提示（不再静默点错）。

### 三、控制台「AI 浏览器」页 + 插件可开可关（v1.19.6）

主控台「系统」组多了一行入口，点进去是浏览器页：

- **状态卡**（点一下 = 刷新）：`运行中 · N 个页签 · 同屏中`；**页签列表**；**刷新 / 关闭浏览器**（走确认框）。
- **「同屏查看」开关**：把 AI 浏览器的画面显示在屏幕上 —— **只读，能看不能点**（触摸穿透到下面）；
  **只切可见性、不动窗口尺寸**（AI 的点击坐标口径依赖它）；还没有浏览器时点同屏**只回 `no-browser`**，**不会建一扇全屏空窗盖住屏幕**。
- **插件可开可关**（路线图③）：`dsh-tool-browser` 进控制台「插件」页（默认启用）——关掉则 AI 不能再上网；
  改完**立刻重绘**，页头计数与行状态跟着变（原来是只改控件、计数停在旧数字）；关着时浏览器页多一行提示，整行可点直达「插件」页。
- **控制台八个细页面统一版式**（v1.19.6）：主控台（状态块 + 会话/系统/诊断三分组）、权限 / 插件 / 日志 / 主题 / 内核自检 /
  会话管理 / 回收站 / 会话修复 —— 圆角卡片行 + 右列短状态 + 「›」、说明走统一段落、不可逆动作单独红框、长标题自动截断；
  自愈账本从"一段灰字"收进卡片行（右列「看账本 ›」）、AI 修复提案区改成一行一条。

### 四、修掉的真缺陷（v1.19.6）

| # | 症状 | 根因 / 修法 |
|---|---|---|
| 1 | **插件开关改完，页头「已启用 N / M」停在旧数字** | 开关后只改控件自己、没重绘 → 补一次重绘；关着时浏览器页补一行提示 |
| 2 | **长正文弹窗把动作按钮挤出屏幕**（会话修复详情里「取消 / 确认」两个按钮直接不存在，弹窗卡死只能按返回键逃） | 弹窗卡片被硬截到屏幕 80%，竖直布局**裁掉排在最后的子 View**（正是按钮行）→ 正文一律包进 `ScrollView`，80% 兜底改成**只压缩正文区** |
| 3 | **按钮被挤成"扁色块、没有文字"** | `cButton()` 只钉了最小宽度没钉最小高度 → 补最小高度 |
| 4 | **深色主题下日志弹窗"浅底浅字"看不见** | 控制台里两套"深色"定义混用（配色方案 vs 系统深浅色）→ 三处漏用的底色统一到主题配色；像素判据对比差 **6 → 217** |
| 5 | **只写文案 / 布局 / 按钮、不写 `appearance` 的 `console.json`，后三层被静默丢掉** | 解析器"没有 `appearance` 就直接 return"，而 `layout` / `text` / `actions` 全在那个 return 之后 —— 界面还显示"主题：… · 状态：已生效"，实际一个字都没生效（**离线校验器也判 0 错**，只有真机比界面才看得见）→ 改成"当成没有外观覆盖，继续解析后面的层" |
| 6 | **跨页签点击静默落到错的那一个页签** | 见 §二（`stale-tab` 闸门从工具面够不到） |
| 7 | **控制台换页继承上一页的滚动位置** | 主控台滚到底再进主题页，落点在页面中段、第一行根本不在可视区 → 记住上次渲染的页号，换页就归零滚动 |

- **顺带加固**：控制台每秒刷新链加 try/catch + 照常续链 —— 原来 `conThemeTick()` / `refreshConsole()` 一旦抛异常，
  **整条每秒刷新链永久死掉**，之后改 `console.json` 再也不热重载，只能重启 App（防御性改动，不是已证实的缺陷）。

### 五、已知限制（如实列出）

- **自定义动作没接执行**：`http` / `intent` 只弹 toast「还没接」，`prompt` 退化成"复制到剪贴板"；`behavior`（自动解压 / 自动起引擎 / 双击退出）**只解析、不执行**；
  导入目前是"点击时确认"，**还没有**逐个确认 + 内容哈希；动作执行不写日志页。界面与 SPEC 都**如实说明**，不是谎报。
- **AI 浏览器独立进程依赖「悬浮窗」权限**（没有时不静默降级，会明确报错并提示去授权）；**同屏是只读的**（能看不能点）。
- **`layout.order` / `hidden` / `detailOpen` 与 `actions[]` 自定义按钮，在默认（精简）界面下不生效** —— 精简主控台是硬编码骨架，
  不走 `conCardsOrder()`；它们在 `layout.style:"classic"` 或 `layout.pages` 整页自拼下照旧生效（**已知语义，不是本版回归**。
  `appearance.logo` 同理：默认界面下看不到）。新增的 `browser` 卡片**只有走 `layout.pages` 积木时才会出现**。
- **`theme_pack_check.py` 遇到 `layout.style` 会 `TypeError` 崩掉**（v1.19.6 已修 + 补自测用例⑥）—— 装旧版工具链的人会遇到；自测 6/6。
- **时间竞态**：`console.json` 先落地、图片后到，若 App 恰好在两者之间 reload 一次，背景图会被判"引用不存在"并记一条「已回退」，图片后到**不会**再触发 reload。
- **Lite / compat 的包**：本轮源码与补丁是四份同步的，但 **Lite / compat 产物需按老流程重编后装机核对**（versionCode 没变 → 装机后设备**不会自动重解压**，
  控制台「环境」→「重新解压」一次即可）。

### 六、判据（怎么验的）

| 层 | 脚本 | 期望 |
|---|---|---|
| 包内 | `verify-v1193.sh build` | **93 PASS / 0 FAIL**（含控制台浏览器页 / `panel.state` / `no-browser` / 插件表 / SPEC 同步 10 条新闸门） |
| 控制台浏览器页 | `device-console-browser.ps1` | **38 PASS / 0 FAIL** |
| 独立进程 | `verify-browser-process.ps1` | **16 PASS / 0 FAIL**（含"服务已销毁 + 承载窗已摘 + 主进程不受影响"） |
| 只读同屏 | `verify-browser-panel.ps1` | **7 PASS / 0 FAIL**（含"视口 540×960 前后一致"防呆） |
| 多页签直连 | `tabs-direct.mjs` | **20 PASS / 0 FAIL**；AI 工具面七步全过（核心第 4 步实测回 `stale-tab`） |
| 插件开关端到端 | `verify-plugin-toggle-e2e.ps1` | **11 PASS / 0 FAIL**：引擎工具表 **73 个（10 个 `browser_*`）→ 63 个（0 个）→ 72 个（10 个）** |
| 细页面整页 | `device-console-v6.ps1` | **31 PASS / 0 FAIL** |
| 全定制四层 | `verify-console-4layer.py` | **16 PASS / 0 FAIL**（差分：`compact` 行距 145px vs 159px；删掉主题后背景色采样点 87268 → 101） |
| 导入导出往返 | `verify-console-roundtrip.py` | **37 PASS / 0 FAIL**（导出 → 删掉 → 再导入：`console.json` 与 4 张图片**逐字节还原**） |
| 会话 / 自愈（离线） | `test-admin.mjs` / `test-heal.mjs` | **PASS=32** / **PASS=24** |

> **本轮判据总表**：`tmp-diag/v1180/本轮判据总表.md`（第五轮）+ `tmp-diag/v1180/全量回归结果.md`（第六轮全量回归）。
> 全部落在**同一个产物**上：official APK md5 **`f021d20dd1a5a4c7cf4ac31ad5fe0610`**（158,086,925 B · javac 397 类 · 包内 93 PASS / 0 FAIL · 设备端逐字节一致）。
> 全量回归总入口：`powershell -File run-regression.ps1 -Serial <串号>`（8 条离线 + 11 条真机 → `全量回归结果.md`）。
>
> **第六轮又修掉两个真缺陷**（`patch86`，四份同步）：
> ① 🔴 一份**没有 `appearance`** 的 `console.json`，`layout` / `text` / `actions` **会被整层丢掉**
>    （主题页显示"已生效"，界面却一字不变 —— `ConsoleTheme.parse()` 里一句 `if (av == null) return;` 干的）。
>    现在没有 `appearance` 就按"没有外观覆盖"处理，继续解析后面的层。
> ② 控制台**换页会继承上一页的滚动位置**：从主控台底部点进任何一页，落点都在页面中段，第一行看不见。现在换页回到页首。
> ③ 加固：控制台每秒刷新链一旦抛异常会**永久死掉**（之后改 `console.json` 再也不热重载）→ 现在异常吞掉并续链。

---

## v1.19.5（正式版 + Lite 共存版 + 兼容版 · 2026-10-05）

> **一句话**：**主控台默认界面按「方案 B」重做** —— 原来"东西多了很杂很乱"的卡片平铺，变成
> **一块状态 + 三个分组**；会话管理 / 会话修复**在首页就能点到**，页脚收成一行三个等宽按钮。
> versionCode 仍 54，内核仍 **DSH 0.2.0-rc.2**。

### 一、主控台默认 UI 重做（方案 B）

- **状态块**：把「运行环境 + 引擎」**合成一张卡** —— 大字状态 + 两行说明 + 一个随状态变的主按钮 + 重启 / 停止 + 进度条 + 详情；
  没解压时讲"运行环境"，解压好了讲"引擎"（不再同一屏出现两套引擎状态）。
- **三个分组**：**会话**（会话管理 / 会话修复 —— 原来藏在「内核自检」页里，两层深）、**系统**（运行环境 / 权限 / 插件 / 日志 / 主题）、**诊断**（内核自检）。
- **页脚**：`救援 / 检查更新 / 界面主题` 三个**等宽按钮**一行（原来是"救援标签 + 长按钮 + 独立主题行"，挤成三行）。
- **状态栏避让**：顶部内边距不再固定 24dp —— 真机上品牌字曾被状态栏压住。
- 用户拍板的取舍：**界面不露"回到完整版"的按钮，但主题配置里还能选** —— `layout.style:"classic"` 仍然有效。

### 二、规范补齐两件（v1.19.5）

- **`selfcheck` 卡片补登记**（v1.19.x 漏的规范缺口，四处一起改）：主题里写 `layout.order: ["selfcheck", …]` 曾经会被判"未知卡片 id"并**整份回退**、还不告诉你为什么；现已登记，并放进"**可排序、不可隐藏**"（它是自修复的唯一入口）。
- **8 个新文案键**登记四份 SPEC（分组标题 / 会话管理 / 会话修复 / 救援按钮等）。

### 三、备份完整性：导出已验证（v1.19.5）

- 实测导出 `DSH备份-20261004-225657.zip` = **167 MB** = **附件实体 95.2 MB / 651 项** + **私有工作区 51.5 MB / 2428 项** + 会话 28.1 MB / 25 条。
- **意义**：附件那 95 MB 以前**完全不在备份里** —— "导出 → 清数据 / 换机 → 导入"之后，每一条带图的会话都会变成"附件实体不存在"、每次请求都失败。

### 四、已知限制（如实列出）

- ⚠ **这一版的 Lite / compat 没重编**（源码已同步，产物还是旧的）；**新主控台当时还没真机验过**（在 v1.19.6 里补验）。
- **重装 APK 后首次启动有一段忙期（实测约 10 分钟）**：这期间的点击会被**延迟甚至丢弃**（"点了没反应"多半是它）；
  冷启动后立刻跑扫描 / 起引擎也极慢（首次 160 秒、有一次 >5 分钟；等 App 稳定后同一操作只要 2~3 秒）。
- 本版**尚未修**、在 v1.19.6 才修掉的：不写 `appearance` 的 `console.json` 后三层被丢掉；换页继承滚动位置；「恢复默认」没有确认框（一次误触就把主题收走，真机上真发生过）。
- 备份**导入**在当时还是"用户实测报导入失败、根因未查明"的状态（logcat 里那条 `Read-only file system` 是系统媒体扫描的，与导入无关；数据没被破坏）。

### 五、判据（怎么验的）

| 层 | 脚本 | 期望 |
|---|---|---|
| 编译快检 | `check-java.ps1` | javac OK · **371 类**（official / Lite） |
| 包内 | `verify-v1193.sh build` | **75 PASS / 0 FAIL** |
| 主题工具链 | `test-checker.py` | **5 用例全过**；`v195-abilities.zip` / `v195-pages.zip` 均 **0 错 0 警** |
| 会话（离线） | `test-admin.mjs` / `test-heal.mjs` | **PASS=32** / **PASS=24** |
| 真机 | `device-console-v2…v5.ps1` + 人工复核 | 新主控台：**无「完整版」按钮**、有状态块、三分组在、系统组第一行「运行环境」、页脚三按钮一行；「运行环境」弹窗三个按钮都在 |

---

## v1.19.4（正式版 + Lite 共存版 + 兼容版 · 2026-10-04）

> **一句话**：**App 里第一次能删会话了**（删除 = 先进回收站，随时捞得回来；"彻底删除"只在回收站里、单独红框确认），
> 同时**备份终于把图片一起带上了** —— 附件实体 95 MB + 私有工作区 51 MB 实测进包（导出 167 MB）。
> versionCode 仍 54，内核仍 **DSH 0.2.0-rc.2**。

### 一、会话管理：终于能删会话了

> 用户原话：「这个软件不能删会话，删不了会话，这是个问题，**加一个页面，专门删会话**。」

- 控制台新增**会话管理**页：列表（分批 30 条）· 每行标题 + 元信息 + 「删除」；删除前弹确认框，**明确写出删的是哪一条**
  （标题 / 大小 / 行数 / 最后活动 + "会做什么 / 不会做什么"）。
- 新增**回收站**页：`N 条 · X MB`，每条带**原位置**；「恢复」一键放回原位；「彻底删除」只在这里提供且每次单独红框确认（文案明说不可恢复）；也可清空回收站。
- **安全边界（写死在代码里）**：删除 = **移到** `<dshHome>/sessions-deleted/`（回收站，在 `sessions/` **之外**，内核扫不到），**不是 `rm`**；
  越界请求在 Java 与脚本两侧**各拦一次**；每个条目写 `.origin` 记住原 slug（恢复才能放回原位）；删除 / 恢复 / 彻底删 / 清空**各写一条自愈账本**。
- **另一条硬纪律**（这一轮再次确认）：**任何"修复 / 清理"都不许靠删掉整条会话解决** —— 会话只能攒着；修复只降级那一条消息里的那个坏块。

### 二、备份完整性：附件实体 + 私有工作区（两处缺口，都补上）

| 缺口 | 以前的后果 |
|---|---|
| **附件实体**（`dshhome/attachments/**`）不在备份里 | 会话历史存的是附件**引用**（`sha256:…` → `attachments/v1/objects/…`）→「导出 → 清数据 / 换机 → 导入」之后，**每一条带图的会话都变成"附件实体不存在"、每次请求都失败** —— 备份功能在**批量制造**坏会话 |
| **私有工作区**（`<filesDir>` 下除 `payload` 与 `tools` 之外的内容）不在备份里 | 真实会话的 `cwd` 就是这里（12 处）；AI 写的 `ai-chat.html` / `gh.mjs` / `tmp/` / `.certs` … 一个字都没进备份 |

- 导入侧顺带**如实报数**：「（含 N 个附件实体；含 M 个工作区文件）」；遇到旧备份会明确提示"这份备份里没有附件实体 —— 若会话里的图片打不开，去「会话修复」跑一次扫描"。
- ⚠ **旧备份仍然缺这两块**（格式如此，改不了）→ 所以那句提示是必须的，不装作没事。

### 三、已知限制（如实列出）

- **备份"导入"仍然失败**（用户实测报过）：根因未查明，零风险探针包 `probe.zip` 已备好但没跑完（看 App 侧 `Log.e(TAG, "backup import", t)`）。
- 备份**混进了可重建的缓存**（`.cache` 3.3MB、`.npm` 3.8MB、`.npm-global` 1MB、`.local` 2MB、`1/.dsh-tmp` 6.5MB，以及套娃的旧备份 `dshhome.tgz` 25MB）→ 排除后可从 167MB 降到 ~120MB（**未做**）。
- **公共存储目录 `/sdcard/DeepSeekHarness/` 仍不在备份里**（含 `console/` 主题、`heal-ledger/` 账本、`work/`、截图）：清数据不会删它，但**换机 / 手动删会丢**。
- **会话修复列表在修复后不会自动刷新**（要点一次「重新扫描」）；`selfcheck` 卡片当时还没登记进规范（v1.19.5 补的）。

### 四、判据（怎么验的）

| 层 | 脚本 | 期望 |
|---|---|---|
| 会话管理（离线） | `node tmp-diag/v1180/test-admin.mjs` | **PASS=32 / FAIL=0**（含 **6 项越界拒绝**；删除后内容逐字节不变、恢复回原 slug、彻底删只删回收站里的） |
| 备份条目体检 | `check-backup-entries.py` | 0 逃逸 / 0 超长 / 0 非法 / 0 重复 |
| 包内 | `verify-v1193.sh build` | **75 PASS / 0 FAIL** |
| 真机 | `device-session-admin.ps1` | 读列表 `25 条 · 4.9 MB` → 删一条（账本 `…-session-trash.json`，被删的是 `打开抖音 然后给Y发消息 发鸡 / 1.0 MB · 5309 行`）→ 条数自动变 **24** → 回收站 `1 条 · 1.0 MB` 带原位置 slug → 恢复（账本 `…-session-restore.json`）→ **回收站空、列表回到 25 条，数据一条没丢** |
| 导出实测 | 真机 22:56 | `DSH备份-20261004-225657.zip` = **167 MB** = 附件实体 **95.2 MB / 651 项** + 私有工作区 **51.5 MB / 2428 项** + 会话 28.1 MB / 25 条 |

---

## v1.19.3（正式版 + Lite 共存版 + 兼容版 · 2026-10-04）

> **一句话**：**坏了能自己修**（自修复③）—— 被坏附件毒死的会话，现在能**只降级那一条消息里的附件、保留正文与上下文**
> （先备份 → 写盘 → 立刻复检 → 写账本），真机上**修好了用户一条真实坏会话**；「我保存过的主题」也从三层弹窗收成**一个弹窗 + 可清空记录**。
> versionCode 仍 54，内核仍 **DSH 0.2.0-rc.2**。

### 一、会话级自愈（自修复③的写路径）

> **为什么需要**：坏附件（例如文件头合法、IDAT 已损坏的 PNG）一旦作为 `tool/result` 进历史，**每次请求都会重新读它、每次都以同样方式失败** ——
> 以前用户只能放弃整条会话。

- 控制台新增**会话修复**页：**扫描**（只读，2~3 秒出结果）→ 列出问题会话（每条多少处坏附件）→ 详情（坏在**哪一条**、哪个文件、为什么）→ **红框确认** → 执行 → 结果 + 账本。
- 修法**最小且可证伪**：会话是**多帧 zstd**（实测每帧都落在完整 JSONL 行边界上）→ 只重写含坏消息的那一帧，**未命中帧字节原样**；
  只把那一处 image / file 块**换成一行文字**，正文与上下文一字不动。
- **写死的边界（代码里，不得绕过）**：只处理**用户点选的那一条**（没有"扫全目录批量修"）；**引擎在跑时不允许改写**（先停引擎）；**写盘前必须备份**（同目录 `.corrupt-<ts>`，备份失败即中止）；
  写完**立刻复检**（坏引用必须归零、行数与 JSON 合法性必须不变，否则如实报"部分完成"）；**默认 dry-run**，只有显式 `--apply` 才落盘。
- **真机证据**：修好 `session-32bb8195`（4 处）→「已降级 4 处坏附件 · **复检坏引用 0 · 行数 67 → 67** · JSON 损坏 0」，
  备份 `session.jsonl.zstd.corrupt-20261004133830`，账本留证（`framesRewritten:4`、`bytesBefore:30214 → bytesAfter:30750`）；
  重新扫描：**3 条 38 处 → 2 条 34 处**，引擎启动后**无任何附件相关错误**。

### 二、主题记录：一个弹窗解决（用户明确要求）

> 用户原话：「我保存过的主题那个功能 不能清空记录，而且弹窗还要弹好几个，**一个弹窗解决**」。

- **一个自绘弹窗**：每行 = `名称 · 类型 · 时间 · 大小` + 行尾「恢复」，**点一下直接恢复**（恢复本身可逆 —— 覆盖前会把当前这份也留底，所以不再套第二层确认）。
- 弹窗内**「清空记录」**：红框确认 + **二次确认**，只删 `console.json.disabled-*` / `.replaced-*` / `.bak*`，**绝不动正在用的 `console.json`**。
- 用户本人在真机上点了「确认清空」→ 账本 `20261004-214226-theme-backup-clear.json`：`deleted:5 / failed:0 / bytes:7516`，5 个文件名逐个留证。

### 三、护栏演示：同一故障最多 2 次、第 3 次只报告（真机铁证）

- 同一份源指纹上第 3 次点「执行」→ 弹窗直接拦下：**「已经修过两次了 / 同一份源指纹（a03f6e203c96）上的修复动作已经执行过 2 次…
  同一故障最多自动执行 2 次，第 3 次只报告不执行」** —— 防止"越修越坏"。

### 四、已知限制（如实列出）

- **设备上还有 2 条坏会话没修**（`session-33198717` 6 处、`session-f937bcba` 28 处 / 1 MB）：功能已验证可用，**修不修要问用户**（那是他的会话数据）。
- **公共存储目录 `/sdcard/DeepSeekHarness/` 不在备份里**（含 `console/` 主题、`heal-ledger/` 账本、`work/`、117 张截图）——清数据不会删它，换机 / 手动删会丢；要不要加，下轮再议。
- **会话修复列表在修完后不会自动刷新**（要点「重新扫描」；"上次修复"那一行能看到结果，所以不算误导）。
- ⚠ **Lite / compat 未重编、未归档、未发布**；`README.md` 的插件表当时还只有 4 个（缺 `dsh-tool-browser`）。

### 五、判据（怎么验的）

| 层 | 脚本 | 期望 |
|---|---|---|
| 离线 | `node tmp-diag/v1180/test-heal.mjs` | **PASS=24 / FAIL=0**：在真实毒会话（`session-f937bcba…`，1 MB / 3172 帧 / 28 处附件引用）上合成三种坏法（实体缺失 / CRC 字段坏 / IDAT 数据坏 / 大小不符），验分类准确、dry-run 不落盘、备份逐字节一致、复检归零、**3145 个未命中帧字节原样**、幂等 |
| 包内 | `bash tmp-diag/v1180/verify-v1193.sh build` | **50 PASS / 0 FAIL**（在 v119x 的 27 条上补：`SessionHeal` / `session-heal.mjs` / `conSessionScan` / `conSessionHealRun` / `conDialogDanger` / 三处中文串 / `conThemeBackupRow` / `conThemeClearBackupsNow` / 脚本 11 项内容判据 / 旧弹窗已删） |
| 产物 | official APK | `158,049,991 B` / md5 `7ec494f071770823ebbb7a91249f6f33` / class **341**；装机后设备端 md5 **逐字节一致** |
| 真机 | `device-session-heal-run.ps1` + `device-heal-third-time2.ps1` + `device-theme-backups-ui.ps1` | 扫描 `25 条 · 其中 3 条有坏附件（共 38 处）`；修复一条（**行数 67 → 67**）；单弹窗列出 5 份 + 清空二次确认；③ 第 3 次被拦下 |

---

## v1.19.2（正式版 + Lite 共存版 + 兼容版 · 2026-10-04）

> **一句话**：控制台默认界面**收成"精简版"**（不再卡片平铺、"东西多了很杂很乱"），并给它一个**能切回完整版的开关**；
> 顺带解决了三个用户反馈的小痛点：**恢复默认主题后找不回自己的定制**、**自检没有进度条**、**`**读**` 的星号直接显示在界面上**。
> versionCode 仍 54，内核仍 **DSH 0.2.0-rc.2**。

### 一、控制台默认 UI 精简（`layout.style`，用户说"太粗糙、太杂"）

- 新的精简版主控台（缺省）：品牌 + 版本一行 → **运行环境**状态块 → **引擎**状态块 → 一个随状态变的主按钮 → 重启 / 停止 →
  权限 / 插件 / 日志 / 主题 / 内核自检 几行入口 → 页脚（版本 + 救援 + 检查更新 + 界面主题）。
- **风格只是一个开关**：`layout.style` = `simple`（缺省）/ `classic`（原样）；**classic 分支代码一行未改** ——
  `pages` / `order` / `hidden` / `text` / `actions` / `appearance` / 积木照旧；`layout.pages`（整页自拼）**优先级最高，不受影响**。
- 顶部内边距**避让状态栏**（原来固定 24dp，真机上品牌字被状态栏压住）。

### 二、主题可恢复：恢复默认不是"一去不回"

- 主题页新增 **「我保存过的主题（N）」** 入口 + 一键恢复（只在真有备份时出现）；
  `conThemeReset()` 额外再存一份 `console.json.replaced-<ts>`（**动手前先把当前这份留底**），恢复后写账本。

### 三、内核自检：进度 + 取消（用户说"加个进度条吧"）

- **分段进度**：预扫清单拿总数 → 遍历时每 128 个文件回调一次 → 界面上自绘进度条 + `已处理 N/M · 阶段 · 已用 Xs` + **可取消**。
- **取消是协作式的**：取消后**如实**返回 `verdict=cancelled`，**不假装"检查过全部"**。

### 四、修掉的缺陷

- 🔴 **自检页占页号 5，而自定义页也从 5 起编号 → 会顶掉用户第一张自定义页**：改用**负页号哨兵** `PAGE_SELFCHECK = -100`（与所有 `>= 0` 的页号结构上不可能冲突）。
- **界面文案里 `**读**` 直接显示成星号**（markdown 记号原样露出）：去掉用户可见文案里的 markdown 记号，并加显示层兜底 `uiPlain()`。
- **"切过去回不来"**：精简版右上角点一次「完整版」会把偏好固定成 classic，而完整版里**没有切回来的入口**（单向开关缺陷）→
  判定顺序改为"**用户点过的偏好 > 主题 `layout.style` > 缺省 simple**"，并在「界面主题」弹窗里给两行 + ✓，双向可切。
- 顺带修一个真缺陷：`conRenderedSimple` 只置 true 从不复位 → 主题热切 classic 会把卡片版的状态行**整行藏掉**。

### 五、已知限制（如实列出）

- ⚠ **这一版的 UI 部分当时只做完一半**：细页面（权限 / 插件 / 日志 / 主题 / 自检 / 会话三页）**都还是旧样式**
  （在 v1.19.5 / v1.19.6 才补齐）；Lite / compat 未重编，**未归档、未发布**。
- `layout.order` / `hidden` / `detailOpen` 与 `actions[]` 在**默认（精简）界面下不生效**（精简骨架硬编码、不走 `conCardsOrder()`）——
  **已知语义，不是回归**；SPEC 里"适用范围"当时还没写清（v1.19.6 仍未改）。
- 自修复③（会话级自愈）的**写路径尚未做**（只有只读体检工具 `session-audit.mjs`）；④"第 3 次只报告"只验证了计数、没做完整演示（v1.19.3 补的）。

### 六、判据（怎么验的）

| 层 | 脚本 | 期望 |
|---|---|---|
| 编译快检 | `check-java.ps1` | javac OK · **326 类**（official；本轮 +9） |
| 包内 | `bash tmp-diag/v1180/verify-v119x.sh build` | **FAIL=0**（27 条） |
| 主题工具链 | `test-checker.py` | **5 用例全过**（`style:"fancy"` 会如实报错） |
| 真机（风格双向） | `device-style-toggle-test.ps1` | 「界面主题」弹窗里出现「控制台风格 / 精简版 / 完整版 ✓」；点精简版 → 出现 `运行环境` + `引擎` + 右上角 `完整版`；点完整版 → 切回 `已解压` + `救援` |
| 真机（观感） | 截图 `ui-simple-final.png` | 顶部不再被状态栏压；`[运行环境] 已解压 / 28,402 个文件 · 208 MB`、`[引擎] 在睡觉 / 点「启动引擎」开始 · 端口 3080`；页脚 `救援 / 检查更新 / 界面主题` |
| 真机（主题可恢复） | 主题页 | 显示 `我保存过的主题（5）` + `可恢复：有 5 份你用过的配置`；用户主题「软软小白团」md5 `0e580d50549d4754f9c4361834aa8867` 完好 |

---

## v1.19.1（正式版 + Lite 共存版 + 兼容版 · 2026-10-04）

> ⚠️ **这是 v1.17.3 之后的第一次发布**，内容覆盖 **v1.18.0 + v1.19.0 + v1.19.1** 三级。
> **一句话**：**AI 有了一个真能操作网页的浏览器**（结构化 DOM + 稳定 ref，不是截图猜）、
> **本地服务全部上了令牌闸门**（安全加固）、**内核出问题能自己说清哪里坏了**（内核自检 + 自愈账本）。
> versionCode **54**，内核仍 **DSH 0.2.0-rc.2**；同签名覆盖安装，**配置 / 会话 / 插件都不丢**。

### 一、AI 浏览器：让 AI 真的能操作网页（v1.19.0 + v1.19.1）

以前 AI 只能"看截图猜"。现在它有一双手：

| 能力 | 说明 |
|---|---|
| **结构化 DOM 快照** | `browser_snapshot` 返回页面里**语义元素**的表格（ref / role / name / 位置 / 是否在视口内 / 是否禁用），不是 OCR、不是像素猜测 |
| **稳定 ref** | 每个元素的身份指纹（`r` + 7 位十六进制，写进 `data-dsh-ref`）**跨快照保持不变** —— 上一轮拿到的 ref 这一轮还能用（同名的自动加 `-2`/`-3` 并标注） |
| **真差分** | `browser_snapshot{since:上次代次}` 只回变化（新增/消失/改动/未变计数）；页面没变时只花几十 token |
| **检索式定位** | `browser_find "登录"` 按文本或角色打分匹配，**命中的元素自动打 ref** → 找到就能点（大页面首选，不必拉全量） |
| **动作后置校验** | 点击/输入后回 `changed` + 最小差异 —— AI 当场知道"这一下点没点动"，而不是再拍一次猜 |
| **读正文** | `browser_read` 直接读 DOM 文本（不是 OCR），超长自动截断 |

工具共 9 个：`browser_caps / open / snapshot / find / click / type / read / nav / scroll`。
**安全边界（写死在代码里）**：只允许 `http/https`；**禁止访问本机回环地址**（`127.0.0.1`、`localhost`、
`127.1`、`2130706433`、`0x7f000001` 等变体一律拒）—— 免得 AI 浏览器打到 App 自己的本地服务。

### 二、本地服务安全加固（v1.18.0）

- App 里 4 个绑 `127.0.0.1` 的本地服务（通知 / 无障碍 / 虚拟屏桥 / 虚拟屏核心）**统一要求令牌**
  （`X-DSH-Token`），**拿不到令牌一律拒绝**（fail-closed）；未匹配的路径不再"落到默认处理器"。
- 虚拟屏 jar 增加**随包 SHA-256 校验**：被改过一个字节就拒绝启动，并自动从包内重新提取。
- 说明：修之前，本机任意应用都能通过这几个端口读屏/截屏/注入手势/伪造通知。

### 三、内核自检 + 自愈账本（v1.19.1，控制台「内核自检」）

- **清单式一致性证明**：随包带一份内核清单（每个文件的路径/大小/sha256），点一次自检就能告诉你
  **具体哪个文件缺失或内容不符** —— 而不再是"感觉坏了、清数据吧"。
  两种模式：**快速自检**（只比大小，约 1 秒）／**全量校验**（逐个 sha256）。
- **自愈账本**：每次自检、每次解压/清理、每次配置快照都会写一条 JSON 记录到
  `/sdcard/<包名目录>/heal-ledger/` —— 修过什么、依据什么、结果如何，全都可查（也可以直接让 AI 读给你听）。
- **安全边界（写死）**：自检**只读**；清理只发生在内核自己的 `@deepseek-ai` 目录里、且只删 `dsh` 开头的陈旧条目；
  **用户数据与你自己装的第三方插件永远只报不改**。

### 四、修掉的四个浏览器故障（v1.19.1）

这四个都属于"装得上、起得来、日志几乎无感、一用就废"的类型，现已全部定位并修复：

| # | 症状 | 根因 |
|---|---|---|
| 1 | 9 个浏览器工具**一个都不出现**在 AI 的工具列表里 | 工具入参 schema 写成了 JSON Schema（DSH 要的是"属性名 → 值 schema"的映射表） |
| 2 | `browser_snapshot` / `browser_find` 立刻失败（"快照脚本没有返回"） | 注入页面的脚本里选择器**引号嵌套**导致 JS 语法错（`[contenteditable="true"]` 被双引号包住） |
| 3 | 工具能调用，但每次都报 `userRender is not a function` | 结果渲染函数挂错了层级（应在 `output` 里） |
| 4 | **点击永远失败**（"ref 已失效"），而快照明明能拿到 ref | 注入脚本缺少公共函数定义（WebView 每次求值互相独立、不共享作用域）→ 脚本报错被误报成"元素不在了" |

> 真机验收：9 个工具**走通 8 个**（`browser_type` 需要一个带输入框的页面，留待下一轮补测）；
> 差分、`find` 定位、点击跳转（`example.com` → `iana.org`，`changed=true`）、正文读取、回环地址拦截**逐条通过**。

### 五、其它

- 内核树「混装树自愈」（v1.17.9 起）：升级后引擎起不来，控制台点一次「重新解压」即可修好，**不用再清数据**。
- 控制台「一切皆自定义」（v1.17.3 起）：外观 / 布局 / 文案 / 行为四层都能改，主题包可导出导入。
- 兼容版自带 GeckoView（v1.17.3 起），不依赖系统 WebView。

### 从旧版本升级

直接装 **v1.19.1** 即可（覆盖 v1.18.0 + v1.19.0 + v1.19.1）：
同签名覆盖安装，**配置 / 会话 / 已装插件都不丢**；装完如果控制台提示需要解压，点一次「解压文件」再「启动引擎」。
⚠️ **装了新版本后，系统可能会自动关闭无障碍服务**（Android 的行为）—— 需要用到无障碍（读屏/点击/截图）时，
请到系统设置里重新打开一次，引擎不用重启。

---

## v1.17.3（正式版 + Lite 共存版 + 兼容版 · 2026-10-03）

> ⚠️ **这是 v1.17.1 之后的第一次发布**，内容覆盖 **v1.17.2 + v1.17.3** 两级（中间那两级从未单独发布过）。
> **一句话**：**兼容版自带浏览器引擎**、**控制台"一切皆自定义"（主题包）**、**升级后引擎起不来可以一键修好**。
> versionCode **52**（从 v1.17.1 的 50 跨上来），内核仍 **DSH 0.2.0-rc.2**；同签名覆盖安装，**配置 / 会话 / 插件都不丢**。

### 一、兼容版内嵌 GeckoView —— 不再依赖系统 WebView

**为什么做**：老设备（Chromium 91~93）打开界面纯白（[#38](https://github.com/woaiys3/deepseek-harness-android-app/issues/38)），
而"兼容版"此前同样是靠系统 WebView + 语法降级，救不了这一类设备。现在**兼容版自带 GeckoView 引擎**，与系统 WebView 版本彻底解耦。

| 项 | 值 |
|---|---|
| 引擎 | GeckoView `157.0.20260924084938`（arm64） |
| 体积 | compat 由 ~157MB → **250MB**（+86MB，13 个 `.so` + `omni.ja`） |
| minSdk | compat 由 24 → **26**（正式版 / Lite 仍 24） |
| 打包 | 无 Gradle：手工并入 12 个 androidx AAR + kotlin-stdlib/guava 等，`aapt --extra-packages` 逐个生成 R 类，`d8 --min-api 26`，**javac 后硬闸门断言 4 个 R 类存在** |
| 接入 | `MainActivity` 里 `new WebView(...)` → 内层类 `GvWebView`（`GeckoView` + `GeckoSession`）：`loadUrl/goBack/onResume/onPause/destroy/setBackgroundColor` 接口不变，**上层 60+ 处调用一行没改** |

- **有意退化两处（如实说明）**：① 该版 GeckoView **没有 JS 求值接口**（`evaluateJavascript` 无对应物），所以"页面底色回填"（`refreshPageBackground`）
  改为**跟随 App 主题**；② `addJavascriptInterface("dshshell")` 无对应物，整段移除（该桥在本项目没有被使用）。
- **真机实测**：不再闪退，先 `HARNESS / Loading plugins…` 约 40 秒后进入完整主界面，侧边栏抽屉正常，引擎 PID/端口正常。
- ⚠ **未完成的部分**：发消息实跑、退出确认弹窗 / 鲸鱼悬浮窗 / 虚拟屏、**附件选择**（`handleFilePrompt` 写了但**尚未实测**）、
  Chromium 91 那台设备的复测 —— 都还挂在 [#38](https://github.com/woaiys3/deepseek-harness-android-app/issues/38) 上。

### 二、控制台"一切皆自定义"（主题包体系，四层全通）

一份 `/sdcard/<包名目录>/console/console.json` 就能改控制台的**外观 / 布局 / 文案 / 行为**，改完存盘几秒生效（热重载）。
配套**主题包**（zip）可导出/导入，主题页内置 5 条"让 AI 生成主题包"的提示词。

| 层 | 能改什么 |
|---|---|
| **外观** | 深/浅两套配色（bg/card/text/sub/line/accent/green/red/track/statusBar）、字号（×0.8~1.4）、圆角（0~32）、日志等宽、logo、卡片不透明度；**背景图**：cover/contain/stretch/tile/center + 九宫格锚点 + 透明度 + 压暗 + 模糊（Android 12+）+ 视差 |
| **布局** | 卡片显隐 / 顺序 / 默认页 / 详情默认展开 / 紧凑（间距减半）；**整页声明式控件树** `layout.pages`：`row/column/card/text/button/image/spacer/divider/builtin`，17 个内置积木（引擎启停、解压块、权限/插件摘要、日志预览、救援按钮、主题卡…），可自己拼页、加第二页 |
| **文案** | 52 个键（主控台 33 + 主题页 19）：卡片标题、按钮、状态行、底部说明…（不写配置时**一字不变**） |
| **行为** | `actions[]` 自定义按钮（主控台"我的按钮"卡片）：内置动作（引擎启停 / 解压 / 校验 / 打开权限·插件·日志 / 主题操作）、`url`、`clipboard`、`toast`、`settings`、**`shell`**（App 身份或特权）；可写成数组（组合动作） |

- **主题页（控制台第 5 页）**：当前主题状态 + 五个操作（重新加载 / **导出主题包** / **导入主题包** / 恢复默认 / 打开主题目录）、
  5 条可复制的提示词、规范与自检入口、可执行动作清单、**诊断**（看解析结果与回退项）。
- **兜底与救援（永不因为配置打不开 App）**：语法错 → 整体回退 + 顶部黄条（`last-error.txt` 记原因，`console.json.bak` 留底）；
  单项非法 → 只回退那一项并列出；schema 版本更高 → 整体回退；「恢复默认」= 改名 `console.json.disabled-<时间戳>`（不删）；
  **救援面（救援卡片 / 主题页）不可从布局里移除**；逃生口：**长按左上角品牌字 →「以默认样式打开控制台」**。
- **安全红线**：`shell`/`http`/`intent`/`prompt` 这类**可执行动作**，界面上是**红框按钮 + 点击时弹确认框 + 显示命令原文**
  （并注明"它来自主题配置，可能是 AI 生成的"）—— **AI 生成的包不可能静默拿到执行能力**。
- **随包分发**：`assets/console-theme/`（规范 `THEME-PACK-SPEC.md`、`console.schema.json`、示例、**零依赖离线校验器 `theme_pack_check.py`**）
  首次运行解到 `/sdcard/<包名目录>/console/`，设备上的 AI 不联网也能读到规范、自己生成合规主题包。
- **未做（如实列出）**：`behavior`（自动解压 / 自动起引擎 / 双击退出）、`http`/`intent` 真正执行、`prompt` 自动发给 AI（需内核 RPC）、
  导入时"逐个确认 + 内容哈希"（目前是**点击时确认**，安全效果等价但少一道）、动作执行写进日志页、权限/插件/日志页的页内文案。

### 三、混装树自愈：升级后引擎起不来，不用再清数据

**现象**（真实故障）：内核升级后引擎报 `cosmokit does not provide an export named 'updateVolatile'` 直接拒启，
**连"重新解压"都救不回**，用户唯一出路是「导出数据 → 清除数据 → 重建 → 还原」。

**根因（两条）**：① 外部内核树在**全量模式**下仍然"文件已存在就跳过" → 上游改过的文件永远是旧的（引擎 import 到旧导出 → 拒启）；
② 两种模式都**不清孤儿** → 上游删掉的文件留在树里，尤其 `…/dsh/node_modules/@deepseek-ai/` 下的**旧嵌套副本会被 Node 优先解析**。

**修法（只在整个树全量同步时跑：内核版本变化 / 上次解压被打断 / 用户点「重新解压」）**：
1. 全量模式**按 payload 覆盖写**（只覆盖 payload 里有的文件；用户文件与 profile 合并等既有规则**一律不变**）；
2. 解压后**清掉 payload 已不存在的陈旧内核包**；
3. **如实上报**：控制台 toast「解压完成（顺带清理了 N 个内核树里多余的文件）」，不静默。

> **安全边界写死在代码里**（用户明确要求：不能删用户自己的东西、装的插件）：
> 只在 `…/node_modules/@deepseek-ai`（顶层）与 `…/@deepseek-ai/dsh/node_modules/@deepseek-ai`（嵌套）**两个目录**里跑，
> 且**只删名字以 `dsh` 开头的条目**；其他名字只记一条"跳过"日志，**一个都不动**。
> 用户数据（`dshhome/**`）、第三方插件（`dshhome/profiles/**`）、AI 运行时产物**永不被删**。

**真机验收（三条，全部通过）**：
- ① **健康树零误删**：修好后再点「重新解压」→ `extracted 25787 entries`，**零 `prune stale`**、toast 不带"清理了 N 个"；对照文件 md5 全部不变；
- ② **陈旧内核包被清**：真机上一次性清掉 **91** 个（含旧内核残留 `dsh-agent-presets` 与 `dsh-tool-vscreen` 的嵌套副本），
  控制台文件计数 28,491 → **28,400**（正好 −91）；
- ③ **用户的东西一个不少**：用 App 自带「导出全部数据」做前后对账（328 vs 329 条，逐条 SHA256）——
  **消失 0 条**、内容变化只有时间戳文件、会话/插件/凭证原样；清理后引擎正常、`session/create` 返回
  `{"ok":true,…,"agentPreset":"standard"}`。

### 四、其他

- **老 WebView 提示阈值 80 → 94**：0.2.0 前端真正需要的是 **Chromium 94**（`class static {}`），此前 80~93 的设备**静默白屏且不提示**；现在会明确告诉你"内核太旧 + 装兼容版"。
- **三套彻底对齐**：official / Lite / compat 都由同一份最新源码重编并装机，设备端 `md5sum` 与发布包**逐字节一致**
  （Lite 从 vc51/1.17.2 直接跨到 vc52/1.17.3）。

### 五、已知限制（如实列出，未变）

- **语音输入在 Android 上不可用**：上游把 `android-arm64` 硬排除在本地语音白名单外，且底层是原生模块，与本项目"payload 不带原生模块"冲突 → 需要上游支持。
- **含 C 扩展的 Python 包**（numpy/pandas 等）装不了（无编译工具链）；纯 Python 包正常。
- **侧栏终端 / Office 预览**依赖被剥离的原生模块，不可用。
- 虚拟屏 **8998/8999 端口三变体共用**（正式版与 Lite 同时开虚拟屏只能二选一）；识图大图不缩放。
- **compat 的 GeckoView 接入尚有待测项**（见 §一 的"未完成的部分"）。

### 六、升级建议

- 从任何旧版本**直接装 v1.17.3**（同签名可覆盖，不丢配置）；Lite 共存版与 compat 各自独立安装。
- 升级后控制台若显示"未解压"，点一次「解压文件 / 重新解压」即可（versionCode 变了会走一次解压）。

## v1.17.2（正式版 + Lite 共存版 + 兼容版 · 2026-10-03）

> **修两个真机问题**：① 发截图 / `read_image` / `android_see` 等一切要走内容寻址附件存储的操作，
> 全量报 `EINVAL: invalid argument, fsync`，整条链路中断；② 展开侧边栏后**正文整片消失（纯白）**。
> versionCode **51**，内核仍 **DSH 0.2.0-rc.2**。
> 报告来源：用户设备反馈（fsync 那条附带了逐级复现证据与根因定位；侧边栏那条为现场截图）。

### 🐛 根因（三层，前两层不是 bug，第三层才是）

真机逐级测试的实际结果：

```
/data/user/0               open->EACCES   ← 已被既有补丁挡下
/data/user                 open->EACCES
/data                      open->EACCES
/                          open OK  sync->EINVAL   ← 真凶：裸奔的 sync 调用
```

1. **内核行为（非 bug）**：`fsync("/")` 返回 `EINVAL` 是 POSIX 允许的正常行为 —— 根目录是只读的，
   没有任何需要落盘的目录项。
2. **算法设计（可商榷，未改）**：`ensureDurableHome` 拿 `parse(home).root`（即 `/`）当目录持久化同步的边界；
   在 Android 沙盒下 App 永远无法越过 `/data/user/0` 向上 `fsync`。也就是说「保证到 `/` 都持久」
   在 Android 上原理上就不可达 —— 但目录同步本就是**尽力而为**，所以保留边界、只做容错。
3. **★ 移植补丁缺陷（真 bug）**：`dsh-attachment-local` 的 `syncDirectory()` 里，
   `open` 失败的 `catch` 已经处理了 `EACCES`/`EPERM`，**但紧随其后的 `handle.sync()` 完全没有 catch** ——
   于是 `sync("/")` 的 `EINVAL` 直接抛穿整条附件写入链。

### ✅ 修法

把 `EINVAL` / `ENOTSUP` / `EOPNOTSUPP` 与 `EACCES` / `EPERM` 同等对待（「该目录不支持持久化同步」→ 跳过）；
**但保留 `ENOSPC`（磁盘满）与 `EIO`（硬件 I/O 错误）的抛出**，不拿容错掩盖真实故障。

| 包 | 位置 | 性质 |
|---|---|---|
| `dsh-attachment-local` | `syncDirectory()` | **真 bug**（真机上正在炸的就是它） |
| `dsh-storage-json` | `fsyncDirectory()` | 同类加固（裸奔的目录 fsync） |
| `dsh-session-persistence-jsonl` | `syncDirectory()` + `syncDirPosix()` | 同类加固（同上） |

> **没有改的一处**：`dsh-fs-local` 的 `writeFileAtomic()` 里也有一个裸 `handle.sync()`，
> 但那是对**临时文件句柄**（`open(tempPath, "wx")`）的 fsync —— 文件 fsync 裸奔是**正确**的，
> 必须让 `ENOSPC`/`EIO` 照常抛出。**不要**把那处也加上容错。

### 🔧 配套改动（缺一不可）

- **`overlay-020` 固化**：`dsh-storage-json/lib/index.js` 成为 overlay-020 的**第 13 个补丁文件**；
  另两个包的文件同步更新。`deploy-patches-020.sh` 的文件清单、关键补丁断言、语法自检一并扩容。
- **App 白名单（四份 `MainActivity.java`）**：`FORCE_OVERWRITE_PREFIXES` 增加 `dsh-storage-json/`。
  内核版本号没变 → 覆盖安装走 `dshroot-fast` 同步，**只覆盖白名单**；不加这一行，
  这个补丁进包了也不会落到设备上（v1.11 / v1.15.1 / v1.15.2 都栽过这个坑）。

### 🖼️ 第二个修复：展开侧边栏后正文整片消失（纯白）

**现象**：手机上点左上角三条杠展开侧边栏后，侧边栏右边那一片是**纯白**，聊天内容完全不见。

**根因（我方移动端补丁的缺陷，非上游）**：`dsh-client-ui-layout/lib/client.js` 的浮层抽屉补丁
把 `sidebarCol` 这个 **grid item 自己**设成了 `position: fixed`。

```
网格：0px | 720px | 0px      （窄屏：侧栏与右栏都取 0，侧栏改浮层）
子元素：sidebarCol(fixed→脱离流) · centerCol · rightbarCol
```

grid item 一旦脱离流，后面的两个子元素就**自动前移一列**：

| | sidebarCol | centerCol（聊天） | rightbarCol |
|---|---|---|---|
| 修前（展开） | fixed 浮层 | 落到第 1 列 → **0px** ❌ | 落到第 2 列 → **720px** |
| 修后（展开） | 在流内占 0px | 第 2 列 → **720px** ✅ | 第 3 列 → **0px** ✅ |

于是聊天列宽度为 0 → 整片白，而那个空白右栏占满全屏。**折叠状态看起来正常**，所以只在「打开侧边栏」时才暴露。

**修法**：`sidebarCol` 保持在流内（占 0px 的第 1 列），改用**内层 div** 承担 fixed + 阴影 —— 网格自动放置就不会错位（真机实测：`center 0→720`，`right 720→0`）。

**真机复现与验证**（PLT120 / Android 15，用 Playwright 直连设备上正在跑的引擎，视口 720×1570）：

| 步骤 | 结果 |
|---|---|
| 折叠态基线 | `grid = 0px 720px 0px`，center=720 ✅ 正常 |
| 点三条杠展开 | center=**0**、right=**720** → **纯白复现** ❌ |
| DOM 里把三列显式钉住 | center=**720**、right=0 → 证实根因 ✅ |
| DOM 里换成内层 fixed 包装 | center=**720**、right=0，抽屉 280×1570 正常显示 → 采纳本方案 ✅ |

> `dsh-client-ui-layout/lib/client.js` **本来就在 `FORCE_OVERWRITE_PREFIXES` 白名单里**，无需额外改 App。

### 🧪 验证（本轮实际跑过的）

| 项 | 方法 | 结果 |
|---|---|---|
| **errno 矩阵 + 整链走位** | 从 **v1.17.1 出货 APK 的 payload**（修复前）与**修复后的内核树**各**逐字抽出**真实函数体跑，注入假 `open`/句柄 | **PASS=141 FAIL=0** |
| └ 关键 A/B | 同一段「逐级向上 fsync 到 `/`」走位：修复前在 `sync("/")` 抛 EINVAL（复现报告现象）；修复后通过 | ✅ |
| └ 不吞真实故障 | `ENOSPC` / `EIO` / `EPERM` 仍然抛出；句柄始终关闭；`win32` 早退未变 | ✅ |
| 图像回归（`sharp-shim` 单测） | `tmp-diag/v115/shim-test.mjs` | **PASS=24 FAIL=0** |
| 图像回归（真实 PNG 往返） | `tmp-diag/v115/regress-test.mjs` | 40 个 PNG 全部往返成功、0 失败；JPEG 无回归 |
| 引擎启动 | 用修复后的树 `--profile web`（`--expose-internals`） | 只打印一行 token URL，**零警告零 pending** |
| 会话可建 | `tmp-diag/v1200/rpc-check.mjs` | `{"ok":true,"sessionId":"session-…","agentPreset":"standard"}` |
| 配置树 | `--profile web --dump-config` | `not found` 命中 **0**；三个补丁包均在挂载列表 |
| 落补丁脚本 | 复跑 `deploy-patches-020.sh`（对现役树） | **幂等**（`dsh/package.json` md5 不变）；14 个文件✅ / 10 条关键断言✅ / 语法自检 12 项 0 FAIL |
| payload 红线 | `find dshroot -name '*.node' -o -name '*.so' -o -name '*.dll'` | **0**；树体积 **253M**（未变） |

### 已知边界

- **只覆盖 PNG 像素级校验**（非 PNG 仍原样透传）、`JPEG/WebP/GIF` 不缩小 —— 均为既有取舍，本轮未动。
- 两条**已被坏图写入历史**的旧会话仍会复现旧错误（本轮修的是「不再产生新的失败」，不改已落盘数据）。
- **语音输入在本项目上不可用**（用户再次反馈，本轮复核结论不变）：`dsh-experimental-speech-to-text-sensevoice/lib/index.js:200-207`
  是**上游硬编码的平台白名单**，只有 `darwin-arm64/x64`、`linux-arm64/x64`、`win32-x64`，
  **`android-arm64` 被排除**（报错原文即 `Local speech is unavailable for android-arm64`）；
  且底层 `sherpa-onnx-node` 是**原生模块**，与本项目「payload 不带原生模块」的红线直接冲突。
  该能力**不是我们能修的**，需上游支持 —— 归为上游需求，不在本版本内。

## v1.17.1（正式版 + Lite 共存版 + 兼容版 · 2026-10-01）

> 在 v1.17.0（内核 0.2.0-rc.2）基础上**删除自研定时任务功能**：0.2.0 内核自带了定时任务，
> 两套并存没有意义。versionCode **50**，内核仍 **DSH 0.2.0-rc.2**。

### 🗑️ 移除自研定时任务（让位给内核自带的）

- **为什么删**：0.2.0 内核新增了 `@deepseek-ai/dsh-schedule`（「主机级持久提醒」，
  支持 at / after / daily / weekly / cron / every，到点作为 follow-up 投递回**原会话**），
  配套还有 `ui-schedule` 任务页与 `time-context`。我们此前那套（`android_schedule` 工具 +
  AlarmManager + 到点自动拉起引擎执行）与它功能重叠，且能力更弱（没有 cron/每周、结果不回原会话）。
- **删了什么**（四份源码全部同步）：
  - 工具 `android_schedule`（`dsh-tool-shizuku`）
  - `AlarmReceiver.java` + `ScheduleExecutor.java`（整文件删除）
  - `MainActivity`：`/schedule` 路由、定时任务持久化、到点自动执行、以及**只服务于它的那套自研 DSH RPC**
    （`createSession` / `sendPrompt` / `rpcCall` / `escapeJson`）
  - `EngineService`：`scheduledTask` extra 处理
  - `AndroidManifest.xml`：`SCHEDULE_EXACT_ALARM` 权限 + `.AlarmReceiver` 声明
  - `build.sh`：javac 清单里的两个文件
  - UI 文案里提到「定时任务」的地方（权限页通知说明、插件页描述）
- **内核那套怎么用**：它是**可选 bundle**（`dsh-experimental-schedule-bundle`，含 schedule + ui-schedule +
  time-context），**默认不启用**（`profiles/web` 的 bundles 仍只有 `dsh-base` + `dsh-web-app`）。
  需要时在**控制台 → 插件**里启用该 bundle 即可，或让 AI 自己开。

### 📝 顺带订正

- 插件页描述与实际能力对齐：`tool-android` 原写「用量统计 / 悬浮窗 / 剪贴板 / 定时任务」，
  改为「用量统计 / 悬浮窗 / 装包 / 应用与设置 / 截图 / 输入」；`tool-shizuku` 补上「通知 / 剪贴板」。

### 已知限制（本轮实测确认，未变）

- **语音输入**：0.2.0 的本地语音（`dsh-experimental-voice-input-bundle` → SenseVoice）**在 Android 上不可用** ——
  上游的平台白名单只有 `darwin-arm64/x64`、`linux-arm64/x64`、`win32-x64`，`android-arm64` 被**硬排除**，
  报错原文即 `Local speech is unavailable for android-arm64`；且底层 `sherpa-onnx-node` 是**原生模块**，
  与本项目「payload 不带原生模块」的红线冲突。该能力**不是我们能修的**，需上游支持。
  同 bundle 里的**云端 STT**（`api-speech-to-text`）是纯 JS、理论可用，但需要外部语音服务凭据，本轮未启用。
- **老 WebView（Chromium ≤93）纯白**（issue #38）：本轮仍未修，已单独排期（要动构建链路的 esbuild target + polyfill）。

## v1.17.0（正式版 + Lite 共存版 + 兼容版 · 2026-10-01）

> **内核升级：DSH 0.1.7-rc.1 → 0.2.0-rc.2**（上游当前 latest），并修两个社区报告的缺陷 +
> 适配 0.2.0 变更过的 RPC 协议。versionCode **49**。

### ⬆️ 内核升级到 0.2.0-rc.2

- **做法**：沿用项目既有「旧法」——另起一棵树解析依赖闭包（530 包）后组装，不就地换包。
  新树 253 MB、`@deepseek-ai` 287 包 + 第三方 145 包、**原生模块 0**（红线守住）。
- **补丁面（12 个文件）**：8 个文件上游逐字节未变、直接沿用；4 个上游有改动，用三方合并重打
  （合并后与上游差异**恰好等于我们原本的改动量**，说明上游改动全保留）。
- **0.2.0 新增的兼容性闸门**：内核开始校验插件的 `peerDependencies`。我们 4 个自研插件原先写的是
  `@deepseek-ai/dsh-tools: ^0.1.0-rc.6`（semver 里 `^0.x` 只覆盖 `0.1.x`）→ 0.2.0 判定不兼容，
  **把 4 个插件静默禁用**（引擎照常启动，但 31 个安卓工具全部消失）。已改为 `>=0.1.0-rc.6`。
- **验证**（本地真实内核树）：`--profile web` **零警告、零 pending**；`session/create` 返回
  `{"ok":true,"value":{"sessionId":…,"agentPreset":"standard"}}` —— 即 `sandbox → ptc-runtime →
  workflow` 这条链在 0.2.0 上仍然通（正是 v1.15.1 那个 P0 的复检点）。

### 🐛 定时任务「发送提示词」在 0.2.0 上必然失败（RPC 协议变更）

- **根因**：0.2.0 的 RPC 线上形状与 0.1.x **完全不同**，四处都变了：
  ① endpoint 必须是**两段式** `a/b`（`/api/session/create`，旧的是 `/api/session.create`）；
  ② body 里的 `method` 必须与 endpoint 逐字一致；③ payload 必须**包一层 `args`**；
  ④ `args` 内字段要匹配内核的 descriptor（`session/create` 要 `request`，`session/prompt` 还要
  `requestId` + `mode` + `content`）。
  写错的报错分别是 `404 not found` / `method … does not match endpoint …` /
  `Remote payload must contain exactly one plain-object args field` / `args fields do not match the descriptor`。
- **影响面**：`ScheduleExecutor.rpc()` 用的是 0.1.x 形状 → 升级后**定时任务的「发送提示词」100% 404**。
- **修法**：按实测形状重写 `rpc()`（自动把 `session.create` 转成 `session/create`、包 `args`），
  并按 0.2.0 要求补 **`session/prompt` 的 `requestId` / `mode` / `content`** 字段。
- **顺带修掉一个历史欠账**：`/api/*` **一直需要浏览器鉴权 cookie**，而定时任务从来没带过
  （交接文档里登记过「大概率一直失败」）。现在会从引擎日志里取本端口的 token →
  `GET /?token=` 换 `dsh-auth-*` cookie（30 天）→ 缓存复用；401 时自动清缓存重取。

### 🐛 虚拟屏「闪一下就没」（issue #36）

- **现象**：点小鲸鱼面板的「虚拟屏」，屏幕闪出一块黑色窗口约 0.4 秒后自动关闭，反复多次都一样；
  社区在 Redmi（Android 14/16，HyperOS）、OPPO（Android 14）上均复现。
- **根因（社区取证 + 代码定位一致）**：该入口**只做「把已收起的预览窗叫回来」，从不发
  `/vscreen/create`**。而预览轮询每轮都会查 `/vscreen/status`，看到 `displayId < 0` 就调
  `hidePreviewWindow()` **自己把窗收掉** —— 于是「建窗 → 下一轮轮询发现没屏 → 自己 removeView」，
  正好是 0.4 秒闪退；没有虚拟屏的用户永远进不去。
- **修法**：入口语义改成幂等的「**确保虚拟屏可用**」：① 核心没跑就拉起（带上构建指纹校验）；
  ② 没有屏就自动发一次 `/vscreen/create`（默认竖屏 1008×1792）；③ 成功才显示预览窗；
  ④ **任何一步失败都如实提示原因**（以前是静默闪退，什么都看不到）。
  同时加守卫：**建屏进行中轮询不收窗**（否则新逻辑同样会闪）。
  全程在后台线程 —— 报告人日志里那条 `Slow Binder: IRemoteProcess.waitFor()` 1~8 秒就是
  同步等 Shizuku 拉进程，放主线程会 ANR。
- **顺带澄清**：这与 Android 15/16 的 MediaProjection 新限制**无关** —— 本 App 是 targetSdk 28，
  且从 v1.10 起虚拟屏走的就是「特权进程 + `DisplayManager.createVirtualDisplay` + ImageReader」，
  根本没有用 MediaProjection。

### 🐛 平板分屏拖动分隔条导致界面白闪、重放启动页（issue #37）

- **现象**：平板左右分屏时，每次拖动中间分隔条调整比例，DSH 这边白闪一次并重放启动页；
  **会话进度没有中断**（引擎没被杀），纯粹是界面重新加载了一遍。
- **根因**：`MainActivity` 的 `android:configChanges` 只有 `orientation|screenSize|keyboardHidden`，
  **缺 `screenLayout` 与 `smallestScreenSize`**。分屏/自由窗口拖分隔条时系统下发的正是
  `CONFIG_SCREEN_LAYOUT + CONFIG_SMALLEST_SCREEN_SIZE`；没声明就不归 App 处理 → 系统**销毁重建**
  Activity → 新建 WebView 重新 `loadUrl` + 启动页盖上来。真机 `dumpsys` 实证 `configChanges=0x4a3`，
  确实不含 `0x100`/`0x800`。
- **修法**：① `configChanges` 补 `smallestScreenSize|screenLayout`；② 新增
  `onConfigurationChanged()`，只重贴「不会自己更新」的状态栏/导航栏底色（WebView 是
  `MATCH_PARENT`，框架会按新尺寸自动重排，无需手动布局，更不需要重建）。
- **⚠️ 故意不加** `uiMode` / `density` / `fontScale` —— 跟随系统深浅色、显示大小、字体大小正是靠
  「重建 → `onCreate` 的 `setTheme()` 重新生效」，加进去反而会让主题不再跟随。

### 已知限制（未变）

- 无编译工具链，**含 C 扩展的 Python 包（numpy/pandas…）仍装不了**，纯 Python 包正常。
- PNG 有完整的纯 JS 编解码与损坏检测；**JPEG/WebP/GIF 仍是原样透传**（不缩小、不做像素级校验）。
- headless / sdk profile 仍未在真机上跑通。
- 虚拟屏 `8998/8999` 三变体共用：正式版与 Lite 同时开虚拟屏只能二选一。
- 老 WebView（Chromium ≤93）纯白问题（issue #38）**本轮未修**，已单独排期。

## v1.16.1（正式版 + Lite 共存版 + 兼容版 · 2026-09-26）

> 修 v1.16.0 上线后真机实测暴露的三个问题：**pip 不可用、npm 装出的 CLI 无法执行、npm 全局前缀不可写**。
> versionCode **48**，内核仍 **DSH 0.1.7-rc.1**。

### 🐛 pip 完全不可用（`No module named pip`）
- **现象**：`python3 -m pip --version` → `No module named pip`；
  `python3 -m ensurepip --upgrade` → `FileNotFoundError: .../ensurepip/_bundled/pip-26.1.2-py3-none-any.whl`；
  `python3 -m venv` 跟着失败（venv 内部也是靠 ensurepip 装 pip）。
- **根因**：Termux 把 pip 拆成独立包，`python` 这个包自带的 `ensurepip` **没有 `_bundled/` 目录**
  （只有 `__init__.py` / `__main__.py` / `_uninstall.py`）。`ensurepip --version` 仍会打印
  `pip 26.1.2`（那只是读硬编码版本号），极易误判。
- **修法**：① 补 `ensurepip/_bundled/pip-26.1.2-py3-none-any.whl`（让 ensurepip / venv 可用）；
  ② 把**同一版本** pip 预装进 `site-packages`（让 `python3 -m pip` 开箱可用）。两处同版本，不会冲突。
- **验证**：真机 `pip --version` → `26.1.2`；`pip install requests` → 装上并 `import` 成功；
  `python3 -m venv v` → 建成功且 venv 内 pip 可用。

### 🐛 npm 装出来的 CLI 直接执行报 ENOENT
- **现象**：`npx cowsay@1.6.0 hi` → `sh: .../.bin/cowsay: No such file or directory`；
  `node .../cowsay/cli.js hi` 却正常。
- **根因**：`.bin/*` 首行是 `#!/usr/bin/env node`，而 **Android 没有 `/usr/bin/env`**（只有 `/system/bin/env`），
  内核按**绝对路径**找解释器 → 直接 exec 必 ENOENT。与包本身、与安装过程**都无关**。
  npm 官方的 `bin-links/fix-bin.js` 在 Unix 上**只 chmod、不重写 shebang**（只处理 Windows CRLF）
  → 配置解决不了，必须改代码。
- **修法**：给内置 npm 的 `fix-bin.js` 打 **Android shebang 适配**：安装时自动把
  `#!/usr/bin/env` 改写为 `#!/system/bin/env`（node 由 PATH 解析，引擎已把 payload 目录放进 PATH）。
- **验证**：真机 `npm install cowsay` 后，`cowsay/cli.js` 首行变为 `#!/system/bin/env node`；
  `./node_modules/.bin/cowsay hi` 与经 PATH 调用**都正常输出**；`npx` 同样通过。

### 🐛 npm 默认全局前缀不可写
- **现象**：`npm install -g xxx` 失败（`npm config get prefix` = `<payload>/runtime`，不可写）。
- **根因**：npm 按 `dirname(dirname(process.execPath))` 推导前缀，而 execPath 在 payload 内；
  即使可写也不该放那里 —— **payload 会被升级覆盖**。
- **修法**：内置 npm 的 wrapper 把 `NPM_CONFIG_PREFIX` 指到 **`$HOME/.npm-global`**
  （App 私有目录，可写且跨版本升级保留）；同时把 `<HOME>/.npm-global/bin` 加进引擎 `PATH`，
  全局装的命令可直接调用。
- **验证**：真机 `npm config get prefix` → `/data/user/0/.../files/.npm-global`；
  `npm i -g cowsay` 后直接 `cowsay` 可执行。

## v1.16.0（正式版 + Lite 共存版 + 兼容版 · 2026-09-26）

> **payload 现在自带 Python 与 npm** —— 以前 AI 在手机上既没有 Python、也装不了 npm 包。
> versionCode **47**，内核仍 **DSH 0.1.7-rc.1**。

### ✨ 内置 Python 3.14.6
- **为何要做**：AI 经常需要跑脚本做数据处理、解析、统计，此前完全没有 python（只有 bash + node）。
- **做法**：沿用项目既有老路（rg / curl / git / pnpm 都这么来的）——
  从 Termux 仓库取 aarch64 deb 解包；依赖闭包 17 个包，其中 4 个（openssl / zlib / libffi /
  libsqlite3 等）我们**已有**，只新增 13 个 `.so` 及其 soname 实体名。
- **产出**：`bin/python3` + `bin/python`（wrapper）→ `payload/python/`（本体 + 标准库 + lib-dynload）。
  `bin/` 在引擎 PATH 上，AI 直接 `python3 xxx.py` 即可。
- **取舍**：不带 `include/` 与 `pkgconfig`（只有现场编译 C 扩展才需要）；
  **PYTHONHOME 不用设** —— python 按 argv0 自推 prefix（真机实测）。

### ✨ 内置 npm 11.20.0 / npx
- **为何要做**：payload **本来就有 node v26.4.0**（引擎就跑在它上面，`runtime/bin` 在 PATH 上，
  AI 本就能 `node xxx.js`），但 Termux 的 nodejs 包**不含 npm**（npm 是单列的另一个 deb），
  所以「装 node 包」这条链是断的。
- **产出**：`bin/npm` + `bin/npx`（wrapper）→ `payload/npm/`（npm 本体）。
- **取舍**：裁掉 `docs/`（2.4M）与 `man/`（466K）—— 纯文档，运行时用不到，16M → 13M。

### 📦 体积
APK **135.6MB → 151.1MB**（+15.5MB；Python 26M + npm 13M，APK 内为压缩存储）。

## v1.15.9（正式版 + Lite 共存版 + 兼容版 · 2026-09-26）

> 两件事：**插件挂载失败终于看得见** + **修 issue #33（每次开机配置被重置）**。
> versionCode **46**，内核仍 **DSH 0.1.7-rc.1**。

### 🐛 issue #33：每次开机配置被重置（报告人 @C4RP3N0CT3M）
- **现象**：引擎启动时改写配置，用户在 `dshhome/cordis.patch.yml` 上的改动**每次开机被擦掉**。
- **根因**：**App 期望的标记与配置文件里的标记不一致**：
  代码里是 `dsh-android-patch: v2`，而 `config/cordis.patch.yml` 首行是 `v3`。
  判定用 `content.contains("…: v2")` → **恒为 false** → 每次启动都判「配置不完整」→ 从 payload 重刷官方配置。
  成因：v1.15.1 为强制升级用户迁移（修 sandbox P0）把 yml 标记提到 `v3`，
  **但 App 侧那个常量没跟着改**，把「一次性迁移」变成了**永久循环**。
- **修法**：常量跟到 `v3`（四份源码同步），并在注释写明「今后改 yml 标记必须同步改这里」。
- **核验**：装机后每次启动都**不再**出现 `cordis.patch.yml missing or incomplete, restoring from payload.zip`。

### ✨ 插件挂载失败可见：`$DSH_HOME/logs/plugins.log`
- **问题**：插件装上了、引擎启动「零警告」，但插件功能就是不出现，日志一片干净。
- **根因**：cordis 的 logger 默认只 push 进**内存 buffer**（上限 1000 条），
  而 `dsh-app-boot` 注册的 exporter 把 warn/error 收进**局部变量**，**只在启动失败时**才随错误抛出 ——
  启动成功就直接丢弃。
- **修法**：在该 exporter 内顺手把 warn/error 追加写入 `$DSH_HOME/logs/plugins.log`
  （1MB 自动重开；写盘失败全部 try/catch，**诊断功能不得拖垮启动**；不新增任何依赖）。
- **收益**：插件缺依赖 / 挂载方式不对 / 插件间接口不兼容，从「隐形」变成「一眼可见」。

## v1.15.8（· 2026-09-26）

> 修两个「做好了却被上游机制吃掉」的问题。versionCode **45**。

### 🐛 `git: 'remote-https' is not a git command`
- **根因**：git 的远程助手**缺执行位**。payload.zip 里两类条目属性不同
  （`bin/pnpm` 带 Unix 属性位，而 `git/libexec/...` 是 MS-DOS 属性），
  解压后**权位完全由 App 的 `setExecutables()` 决定**，而清单里只列了 `bin/git`。
- **修法**：`setExecutables()` 补上 `git-remote-{https,http}`。
- **真机 A/B**：去掉执行位 → 逐字复现报错；`chmod +x` 后 → `git ls-remote` 返回 HEAD 哈希。

### 🐛 装完插件 → 重启引擎 → 插件消失
- **根因**：`dsh-plugin-manager` 把已装插件写进 profile 的 `package.json`
  （`dependencies` + `dsh.profile.bundles` 就是**插件注册表**），
  而该文件在 `DSHHOME_CONFIG_PATHS`（**整文件覆盖**）清单里 → 每次解压/刷新被打回 payload 模板。
- **修法**：两处覆盖路径（`extractPayload` / `refreshInternalConfig`）改成**合并** ——
  内置 bundle 跟着 APK 走，用户装的插件保留。

## v1.15.7 / v1.15.6（· 2026-09-25/26）

> 让 **ssh 形式的 git URL 自动改写成 https**（payload 没有 ssh 客户端，用户填
> `git+ssh://git@github.com/...` 必报 `cannot run ssh`）。
> v1.15.6 用「环境变量传 git 配置」的方案，**被内核的安全清洗干掉**：
> 变量名 `GIT_CONFIG_KEY_<n>` 含 `KEY` → 命中 `SENSITIVE_ENV_PATTERN = /KEY|PASSWORD|SECRET|TOKEN/i`
> → 被当凭据洗掉，报 `missing config key GIT_CONFIG_KEY_0`。
> v1.15.7 换成**写配置文件 + `GIT_CONFIG_GLOBAL`**（名字不含敏感词，能活过清洗），
> 并把用户自己的 `~/.gitconfig` include 进来。同时保留 `GIT_TERMINAL_PROMPT=0`（需要凭据时立即失败，不挂住等 tty）。

## v1.15.5（· 2026-09-25）

> 内置 **git 2.55.0**（约 3.9MB）+ **修证书坑**。versionCode **42**。

### ✨ 内置 git
- 从 Termux aarch64 deb 取；只带主程序 + 两个远程助手 + templates，
  **不带** `libexec/git-core/` 里那 146 个与主程序同尺寸的硬链接副本（照搬会撑到 536MB）。
  依赖只新增 `libiconv.so` + `libcharset.so`（其余 libcurl/openssl/pcre2/zlib 早已随 curl 带入）。

### 🐛 curl / git 全线证书报错
- **根因**：内置 `libcrypto` 的 `OPENSSLDIR` 编译时**写死指向 Termux**
  （`/data/data/com.termux/files/usr/etc/tls/cert.pem`），本机没装 Termux → OpenSSL 打不开
  **直接报错、不回退**（`curl: (77) error adding trust anchors from file`）。
- **修法**：启动时把系统 CA（`/system/etc/security/cacerts`，145 张）合成为 bundle，
  并设置 `SSL_CERT_FILE` / `CURL_CA_BUNDLE` / `GIT_SSL_CAINFO`
  —— **三个都要设**（实测只设 `SSL_CERT_FILE` 对 git 无效）。
- **附带**：支持用户自己装的证书（每次启动重拼 bundle）。

## v1.15.4（· 2026-09-25）

> 修「工作区里 .md 文件只有图标没有名字」。versionCode **41**。

- **现象**：文件列表里 `.md` 行只显示类型徽标，文件名不见（其它扩展名正常）。
- **根因**：**我们自己的 CSS bug**。`mobile.css` 一条竖屏规则用 `[class*="_markdown_"]`
  想管正文宽度，却**误命中文件类型图标的 SVG**（类名恰好是 `_markdown_1wejo_28`），
  把 16px 图标撑成整行宽（实测 324px），同行文件名被挤成 **0 宽**。
  （文件名本身完好，磁盘上是正常中文 —— 不是编码问题。）
- **修法**：加一条**只命中 `svg` 本身**的还原规则（把尺寸还给 SVG 自身的 width/height 属性）。

## v1.15.3（· 2026-09-25）

> 修「添加插件」装不了任何插件。versionCode **40**。

- **现象**：三种输入（本地目录 / 包名 / GitHub 地址）**全部**失败，只有一行 `退出码 127 / 无输出`。
- **根因**：payload 里**从来没有 pnpm**（`bin/` 只有 bash，`runtime/bin/` 只有 node/rg/curl），
  而 `dsh-plugin-manager` 全程 `pnpm add` → 127。
- **修法**：内置 pnpm 10.18.3 的纯 JS bundle（**7.8MB / 5 文件**；砍掉 `dist/node_modules` 9.2MB、
  win 的 `fastlist.exe`、darwin/win32 的 `reflink.*.node`）+ `bin/pnpm` wrapper +
  加进 `setExecutables`（解压不保留执行位，不加就 127）。

## v1.15.2（正式版 + Lite 共存版 + 兼容版 · 2026-09-24）

> 修三处**只在真机上发作**的缺陷（PC / 静态验证都看不出来），来源是一份外部 AI 的
> 全工具真机测试报告，逐条核实后确认并修复。versionCode **39**，内核仍 **DSH 0.1.7-rc.1**。

### 🐛 `write` 工具无法新建文件（写已有文件正常）
- **现象**：新建文件报 `EACCES: permission denied, link .../xxx.tmpdir/xxx.tmp -> xxx`；
  工作区目录与 `/sdcard` 都失败，**覆盖**已有文件却成功。
- **根因**：`dsh-fs-local` 的新建路径用硬链接发布（`link()`）保证“不覆盖”，而 Android
  在 App 私有目录（f2fs + SELinux）与 FUSE 外部存储上**直接拒绝 `link()`**，且失败后没有回退。
  （本项目 v1.6.1 曾修过同一个包的另一处 `link()`，升级 0.1.5 时这处漏移植了。）
- **修法**：`link()` 因权限/不支持类错误码失败时，**先复查目标不存在**再退化为同目录 `rename()`；
  目标已存在仍抛 `FS_NOT_OBSERVED`（保持“未读取不得覆盖”语义），`EEXIST` 等其它码仍走原路径。
- **验证**：用真实出货代码 A/B（注入“拒绝 link”的文件系统）：修复前逐字复现报错，
  修复后新建成功、覆盖仍被拒、`EEXIST`/`ENOSPC` 语义不变，10/10 断言通过。

### 🐛 `workflow` 工具不可用（后台 worker 起不来）
- **现象**：`workflow` 启动即失败：
  `worker-exit: Node process exited before completing (1): CANNOT LINK EXECUTABLE ".../runtime/bin/node": library "libz.so.1" not found`。
  bash 里 `node -e` 正常 —— 只有 worker 挂了。
- **根因**：`dsh-ptc-runtime-node` 给 worker **故意的清空环境变量**（内核契约为“worker 的
  `process.env` 从空开始”），但 node 会**丢弃值为 `undefined` 的键**，而 Android 内置 node 的
  动态库（libz/libcrypto/libicu…）全靠 `LD_LIBRARY_PATH` 提供 → worker 直接链接失败。
- **修法**：仅在 Android 上把 `LD_LIBRARY_PATH` 与 `OPENSSL_CONF`（Termux 共存所需）按需补回，
  **其余环境变量仍保持清空**，内核契约不被放开。
- **验证**：从真实源码逐字抽取这两段逻辑 + 真·spawn 子进程确认继承，8/8 断言通过。

### 🐛 图片层失败被误报成「网络传输失败」并白等 5 次重试
- **现象**：附件解码/校验失败时报 `DeepSeek Messages transport failed`（TRANSPORT），
  看起来像网络问题；且 `TRANSPORT` 在默认可重试码里 → 一条消息白白退避重试 5 次
  （实测约 15 秒），而失败发生在 `fetch()` 之前，重试注定无效。
- **根因**：`dsh-llm-deepseek` 把所有非 `LlmError` 的异常统一包成 `TRANSPORT`，附件错误
  （`AttachmentError`）因此被贴上网络标签，`cause` 也不落盘，事后查不出真因。
- **修法**：附件层错误如实归类为非可重试的 `INVALID_REQUEST`，并把真实原因写进 message；
  其它错误仍是 `TRANSPORT`（真网络抖动照旧重试），措辞也补上原因。
- **验证**：从真实源码逐字抽取分类分支 + 注入真实 `AttachmentError`/网络错误对象，10/10 断言通过。

### 🐛 `android_touch_status` 只回「操作成功。」（`held[]` 被丢掉）
- 该工具返回了手指编号/坐标/按住时长，schema 也声明了，但通用渲染只输出“操作成功。”，
  而“问一下现在按着什么”正是它的全部用途。现改为专用渲染，逐项回显手指、像素/分数坐标、
  已按住毫秒数与超时上限。

### 📝 `android_type` 的描述按真机实测改正
- 原文写“WebView/网页输入框请用 `paste:true`”，而真机实测 `paste:true` 也常只落到
  输入法候选栏、不提交。现改为如实说明：WebView/contenteditable 无障碍输入不可靠
  （setText 不改前端；paste 只进候选栏），应改用特权版 `android_input`（先 tap 聚焦、
  确认键盘弹出，再输入）—— 这条路已验证可用。

---

## v1.15.1（正式版 + Lite 共存版 + 兼容版 · 2026-09-24）

> v1.15.0 上了真机之后暴露的回归修复。versionCode **38**，内核 **DSH 0.1.7-rc.1**。
> ⚠️ **强烈建议从 v1.15.0 升级到本版**：v1.15.0 上所有 agent preset 会话都建不起来。

### 🐛 【P0】所有会话都建不起来（v1.15.0 引入）
- **现象**：装 v1.15.0 后发消息、恢复会话全部失败，报
  `resume failed for session "…": workflow-ptc (@deepseek-ai/dsh-workflow-ptc): waiting for
  ptcRuntime / tool-workflow (@deepseek-ai/dsh-tool-workflow): waiting for workflowEngine`。
- **根因**：`cordis.patch.yml` 沿用了旧版本的 `- id: sandbox / disabled: true`。而 0.1.7 起
  `dsh-ptc-runtime-node` 把 `sandbox` 列为注入依赖 → 一禁用，`ptc-runtime` 永久 pending →
  `workflow-ptc` 拿不到 `ptcRuntime` → `workflowEngine` 缺失 → **standard / ptc / cordis
  三套 preset 的会话 create/resume 全部报错**（引擎本身能起、网页能开，所以静态验证看不出来）。
- **为什么旧版本禁它**：担心 `dsh-sandbox-local` 需要 koffi 原生模块。**实测该判断不成立**：
  它只通过 `@deepseek-ai/node-addon-system` 的 landlock-run 解析平台包（缺失时 probe 判为
  unusable），加载路径上没有任何原生 import，在“树内 0 个 `.node`”的环境里 import 成功。
  真正的隔离只在 `confine()` 被调用时 fail-closed，而默认 preset 是 `danger-full-access`。
- **修法**：恢复 `sandbox` 启用（只保留 `bash-sandbox` / `pwsh-sandbox` 禁用）。
  bash 不受影响 —— `dsh-bash-local` 只注入 `subprocess`，从不调用 `ctx.sandbox`。
- **验证**：本地 A/B 对照（禁用 → 复现同样报错；启用 → `session/create` 返回
  `{ok:true, agentPreset:"standard"}`，启动日志 0 pending）；真机装上后引擎启动日志干净、
  发消息正常。

### 🐛 三条杠侧边栏消失（0.1.7 升级漏打的补丁）
- 窄屏下左上角的三条杠按钮、浮层抽屉、遮罩全部不见了 —— 因为 0.1.7 升级时
  `dsh-client-ui-layout` 的移动端补丁**没有重打**（上一轮误判它是“空补丁”）。
- 现按 0.1.7 上游结构重打 4 处：窄屏侧栏不占列宽（`gridTemplateColumns` 置 0）、
  展开时以浮层抽屉覆盖、左上角三条杠按钮、点击即收的透明遮罩；同时给 DragHandle 加 `!narrow`
  （窄屏是抽屉，没有可拖的分栏）。

### 🐛 控制台找不到「清空日志」
- **根因**：日志页（`consolePage == 3`）原本**没有任何入口能进** —— `cNavRow` 只接了权限(1)/插件(2)，
  于是渲染日志页的 `renderConsoleLog()`（含上一版新加的「清空日志」）成了不可达的死代码。
- **修法**：① 主页面「日志」行整行可点进入日志页（并补 `›` 提示）；② 该行直接加一个「清空」按钮，
  主页面一键直达。清空逻辑仍是截断（`setLength(0)`）而非删除，不会打断运行中的引擎。

### 🐛 菜单被压成「一两个字」（属性选择器误伤）
- **现象**：会话行的「归档/置顶」菜单、聊天区的工具气泡菜单显示成 `置 / 重 / 亻 / 収`，面板也歪了。
- **根因**：`mobile.css` 上一版把选择器改成 `[class*="_名字_"]`（为避免哈希变化失效），
  但只核对了“名字还在不在”，**没核对这个名字在 0.1.7 里属于哪个组件**。
  实测 0.1.7 里名字恰好叫 `item` 的组件**只有菜单项**（模块 1t7on，同模块 root/list/submenu/label/separator…），
  而我们的规则把它强制成 `width:48px; height:48px` → 文字被裁掉。
  `_label_` / `_separator_` / `_itemLabel_` 同理；`_rail_` / `_thumbnail_` / `_gallery_` / `_illustration_` 在 0.1.7 已无同名组件（死规则）。
- **修法**：删掉这 6 组会误伤的规则；保留的（`_wrap_`/`_input_`/`_answer_`/`_markdown_`/`_content_`/`_block_`/
  `_output_`/`_command_`/`_card_`/`_button_`/`_line_`）都是**方向安全**的（只限制宽度/字号，不强制尺寸）。

### 🐛 图片：损坏图能穿到上传（会话被永久毒死）+ 合法 PNG 发不出去（报 TRANSPORT）
- **病灶**：Android 用的纯 JS `sharp-shim.js` 过去只解析文件头，`resize`/`png()`/`jpeg()` 全是空操作，
  **返回原始字节却按请求格式标注**。同一处谎言分两个分支发作：
  · 目标尺寸 ≥ 源尺寸时走直通，跳过 `verifyRequestImage()` → 坏图原样上传 → provider 400，
    且图已进会话历史，**之后每次请求都复现**；
  · 目标尺寸 < 源尺寸时进重编码，断言发现“声明 jpeg / 实为 png” → 抛 `AttachmentError`，
    又被适配器包成 `TRANSPORT`（原始原因丢失）——**只对“需要缩放的非 JPEG 图”发作**（PNG/WebP/GIF）。
- **修法（四处）**：
  1. `sharp-shim.js` **重写**：新增**纯 JS 的 PNG 编解码**（CRC 校验 + inflate + 反滤波；
     位深 1/2/4/8/16、颜色类型 0/2/3/4/6、隔行 0/1；输出 8 位 sRGB）→ `raw().toBuffer()` **真的解码**
     （这是 `detectImage()` 唯一那道完整性防线）、`resize()` 对 PNG **真的生效**（顺带修了“识图大图不缩放”）。
  2. `metadataOf()` 返回**真实 `hasAlpha`**（PNG 看 IHDR 颜色类型 + tRNS）。
  3. `encode()` 不再硬编码 mediaType，改以**输出字节的真实格式**声明 → “声明 == 字节”永真。
  4. `readRequestImageFile()` 的**快路径也校验**（删掉 `data === attachment.data` 就跳过断言的优化）。
- **边界（已知取舍）**：JPEG/WebP/GIF 仍**原样透传、不缩小、不做像素级完整性校验**
  （纯 JS 无法重编码，且 `raw().toBuffer()` 对它们**必须返回字节而不能抛错** ——
  上游对所有格式都走这道校验，抛错会把全部 JPEG 一起拒掉）。它们会**如实声明真实格式**，不再被 provider 拒收。
- **验证**：替身单测 24 项全过；坏图穿管实验（修复前能穿 / 修复后被拒）；
  用真机拉回的真实截图（1008×1792）端到端跑通；35 个真实 PNG 解码→缩放→再编码往返全过；JPEG 无回归。

### 🐛 控制台弹窗风格不统一（安全模式 / 清空日志）
- 「安全模式启动」「退出安全模式」「清空日志」「从备份导入还原」四处仍是系统 `AlertDialog`，
  会多出一层主题面板外框，与页面其它弹窗不是一套视觉。
- 现全部改用 v1.14.0 已做好的自绘浮层 `conDialog(...)`：圆角卡片、跟随深浅色、同套字体/按钮、点空白取消。

---

## v1.15.0（正式版 + Lite 共存版 + 兼容版 · 2026-09-24）

> 内核升级 **DSH 0.1.7-rc.1**（原 0.1.5-rc.1）。versionCode **37**。
> 详见 `交接文档-内核017升级与v1.15.md`。**⚠️ 本版有一处 P0（见上），请直接用 v1.15.1。**

- 内核 0.1.7-rc.1；payload 补丁面重做（7 个文件：flock 空锁回退、
  `node-addon-require-builtin` 的 JS 回退、bash-local `sandboxMode`、fs-search 的 Android rg 回退、
  attachment-local、session-persistence-jsonl）；移动端 `mobile.css` 改写为属性选择器
  （Vite 哈希类名随前端构建变化，原先 20 个选择器在 0.1.7 上 0 命中）。
- 新功能：控制台「安全模式启动 / 退出」与「导出全部数据 / 从备份导入还原」。

---

## v1.14.0（正式版 + Lite 共存版 + 兼容版 · 2026-09-18）

> versionCode **36**，内核仍为 DSH 0.1.5-rc.1。
> 详见 `交接文档-v1.14.0.md`。

- 修复覆盖安装丢模型/供应商配置（`settings.yaml` / `.credentials.yaml` 移出强制覆盖清单）；
  小鲸鱼跑出屏幕（布局落定后再贴边）；**升级后「每次都要重新解压」的真因**
  （`dshKernelChanged` 字符串比对恒为真 → 快速同步从未生效）；`dshroot-add` 清理过期插件包空转。

---

## v1.13.6（正式版 + Lite 共存版 + 兼容版 · 2026-09-15）

> 接 v1.13.5：把「**升级用户**」那条路径也覆盖到 —— dex 收权在“文件已存在直接返回”分支也要做。
> versionCode **33**，内核仍为 DSH 0.1.5-rc.1。

### 🐛 `extractRishDex()` 的“已存在”分支没收权（升级用户中招）
- v1.13.5 只在**写出后**给 `files/rish/rish_shizuku.dex` 收权，而升级用户走的是
  `if (dex.exists() && dex.length() > 0) return dex;` —— 旧版留下的 0666 副本不会被修。
- 现该分支也调用 `secureDexPermissions(dex)`；加上解压收尾的 `secureDexFiles(payload)`（每次启动无条件跑），
  「新装 / 覆盖升级 / App 自提」**三条路径全部覆盖**（本次只改 App Java，未动插件/payload/内核）。
- 这是用户追问“不覆盖旧文件真的可以吗”逼出来的一处漏洞，已修。

---

## v1.13.5（正式版 + Lite 共存版 + 兼容版 · 2026-09-15）

> `payload/rish/rish_shizuku.dex` 权限是 0666 → Android 14+ 的 ART 拒绝加载可写 dex
> （进程直接 SIGABRT / exit 134，终端上只有一句 “Aborted”）—— 修。
> versionCode **32**，内核仍为 DSH 0.1.5-rc.1。

### 🐛 payload 里的 rish dex 是 0666，导致 rish 调用静默崩溃
- **现象**（用户/AI 提交的报告，已逐条核实）：任何指向 payload 副本的 rish 调用直接崩溃，
  `exit=134`（SIGABRT），终端只看到 `Aborted`；真因只在 logcat：
  `java.lang.SecurityException: Writable dex file '<path>' is not allowed`。
  同一文件两份权限不一致：`files/payload/rish/rish_shizuku.dex` 是 `-rw-rw-rw-` ❌，
  `files/rish/rish_shizuku.dex`（`$SHIZUKU_DEX` 指向的那份）是 `-r--r--r--` ✅ → 主流程不受影响。
- **核实结果**：
  - `assets/payload.zip` 的 **28604 个条目 unix 权限全部为 0**（create_system=MS-DOS，external_attr=0），
    即 **权限不是打包带进去的，而是解压时决定的**（这一点报告说得对）；
  - 解压写入用 `FileOutputStream` 创建文件（本机 umask 下即 rw-rw-rw-）；且 `prepareTarget()` 里的
    `setWritable(true, false)` 会把 **group/other 的写位也加上**（0444 → 0666）——
    这就是“`chmod 444` 后一更新就复发”的机制。
- **修法**（`MainActivity.java` 四处，四份同步，只改 App Java）：
  1. 解压写入循环：`name.endsWith(".dex")` → `secureDexPermissions(target)`（`chmod 0444`）；
  2. 解压收尾：`secureDexFiles(payload)` 兜底把 `rish/rish_shizuku.dex`、`vscreen/vscreen_shizuku.dex`
     收成 0444（覆盖升级时旧文件不会被重写，扫不到就白搭）；
  3. `extractRishDex()`：**App 自己那份** dex 写出后立即收权（插件 begin 前也存在窗口期）；
  4. `prepareTarget()`：`setWritable(true, false)` → `setWritable(true, true)`（不再把写位扩散到 group/other）。
- ⚠️ **本次未在真机复验**（做这轮时用户已关无线调试）。验收方式：
  ```bash
  adb shell ls -l /data/user/0/com.deepseek.harness/files/payload/rish/rish_shizuku.dex
  # 期望 -r--r--r--（旧版是 -rw-rw-rw-）
  ```
  再用报告里的复现命令跑一次，应当不再 `Aborted`、正常输出。

---

## v1.13.4（正式版 + Lite 共存版 + 兼容版 · 2026-09-15）

> App 侧 JSON 取字段改成**认识转义** —— 修 `shizuku_shell` 传“带引号/换行命令”被截断的隐蔽 bug。
> versionCode **31**，内核仍为 DSH 0.1.5-rc.1。

### 🐛 `shizuku_shell` 传带引号/换行的命令会被截断（静默执行错的东西）
- **根因**：`MainActivity.jsonField()` 是朴素实现（“找 `"key"` → 找 `:` → 取下一个 `"` 到再下一个 `"`”），
  **不认 `\"` `\\` `\n` 等转义**；而插件是用 `JSON.stringify()` 发的正常 JSON，命令里的 `"` 会被写成 `\"` → 在那个引号处提前结束。
- **真机可复现的例子**（用同一段算法跑出来的）：
  ```
  插件发： {"command":"pm install -r \"/sdcard/Download/my app.apk\"", ...}
  旧实现解析出： "pm install -r \"          ← 断在转义引号处，路径全丢，命令照跑
  新实现解析出： "pm install -r \"/sdcard/Download/my app.apk\""
  ```
  多行命令同理：`{"command":"id\necho hi"}` 旧实现得到字面 `id\necho hi`（`\n` 没还原成换行）。
- **修法**：`jsonField()` 改为逐字符扫描、处理 `\" \\ \/ \n \r \t \b \f \uXXXX` 的标准转义（约 25 行，无新依赖）。
  同一个方法也被 `/schedule`、`/setting`、`/clipboard`、`/overlay`、`/usage` 使用 → 那几条一并变正确。
- **验证（本地单测）**：`tmp-diag/json-test/`（`JsonFieldTest.java` 的方法体由 awk **从源码逐字抽取**，避免手抄走样）
  11 个用例全过 `PASS=11 FAIL=0`：普通值回归、转义引号、换行、反斜杠、`\uXXXX`、值含键名、数字字段（与旧行为一致）、
  缺字段、空串、`sh -c "…"`、转义斜杠路径。
- 说明：本轮**只改 App Java**，未动插件/payload/内核 → 引擎内特权通道行为不变（v1.13.2 已端到端验证）。

---

## v1.13.3（正式版 + Lite 共存版 + 兼容版 · 2026-09-15）

> 控制台「管理 Shizuku」弹不出授权框 —— 修。versionCode **30**，内核仍为 DSH 0.1.5-rc.1。

### 🐛 控制台点「管理」（Shizuku 行）不弹授权框，而引擎里 AI 调 shizuku 却会弹
- **真机现象（用户回报）**：没有给本应用授权 Shizuku 时，引擎里让 AI 调 shizuku → **能弹出** Shizuku 授权框；
  但在控制台权限页点 Shizuku 行的「管理」→ **什么都不弹**。
- **根因**：`conPermAction("shizuku")` 里原来只调了 `probeShizuku()`（纯探测），**从未发出过真实请求**，
  自然不会触发 Shizuku 的授权框；而引擎里那条路会 spawn `rish`（发 `REQUEST_BINDER` 广播），
  Shizuku 应用收到**真实请求**才弹框。
- **修法**：
  1. Shizuku 行改走统一入口 `showShizukuDialog()`（实时探测 → 未授权则请求 → 仍未授权再给手动引导）；
  2. 新增 `triggerShizukuPrompt()`：在 `Shizuku.requestPermission()` 之外，**补两条与引擎同款的真实触发**
     —— ① `Shizuku.getBinder()`（client provider 路径）② App 自己 spawn 一个 `rish`（同 dex、同 env 清理、
     同广播）；真机实测 `requestPermission()` 在本机（Shizuku 13.6.0 + ColorOS 15）不弹框；
  3. 3 秒后回探刷新（授权后界面立刻变），12 秒仍未授权 → 弹「需手动授权」引导框（带「打开 Shizuku」按钮）。

---

## v1.13.2（正式版 + Lite 共存版 + 兼容版 · 2026-09-15）

> 接 v1.13.1：真机端到端实测又抓出并修掉 1 个**我自己引入**的 bug（工具输出 schema 非法）。
> versionCode **29**。内核仍为 DSH 0.1.5-rc.1。
> ⚠️ **v1.13.1（vc28）只用于调试、不要发布**——它的 `shizuku_shell` 结果会被判非法输出。

### 🐛 `shizuku_shell` 返回“结果 schema 不匹配”（v1.13.1 引入）
- **现象（真机、App 内 AI 原话）**：`id output is not obtainable through shizuku_shell right now because of
  this app-side schema mismatch (a bug in the tool's result schema versus what it returns)`。
- **根因**：`appShellCmd()` 的返回值里带了内部字段 `transport`，而 `shizuku_shell` 的输出 schema 是
  `additionalProperties:false`，DSH 校验不通过 → 整个工具结果作废（App 通道其实**已经执行并返回了**）。
- **修法**：`privCmd()` 返回前 `delete r.transport`（该字段只在插件内部作信号用）。
- 教训（与本项目已有的两条老坑同源）：**输出 schema 与实现必须同步**；`additionalProperties:false` 下
  多一个字段 = 结果作废（v1.6、v1.12 都踩过同类）。

---

## v1.13.1（正式版 + Lite 共存版 + 兼容版 · 2026-09-15）

> **Shizuku 特权通道改走 App 进程（根治“Request timeout”）**。versionCode **28**，内核仍为 DSH 0.1.5-rc.1。

### 🐛 Shizuku 工具一直“Request timeout” —— 真因与根治
- **真因（真机日志实锤）**：引擎内的 `rish` 子进程（`app_process … ShizukuShellLoader`，以正式版 uid 运行）
  调 Shizuku 时，Shizuku **服务端需要回头找 Shizuku 应用本体校验“这个包有没有被授权”**；
  而 ColorOS 会冻结/查杀 Shizuku 应用：
  ```
  OPM: handleAppExit … package=moe.shizuku.privileged.api reason=9 (EXCESSIVE RESOURCE USAGE)
       subreason=7 (EXCESSIVE CPU USAGE) … description=excessive binder traffic during cached state
  OplusHansManager: uid=10361 … F exit(), F stay=144 … unfreeze … reason: UidGone
  NativeFreezeManager: freezeForAppSwitchScene … mFgAppPkgname moe.shizuku.privileged.api
  ```
  应用一被冻结/查杀，那一跳就阻塞 → Shizuku 客户端库报
  `Request timeout. The connection between the current app (…) and Shizuku app may be blocked by your system…`
- **为什么以前查不出来**：`adb`（uid 2000 = Shizuku server 自己的 uid）**天然免检**，
  连把 `RISH_APPLICATION_ID` 填成不存在的包名都能跑通 —— 所以“从 adb 测 rish”永远看不到这个故障；
  而 App 进程内的 Shizuku API 通道（`Shizuku.getBinder()` + `IShizukuService.newProcess`，虚拟屏核心就是它拉起的）**实测一直正常**。
- **根治**：新增 App 本地路由 **`POST 127.0.0.1:<notifyPort>/shell`**（`MainActivity`），
  在 **App 进程内**用 Shizuku API 以 shell 身份执行命令并回收 stdout/stderr/退出码（带超时终止）；
  插件 `dsh-tool-shizuku` 的 `shizuku_shell` 改为**优先走这条通道**，`rish` 仅作旧 APK 兜底。
- **安全**：`/shell` 需要 **`APP_LOCAL_TOKEN`**（App 开机生成 32 位随机串、存 `dsh_prefs`、经 env 只交给本应用引擎），
  避免设备上任意应用通过 127.0.0.1 调用拿到 shell 权限。
- **`shizuku_status` 说真话**：两条通道都实跑探针，分别回报 `shizuku(App 进程 / Shizuku API)` / `shizuku(rish 兜底)`，失败时把两边原因都带出来。
- **环境侧（用户侧）**：Shizuku 应用需在 ColorOS 里允许后台活动（否则还会被厂商冻结）；
  本次已用 `cmd deviceidle whitelist +moe.shizuku.privileged.api` 把它加入电池优化白名单。

---

## v1.13（正式版 + Lite 共存版 + 兼容版 · 2026-09-14）

> **控制台/引擎判定大修**（12 项）+ **Shizuku 门卫修复** + **老 WebView `Iterator` 崩溃修复** + 界面/分享打磨。
> versionCode **27**。内核仍为 DSH 0.1.5-rc.1（随 v1.11 升级，本版未动）。

### 🔧 控制台与引擎状态（真机逐项实测）
- **关插件把 `cordis.patch.yml` 写坏 → 引擎启动即崩（致命）**：旧实现删掉 `- id:` 整行再把条目搬到文件顶部 →
  悬空 `name:` 造成 `duplicated mapping key`；且搬到顶部也不生效（patch 按顺序生效，须在 `- insert:` 之后）。
  现改为**原地**增删 `disabled:` + **结构自愈**（起引擎前/启动自检时自动修复）。
- **「停止」停不掉**：新增 `engineStartAborted` / `engineStoppedByUser`（打断在飞的等待 + 看门狗不再自动拉起）。
- **引擎在跑却显示“未启动”**：探测原本在主线程做网络 IO → `NetworkOnMainThreadException` 被吞；
  现探测全部移到后台线程并缓存（`conProbeEngineNow`），点击启动也先后台真探一次。
- **启动中界面“一闪一闪”+ 按钮提前点亮、点进去没反应**：真机 node 就绪需 17~43 秒，
  旧判定把“进程活着”当“已就绪”；现**只认真实端口探测**，未就绪期间显示「启动中…」并**禁用**入口。
- **重复拉起两个 node（抢 3080，通知端口 EADDRINUSE）**：`launchEngine` 增加“已有 node 存活”“端口已 listen”
  两道防线，只等待不再 spawn；`startNotifyServer` 改为幂等。
- **黑鲸鱼悬浮窗 / 常驻通知一直显示“引擎未运行”**：探测只认首页 HTML 的 `<title>`；
  现与 `isDshEngine` 对齐（`303/302 = token 有效`、`401 + dsh web authentication required = 引擎在跑`）。
- **定时任务**：`engineReady()` 同上修复；`enginePort()` 三版原**都硬编码 3080**（Lite 的定时任务会打到正式版引擎）→
  改为按包名派生（3080/3082/3084）。

### 🐛 Shizuku 门卫不认（正式版引擎自称 beta）
- `MainActivity.spawnNode()` 曾**硬编码** `SHIZUKU_APP_ID="com.deepseek.harness.beta"`，而三版共用同一份源码 →
  正式版/兼容版也在自称 beta，`rish` 拿它去 Shizuku 要授权时包名/uid 对不上 → 授权被拒。
- 现改为 `getPackageName()`（与 `ScheduleExecutor` 一致）并写回 `dsh_prefs:shizuku_app_id`。

### 🌐 老 WebView：`Failed to load plugins`（`Iterator is not defined`）
- 官方插件 `@deepseek-ai/dsh-client-ui-sidebar-documentpreview` 顶层直接读 `Iterator.prototype.join`
  （ES2025 Iterator Helpers，WebView 122+ 才有）→ 老设备 `ReferenceError` → 插件 import 失败 → 前端白页。
- **实测发现连现代 Chromium 都还没实现 `Iterator.prototype.join`**，所以补丁对所有设备都必要。
- 修法：Iterator polyfill 注入 `mobile-patch/mobile.js`（body 末尾普通脚本，早于所有 module，三版通吃）；
  兼容版另并入 `legacy-patch/polyfill.js`。

### 🎨 界面与分享
- **退出弹窗“外面还套了一层小白边/小黑边”**：系统对话框面板的圆角/描边露在直角色块外；
  现将窗口背景置为**全透明**、卡片自绘圆角。
- **「分享」日志改为文件形式**：新增最小只读 `LogShareProvider`（本项目无 androidx，且 targetSdk 28 不允许直传 `file://`），
  把 `dsh-web.log`/`startup-diag.txt` 拷到 `cache/share` 后以 `content://` + 读权限授权分享（多文件走 `ACTION_SEND_MULTIPLE`）。
- **无障碍按文字/坐标点击点不到按钮**（AI 操作手机的基础能力）：新增 `closestClickable()`（向上找可点击祖先，
  带面积护栏）；`findNodeByText` 改为择优匹配；`findNodeByPoint` 改为最深可点击节点。

### 🔧 验证
- 用**从 MainActivity.java 原文抽取**的同一份方法做单测（`tmp-diag/patch-test/`）：
  自愈→幂等、关/开插件、连点 5 轮不增生；产出文件用**内核自带的 yaml 解析器**逐个验证可解析。
- Iterator polyfill：在真实浏览器里模拟“无 Iterator 的老 WebView”，验证插件原句不再抛错、
  各类迭代器 `join` 行为与规范一致；并确认不会覆盖原生实现。
- 真机（PLT120 / Android 15）：逐秒采样验证 —— 启动过程不再闪烁、按钮不再提前点亮、
  node 始终只有 1 个；无障碍 `tap?text=启动引擎` 返回 `method="node-text"`（修复前 found:false / gesture）。

---

## v1.12（正式版 + Lite 共存版 + 兼容版 · 2026-09-13/14）

> **冷启动先进原生控制台**（不进 DSH 网页）：解压/启动分两步、权限八项检测、插件开关、日志查看导出。
> versionCode **26**。**只改 App 外壳，未动 DSH 内核与网页**。

- **控制台四页**：① 解压/启动（拆成两步，无“第 1/2 步”标签）② 权限（八项真实检测，点击跳系统页）
  ③ 插件开关（读写 `cordis.patch.yml` 的 `disabled`）④ 日志（查看/导出/分享）；主题跟随系统深浅色。
- **修：引擎在跑但控制台显示“未启动”**：
  ① 探测器用带 token 的 URL 探测，**把一次性 token 吃掉了**，WebView 随后拿同一个 token → 401（白屏）；
  现改为**只用不带 token 的 `/`** 探测（`401 + dsh web authentication required` 也算“引擎在跑”）。
  ② 旧实现只看内存里的进程句柄，App 重启后 `nodeProcess == null` → 恒显“未启动”；
  现改为**先探端口、再回退看句柄**。③ App 重启后丢 token → 新增 `conTokenFromLog()` 从引擎日志尾部捞回。
- **兼容版白屏的真因（历轮误判）**：`build-legacy.sh` 把 Vite 的 `<script type="module">` 换成
  head 里**不带 defer** 的普通 script → 在 `<div id="root">` 解析前执行 → `missing #root` 纯白页；
  现输出 `<script defer src="/assets/index.legacy.js">`。
- **「增加供应商」按钮置灰的真因**：`dsh-llm-pi-ai` 被 `cordis.patch.yml` 禁用（旧理由已过期）；
  现取消禁用（0.1.5 树里 `@earendil-works/pi-ai` 为纯 JS，无原生模块）。

---

## v1.11（正式版 + Lite 共存版 + 兼容版 · 2026-09-12）

> 内核升级 **DSH 0.1.5-rc.1**（原 0.1.1-rc.2）+ **6 个 android 插件缺陷修复** + **虚拟屏比例归一化**。
> versionCode 25。**这是 v1.7.5 之后最大的一次更新**（跨 v1.8 → v1.11，共 4 个小版本）。

### ⬆️ 内核升级到 DSH 0.1.5-rc.1（用「旧法」重建依赖树）
- 上一轮曾用 `npm install --install-strategy=nested` 重装整个依赖闭包 → 内核树 **1214 MB**、486 包 **1691 个副本**、APK **343~526 MB**，并且丢了 `dsh` 包内的 `config/agent-presets/`（npm tarball 只含 lib）。
- 本轮回到项目既有的「旧法」：以既有可工作内核树为基线 → 用 npm 解析出 0.1.5 的 **hoisted** 闭包 → 按旧树布局组装 → 重放补丁面 → 剥离原生模块 → 重建 APK。
- 结果：内核树 **214 MB**、树内 **0 个原生 `.node/.so/.dll`**、APK **123 MB**，结构完整。

### 🐛 修复 6 个 android_* 插件缺陷（均已真机逐条验证）

| 工具 | 问题 | 修复 |
|---|---|---|
| `android_see` | 截图落在 **App 私有目录**，跨包读必 EACCES（“看图”能力彻底失效） | 无障碍截图改写到**共享目录** `<sdcard>/<pkgRoot>/screenshots/`；并修掉真因——**无障碍端口串台**（见下） |
| `android_touch_status` | `held[]` 实际返回 `elapsedMs`，schema 未声明 → `additionalProperties:false` 判 invalid output | schema 补 `elapsedMs` |
| `android_schedule` | App 返回体带 `repeat`，schema 未声明 → 整个调用报 error，**而闹钟其实已注册**（“报错 ≠ 没执行”） | schema 补 `repeat`；返回值改为**只带已声明字段**；另暴露 `repeat`/`intervalMin` 参数 |
| `android_input text` | **中文全部丢失、exit_code 仍是 0**（插件 `safe()` 会删掉非 ASCII，`input text` 也只认 ASCII） | 文本不再过 `safe()`；ASCII 走 `input text`（空格转 `%s`）；**非 ASCII 自动改走「剪贴板 + 粘贴」** |
| `android_type` | 空字符串（＝清空输入框）被真值判断误判为“没传参” | 改为只判 `undefined/null`，放行 `""` |
| `android_package install` | **静默假成功**：单发 `pm install` 不解析输出，失败也返回 `exit_code:0`；且 `apk_path` 过 `safe()` 会把中文目录名删掉 | 先拷到 `/data/local/tmp`，再走 `install-create/install-write/install-commit`，**校验输出含 `Success`**，失败如实报错；给了 `package` 再用 `pm path` 二次校验 |

### 🖥️ 虚拟屏比例：真正做到“一律 9:16 / 16:9”
- **核心侧归一化**：`createDisplay()` 新增 `toPhoneSize()/normalizeShortEdge()`，短边取 144 的倍数 → 比例精确 9:16/16:9 且 16 像素对齐（如 `1520×720` → **1280×720**）。
- **插件侧默认竖屏**：不传 `orientation` 时插件显式发 `1008×1792`（此前**什么都不发**，尺寸完全由服务端默认值决定——旧核心默认 `720×1520` 并非 9:16）。
- **核心指纹升版**：`BUILD` / `EXPECTED_CORE_BUILD` → `vs112-20260912`。
  **教训**：虚拟屏核心是独立特权进程、**比 App 活得久**（实测跨 4 次装包存活），只改核心代码不升指纹 → App 判不出“跑的是旧 core” → 改动**静默失效**。

### 🔧 其他修复
- **附件按钮点了没反应**：官方前端用 `<input type="file">`，而 App 从未实现 `WebChromeClient.onShowFileChooser` → 已补（含单选/多选）。
- **读图三件套全挂**（`android_see` / `android_vscreen_see` / `read_image` 报 `EACCES: open '/data/user/0'`）：attachment-local 的 Android 补丁在 0.1.5 上漏移植两处 → 补 `syncDirectory` 的 EACCES/EPERM 容错 + `link()` 失败退化 `copyFile`。
- **“修了但手机上没生效”**：`FORCE_OVERWRITE_PREFIXES`（fast 同步白名单）补齐补丁面；并新增**内核树布局标记**（`assets/dshroot_layout.txt` = `hoisted-1`），布局变化时整棵重推。
- **三版本端口撞车**：引擎端口三套全写死 3080（注释却写“各用独立端口”）→ 同时装会 `EADDRINUSE`，插件的 3081/3181 会打到**另一个版本**的 App 上。现统一按包名派生：**3080 / 3082 / 3084**，通知端口 +1，无障碍端口 +101。
- **无障碍端口串台（`android_see` 报 EACCES 的真因）**：无障碍服务读的是**跨版本持久化**的 `dsh_prefs:a11y_port`，旧包写下的 3181 在升级后仍被读到 → 正式版和 Lite 都往 3181 绑，**后连的那个静默失败、先连的那个应答**，于是正式版拿到的是 **Lite** 的截图路径。现改为**按包名推导**并纠正脏值。
- **新增 `appPost()`**：App 本地服务会把请求行的 query 丢掉、只把 body 交给 `/clipboard`、`/schedule` → 这两个端点**必须 POST + JSON**；用 `GET?action=write` 会被当成 `read`（写入静默无效，随后粘贴的是剪贴板里的旧内容）。
- **移除右上角浮动「退出」按钮**（系统返回键的确认退出保留）。
- **🔐 移除硬编码的签名密码**：`android-app-fix/build-fix.sh` 里曾**明文写有签名密钥密码**（该文件在此前版本中已经公开，**该密码应视为已泄露**），现改为从 `KEYSTORE_PASS` 环境变量读取、缺失即报错——与其两个兄弟脚本（`android-app/build.sh`、`android-app-fix/build.sh`）保持一致。密钥文件 `release.jks` 始终未入库（`.gitignore` 已排除）。

### 🙏 开源致谢
- 虚拟屏（vscreen）实现**移植/对齐 [Operit](https://github.com/AAswordman/Operit)**（LGPL-3.0）→ 本仓库虚拟屏相关文件同样按 LGPL-3.0 分发，全文与说明见 [`THIRD_PARTY_NOTICES.md`](THIRD_PARTY_NOTICES.md)。

---

## v1.10（正式版 + Lite 共存版 + 兼容版 · 2026-09-11）

> versionCode 24。**虚拟屏修复版**：解决「`android_vscreen_create` 每次都失败（`displayId=-1`）」+「物理屏看不到虚拟屏」两个问题。
> 预览方案对齐 [Operit](https://github.com/AAswordman/Operit)：**H.264 视频流实时解码渲染到悬浮窗**（不是轮询截图）。

### ✨ 虚拟屏架构重做
- **服务改为 App 进程内嵌启动**：不再依赖 Shizuku/root 拉起 `app_process` shell 进程——shell 域在 Android 15 enforcing 下 `createVirtualDisplay` 会被 Binder 拒（`Bad file descriptor`）。
- **建屏即自动弹出独立预览悬浮窗**：实时显示虚拟屏画面（画中画），**不依赖 App 前后台**，一直显示到虚拟屏关闭。
- **预览窗可拖动、可双指缩放**（对齐 Operit 交互），默认右上角留边距。
- **预览 = H.264 视频流**：服务端 MediaCodec 编码器 → `setVideoSink` 推给 App 内本地 sink → `H264PreviewRenderer` 解码 → 渲染到 SurfaceView。含 **SPS/PPS（csd-0/csd-1）缓存重放**（编码器在建屏瞬间就发配置帧，后挂的 sink 拿不到）。
- **截图**改走 PixelCopy（公开 API，从虚拟屏 Surface 读帧）；**输入**走 Shizuku `input -d` / `am start --display`。
- **不再请求 MediaProjection 授权**（用户反感弹窗，且主 App 也用不到）。

### 🐛 修复
- 预览窗 `updateViewLayout` 崩溃（SurfaceView → 容器）＋ 触摸穿透（去 `FLAG_NOT_TOUCH_MODAL`，改用 FrameLayout 容器接收触摸）。
- `dsh-tool-vscreen` 的 `readFile` 从 `node:fs` 误用为 Promise → AI 的 see 报「读取截图失败」；改从 `node:fs/promises` 导入。
- `AbortSignal.any` polyfill（内置 node 版本 < 20.3 无此 API）。

### ⚠️ 已知边界
- 需要 **Android 11+**；无悬浮窗权限时预览窗不显示；无 Shizuku 时可“看”不可“点”。
- 正式版与 Lite 共存版**同时启动**时 **8999 端口互斥** → 虚拟屏实际二选一。

---

## v1.9（正式版 + Lite 共存版 + 兼容版 · 2026-08-29）

> 内核 DSH 0.1.1-rc.2，versionCode 23，targetSdk 28。虚拟屏（vscreen）能力 + 存储权限自动请求修复（“未知错误”根因）。

### 🔧 v1.9 二次修复（对齐 Operit 成熟方案，Android 15 实测问题解决）
- **存活方案（关键）**：真机（Android 15 + Shizuku）实测 server 启动后被杀（日志停在 HTTP listening，进程消失）——根因是 rish `-c` 命令会话结束会清理子进程（setsid/nohup/double-fork 均无效）。**对齐 Operit（Android 最成熟同类）**：改为 App 在 Shizuku 授权后通过 `IShizukuService.newProcess()` 启动 server（独立进程，App 持有 IRemoteProcess，不受命令会话清理）——项目 libs 已内置 shizuku-aidl.aar（13.1.5，IShizukuService.newProcess 直接可用）。MainActivity `ensureVscreenServer()` 实现：newProcess cp jar → chmod → newProcess 启动 app_process server；启动时自动探测 8999（已活则跳过）。
- **Android 10+ 安全模型（实测）**：App 进程内建虚拟屏被拒（Requires CAPTURE_VIDEO_OUTPUT or MediaProjection）——确认虚拟屏必须由特权进程创建（shell uid 有 CAPTURE_VIDEO_OUTPUT）；曾尝试 App 内公开 API 建屏（Operit VirtualDisplayManager 思路）实测被权限拒绝，已回退特权 server 方案。
- **注入改为特权短命令**：tap/swipe/key 由插件执行 `input -d <displayId> tap/swipe/keyevent`（一次性命令，无需长驻特权进程；`-d` 语法已实测正确）。
- **插件 ensureServer 重构**：Shizuku 场景只探测 8999（App 已自动启动 server）不再自行 rish 启动；root 场景保留 su 路径。

### ✨ 新增（虚拟屏 vscreen）
- **真·虚拟屏服务（VirtualScreenServer）**：app_process 特权进程（root 或 Shizuku shell 通道），反射 `DisplayManager.createVirtualDisplay()` 创建独立虚拟显示器；MediaCodec H.264 编码器 surface（无编码器环境回退 ImageReader）；`ActivityOptions.setLaunchDisplayId` 启动 App 到虚拟屏；`InputManager` 反射 + `setDisplayId` 定向注入触摸/按键；FakeContext（60+ 抽象方法的最小 Context 实现）供 DisplayManager 构造时传入，解决 app_process 无 Context 的 NPE。
- **插件 `dsh-tool-vscreen`（8 工具）**：android_vscreen_create / status / launch / see / tap / swipe / key / close。see 通过 attachments 注入注册（截图作为图片发送给视觉模型），返回 screenW/H、imageW/H、scaleX/Y 供坐标换算。
- **部署链路**：server jar 随 APK assets 打包（vscreen_shizuku.jar），App 启动提取到外部共享目录（/sdcard/DeepSeekHarness*/vscreen/，App 可写、shell 可读），插件以特权通道拷贝到 /data/local/tmp 后 app_process 加载；每次启动强制覆盖（防旧 jar 残留）。
- **可观测性**：server 日志写 /data/local/tmp/vscreen.log（shell 可读）；插件启动失败自动带出日志末尾；cp 失败报真实 stderr（不再“未知错误”）。

### 🐛 修复（“未知错误”根因）
- **首次启动存储权限**：Android 10+ 上 targetSdk28 的 App 写 /sdcard 必须先运行时授权；之前不弹窗，提取 jar 到外部目录 EACCES 后静默 fallback 私有目录 → 特权通道（shell）读不到 → vscreen 永远起不来，AI 只看到“未知错误”。现 onCreate 自动请求存储权限，授权回调里重新提取 jar 到外部目录（日志：vscreen jar re-extracted after permission grant），模拟器全流程验证通过。
- **manifest 加 requestLegacyExternalStorage="true"**（Android 10/11 legacy 访问保险，三版本）。
- **vscreen 工具无屏时明确报错**：launch/tap/swipe/key/see 在未 create 时返回“虚拟屏未创建，请先调用 /vscreen/create”，不再假成功（之前 launch 会启动到主屏 displayId 0、tap 静默失败）。
- **android_vscreen_see 返回尺寸字段**：server 截图响应补齐 screenW/H、imageW/H、scaleX/Y（之前插件拿默认 0/1，坐标换算失效）。
- **正式版/Lite/兼容版 MainActivity 统一**：FORCE_OVERWRITE_PREFIXES 增加 dsh-tool-vscreen（随 APK 覆盖旧插件，避免旧版插件挡住更新）。

### ⚠️ 说明
- 虚拟屏需要 **Android 11+** 且 root 或 Shizuku 授权；模拟器无 H.264 编码器/软渲染限制，请以真机验证为准。
- 已验证（模拟器）：jar 部署链路、app_process 启动（shell uid）、FakeContext 修复 NPE、插件 8 工具注册、无屏操作明确报错、see 尺寸字段、存储权限自动请求全流程。
- 未验证（需真机）：createVirtualDisplay 成功建屏（模拟器无 H.264 编码器 + ImageReader Binder fd 限制；真机有硬件编码器，为 Operit/scrcpy 同款标准路径）。


# DeepSeek Harness Android · 移动端优化改动清单

## v1.8（2026-08-29 凌晨 · **未单独发布**）

> versionCode 22。**中间构建**：虚拟屏插件（`dsh-tool-vscreen`）首次随包进入 payload，但**服务端尚未落地**
> （包内没有 `assets/vscreen_shizuku.dex`，App 内也没有任何 vscreen 代码）——该版本的虚拟屏必然不可用。
> 约 1 小时后被 **v1.9** 完整取代，未单独发布；此条仅作版本沿革记录。

---

## v1.7.5（正式版 + Lite 共存版 + 兼容版 · 2026-08-28）

> 内核 DSH 0.1.1-rc.2，versionCode 21，targetSdk 28。Termux 共存修复 + 无障碍手势引擎 + 工具输出校验修复。

### 🐛 修复
- **Termux 共存**：内置 node 在 Termux 环境编译，OPENSSLDIR 被编译死为 /data/data/com.termux/files/usr——装了 Termux 的设备启动即崩（EACCES），没装时靠 ENOENT 静默才碰巧正常。payload 内置最小 openssl.cnf，启动时注入 OPENSSL_CONF 指向它，有无 Termux 均稳定。
- **android_usage 报错/空结果**：appRequest 不解析 JSON（execute 返回字符串，被 DSH 工具运行时 schema 校验拒绝："value" must be an object）；已改为返回对象，并为 android_usage / android_overlay 补全输出 schema（days/apps/running/engineUp/granted/msg）；days 参数（GET query 丢失）与 android_overlay 的 action 参数一并修复。
- **无障碍手势引擎**：新增通用触摸原语（多指同时、按住保持、拖动、分数坐标 fx/fy、网格截图）；修复等待时序下手指数误抬起、手势中途出错的状态污染、同请求内 down 后 move 误判；网格截图 Immutable bitmap 崩溃修复。

### ✨ 新增（无障碍）
- android_swipe / android_hold / android_touch（状态式虚拟触摸屏，多指核心）/ android_gesture（多笔组合手势）/ android_touch_status（查询按住的手指）
- android_tap 支持 fx/fy 分数坐标（免疫截图缩放误差）；android_see 返回屏幕/截图尺寸与换算系数 + grid 网格叠加；android_screen 无节点界面（Unity/游戏）自动提示改用截图 + 分数坐标


# DeepSeek Harness Android · 移动端优化改动清单

## v1.7.0（正式版 + Lite + 兼容版 · 2026-08-27）

> 内核 DSH 0.1.1-rc.2，versionCode 17，targetSdk 28。新增**无障碍自动化（读屏 + 模拟操作）+ 屏幕理解（无障碍截图 + 视觉模型）**。

### ✨ 新功能
- **无障碍屏幕助手**：系统设置 → 无障碍开启「DeepSeek Harness 屏幕助手」后，AI 可读屏（android_screen）、点击（android_tap）、输入（android_type）、返回/主页（android_back/android_home）、滚动（android_scroll）、截图理解（android_see，无障碍截图 + attachments 发给视觉模型）
- 无障碍服务本地 HTTP 端口 = 通知端口 + 100（正式版 3181 / Lite 3183 / 兼容版 3185），三版本共存不冲突
- **启动失败诊断**：失败时多位置写 startup-diag.txt（外部目录/App 专属/Download），引擎日志镜像到外部 dsh-web.log（无需 root/adb 可读排查）

### 🐛 修复
- **工具名冲突导致引擎启动失败**：无障碍插件 android_input 与特权版（dsh-tool-android）android_input 重名，真机有 Shizuku/root 授权时引擎加载插件树报 duplicate → 无障碍输入改名 **android_type**
- **pwsh-sandbox 禁用不生效**：cordis.patch.yml 里条目 id 写的是 dsh-pwsh-sandbox，插件树实际 id 是 pwsh-sandbox → 禁用匹配不上、引擎启动 pending 崩溃 → 修正 id
- **表格窄屏被裁切无法横滑**：mobile.css 表格滚动类名哈希随前端构建变化失效 + 前端 md-table-wide 依赖 hover 显示滚动条（触屏无 hover）→ 改用稳定选择器 `[class*="tableScroll"]` 且移动端始终 `overflow-x: auto`
- **无障碍输入不进 WebView/网页输入框**：setText 只改无障碍节点、不触发前端 input 事件 → android_type 支持 `paste:true`（剪贴板粘贴，触发前端更新）

### 发布
- GitHub Release v1.7.0：正式版 / Lite / 兼容版 三 APK

## v1.6.5（正式版 + Lite + 兼容版 · 2026-08-25）

> 内核 DSH 0.1.1-rc.2，versionCode 16，targetSdk 28。三个版本可共存：正式版（com.deepseek.harness，3080）/ Lite（.beta，3082）/ **兼容版（.compat，3084，新）**。

### ✨ 新功能
- **AI 工作区（可选）**：权限页 SAF 选择外部共享存储文件夹（如 /sdcard/Documents）作为 AI 文件操作工作根目录，启动时经 `DSH_WORKSPACE` 环境变量传给引擎，bash 工具 cwd 自动切换；不限制工作区外访问权限
- **悬浮窗改 DSH 官方黑鲸鱼图标**（无背景）+ 展开面板显示引擎状态与 **AI 回复状态**（空闲/回复中，每 ~6 秒经 session.list 的 running 字段刷新）
- **内置 curl**：Android 系统无 curl，打包 termux NDK 原生构建的 curl 8.21.0 + libcurl/libnghttp2/3/libngtcp2/libssh2 依赖到 runtime，AI 可直接使用

### 🐛 修复
- **老安卓 WebView 兼容**：DSH 前端（Vite 6）需 Chromium 80+（module script + 可选链/nullish），Android 7/8 出厂 WebView（Chromium 51/59）白屏被误认“引擎启动失败”。正式版/Lite 启动检测 WebView 版本并提示引导；新增**兼容版 APK**（esbuild 打包 + polyfill 转译，老 WebView 可用）
- **版本比较 bug**：versionName 带后缀（1.6.5-test/lite/compat）时版本段解析失败变 0，导致误弹“发现新版本”，已改为提取数字前缀
- 悬浮窗会话状态解析（session.list 响应结构为 result.value.items，此前多解析一层）

### 发布
- GitHub Release v1.6.5：正式版 / Lite / 兼容版 三 APK

## v1.6.1（2026-08-24）

- Write 工具修复（dsh-tool-fs 写文件链路）

## v1.6.0（2026-08-24）

- 修复：history unavailable（attachment-local 缺 maxImageDimension → 默认 2000）、识图必挂（补 readImageRequest）、read_image EACCES（syncDirectory 容错）、grep/glob（内置 rg 15.2.0 + libpcre2）、android_usage/overlay（GET 读超时 + JSON.parse + schema）、Lite SHIZUKU_APP_ID
- 新功能：定时任务 Kun 式增强（repeat daily/interval + 结果通知）、应用使用时长（UsageStats /usage）、小鲸鱼悬浮窗（OverlayService）、android_overlay 工具

## v1.5.5（✅ 正式版：慢启动根因修复 · 2026-08-23）

> 纯修复版：功能基线同 v1.5.4（无端口冲突自动换端口，端口被占会启动失败属预期）。
> 内核 DSH 0.1.1-rc.2。真机验证（MT6835 / Android 15）：第二次冷启动 ~4s（正式版）/ ~4.6s（Lite，删除外部旧目录后完全内部存储），无超时。

### 已修复
- **慢启动根因（90s 超时）**：v1.5.1 引入的 `isDshEngine()` 健康检查只读首页**前 4096 字节**查找 `<title>DeepSeek Harness</title>`，但 DSH 首页实际约 14KB，`<title>` 位于**第 ~13.4KB 处**（13KB 内联引导脚本在前）→ 永远匹配不到 → `waitForServer` 干等 90s 超时（引擎其实 5s 就绪）。改为**读完整页面**（上限 256KB，本地读取 <50ms）；`ScheduleExecutor.engineReady()` 同步修复
- **排查排除项（有实测证据）**：payload 与 v1.4.0 逐字节一致；真机 cpuset 0-7 / top-app / ~2GHz 无资源限制；外部 FUSE 存储非主因（内部模式同样生效）

### 发布
- GitHub Release v1.5.5：`DeepSeekHarness-v1.5.5.apk`（正式版 com.deepseek.harness，versionCode 12）+ `DeepSeekHarness-Lite-v1.5.5.apk`（Lite 共存版 com.deepseek.harness.beta，端口 3082）

### 📌 说明
- 规划中的新功能（定时任务 Kun 式增强 / 应用使用时长 UsageStats / 小鲸鱼悬浮窗 / 插件适配加强）**代码已完成**（工作区 build/ 与 build-lite/），归入 **v1.6**

## v1.5.0（⚠️ 测试版本：功能增强 + 稳定性修复 · 2026-08-21）

> ⚠️ **本版本为测试版本（非正式版）**：新功能已实现且主要链路验证通过，
> 但**端口冲突处理存在已知 bug**（3080 被占用时引擎可能起不来，下版本修），
> 且定时任务等新功能仍需更多真机验证。发布目的是让用户提前体验，**不保证完全稳定**。

### 新功能
- **① 端口冲突处理**（⚠️ 有 bug，见下）：默认端口被占时自动换空闲端口（3081~3099）
- **② ABI 检测**：非 arm64 设备启动时提示（引擎仅支持 64 位）
- **③ 补丁启动自检**：`cordis.patch.yml` 缺失/被改坏时自动从 APK 恢复（防"没带禁用配置启动失败"）
- **④ 电池优化引导**：未设"不限制"时弹窗引导（防后台被杀）
- **⑤ 本地设置通道**：`android_setting_app` 工具——给「修改系统设置」权限即可改亮度/音量/超时等（免 Shizuku）；**音量走 AudioManager 真实生效**（修复 Settings.System 记录不生效的坑）
- **⑥ 定时任务**：`android_schedule` 工具——AlarmManager 系统闹钟 + 前台服务执行，到点**自动拉起引擎执行任务**（无需用户操作），结果可发通知
- **⑦ 剪贴板工具**：`android_clipboard`——AI 读写剪贴板（免权限）
- **⑧ 更新提示**：启动时查 GitHub 最新版，有新版弹窗引导下载

### 已修复
- **音量调节不生效**：`Settings.System.putInt("volume_music")` 只改记录不调音量 → 改走 `AudioManager.setStreamVolume` 真实生效；工具输出 schema 补 `stream/level/max` 字段（修复"写入成功但报输出无效"）
- **定时任务只发通知不执行**：BroadcastReceiver 里跑线程会被系统回收 → 改走**前台服务**执行；闹钟改 `setAlarmClock`（无需权限、Doze 也触发）；**DSH API 调用格式修正**（缺 `type/rpcId/method/payload` 包装 → 补全）；**sessionId 解析修正**（indexOf 偏移错误 → 精确匹配 `"sessionId":"`）
- **定时任务执行日志**：写到外部目录（`/sdcard/DeepSeekHarnessLite/scheduled-log.txt` / `DeepSeekHarness/scheduled-log.txt`），便于排查

### ⚠️ 已知问题（下版本修）
- **① 端口冲突处理有 bug**：3080 被占时换端口后引擎可能未在目标端口启动（WebView 显示占位服务内容）；连带 `ScheduleExecutor` 固定端口与主引擎换端口后不一致。**v1.5.1 修**

### 验证
- [x] 音量（AudioManager + schema）：真机通过
- [x] 定时任务（闹钟→前台服务→自动执行→结果通知）：真机通过（scheduled-log 确认"任务已发送给 AI"）
- [x] 剪贴板：真机通过
- [x] 编译：63 class + 2 插件无错误
- [ ] 端口冲突（已知 bug，待修）
- [ ] 补丁自检 / 电池优化引导 / ABI / 更新提示：逻辑简单，未逐一真机验证

---

## v1.4.0（可选特权降级 + 前台保活 + AI 通知 · 2026-08-20）

> **背景**：此前系统操作（装应用/改设置/模拟输入）全部依赖 Shizuku，
> 未授权时工具仍注册，AI 反复调用失败；且 root 设备无法利用 root 权限。
> 用户诉求：不授予 root/Shizuku 也能正常使用（文件读写/预览/编辑只需
> 「所有文件访问」权限），未授权时 AI 不要一直尝试调用特权工具；
> AI 干活时 App 挂后台不被杀；AI 能发通知（只需通知权限）。

### 功能
- **特权通道二选一**：MainActivity 启动时探测 `su -c id`（root）与 Shizuku
  授权状态，通过环境变量 `ROOT_AVAILABLE` / `SHIZUKU_AVAILABLE` 传给内核；
  插件执行时 **root(su) 优先，否则 Shizuku**（新增 `suCmd`，与 rish 同构）。
- **未授权不注册特权工具**（关键）：`dsh-tool-shizuku` / `dsh-tool-android`
  在两者都未授予时**不注册** `shizuku_shell` / `android_*` —— AI 工具列表里
  没有它们，自然不会反复尝试；只保留只读的 `shizuku_status` 供 AI 自查，
  其描述明确提示"文件读写请用 fs/bash 工具（只需所有文件访问权限）"。
  需要系统操作时 AI 会**引导用户授权**（弹 Shizuku 授权页），而非反复失败。
- **文件操作不依赖特权**：DSH 内核自带 `dsh-tool-fs`（read/write/edit）与
  bash 工具本就可用，授予「所有文件访问」即可编辑 /sdcard 文件，无需 Shizuku。
- **前台保活服务（EngineService.java）**：引擎启动时 `startForegroundService`
  拉起常驻通知服务（`foregroundServiceType="dataSync"`、START_STICKY），挂后台/
  锁屏引擎持续运行、AI 后台任务不被杀；用户主动「退出」时停止服务。
- **AI 发通知（android_notify 工具，仅需通知权限）**：MainActivity 起本地
  ServerSocket `127.0.0.1:3081`，收到 `{"title","text"}` JSON 即发系统通知；
  插件 `android_notify` **始终注册**（不依赖特权），端口由 `APP_NOTIFY_PORT`
  环境变量指定。真机验证：标题/正文正常显示。
- **权限引导页**：Shizuku 行改为「Shizuku / Root 特权（可选）」，文案说明
  不授权也能正常使用；root 探测在后台线程执行并缓存（避免主线程跑 su、
  避免 Magisk 弹窗反复触发），onResume 时重置重测。
- 版本号：versionCode 5 → **6**，versionName 1.3.3 → **1.4.0**

### 修复的 bug
- **通知空消息**：`handleNotifyConnection` 用 `readLine()` 读到空行即停，但 HTTP
  正文在空行之后 → title/text 永远为空。改为解析 Content-Length 后精确读 body。
- **聊天记录互通（端口冲突）**：共存版与正式版抢 3080 端口，共存版引擎没起来时
  WebView 直连正式版引擎 → 显示正式版聊天记录。共存版改独立端口 3082/3083。

### DeepSeek Harness Lite（共存版，v1.4.0-lite）
- 给"不敢直接升级正式版"的用户试用：包名 `com.deepseek.harness.beta`（与正式版
  完全独立共存）、外部目录 `/sdcard/DeepSeekHarnessLite/`、独立端口 3082/3083、
  独立 dshhome（API Key 需单独填）。
- 真机验证通过：无 Shizuku 时 fs 工具建文件成功、聊天记录与正式版隔离、通知
  标题正文正常、需特权时引导授权。

### 验证
- [x] 构建通过（versionCode 6，dex 含 MainActivity/EngineService 102336 bytes）
- [x] 未授权场景：工具列表仅 shizuku_status（node 实测四种场景）
- [x] 引擎自测 HTTP 200（payload 实测）
- [x] 真机（Lite 版）：无 Shizuku 时 AI 成功创建 /sdcard/Download/test.txt
- [x] 真机（Lite 版）：通知标题/正文正常显示
- [x] 真机（Lite 版）：需特权操作时引导授权（弹 Shizuku 授权页）

---

## v1.3.3（修复：相册出现大量"零分零秒视频" · 2026-08-18）

> **背景**：外部运行目录 `/sdcard/DeepSeekHarness/dshroot` 含 2 万+ 文件
> （node_modules 的 .js/.ts/.d.ts 等），Android MediaStore 对未知类型文件做
> **内容嗅探**，把大量文本文件**误判为视频** → 相册出现"零分零秒"的假视频，
> 所有使用外部 dshroot 的用户都会遇到。

### 修复
- **MainActivity 启动时自动创建 `/sdcard/DeepSeekHarness/.nomedia`**：
  MediaStore 忽略整个外部目录（含 dshroot），相册不再出现误判文件。
  幂等（已存在则跳过），外部目录可写时生效。
- 版本号：versionCode 4 → **5**，versionName 1.3.2 → **1.3.3**

### 用户侧修复（已装旧版的用户）
- 手动创建：文件管理器在 `/sdcard/DeepSeekHarness/` 下新建空文件 `.nomedia`；
  或直接升级 v1.3.3（自动创建）
- 相册里已出现的假视频可直接删除（都是 0 字节/损坏文本文件，无内容）；
  删除后若相册仍显示，重启相册或清除相册缓存

### 验证
- [ ] 构建通过（versionCode 5，dex 含 MainActivity）
- [ ] 引擎自测 HTTP 200
- [ ] .nomedia 创建逻辑进 dex（字符串验证）

---

## v1.3.2（修复：升级用户 UI 不更新 · 2026-08-18）

> **背景**：v1.3.0/v1.3.1 的侧栏改造与竖屏适配改的是**核心源码**
> （dsh-client-ui-layout / dsh-client-ui-cordis 的 client.js）。外部运行目录
> `/sdcard/DeepSeekHarness/dshroot` 采用"已有文件不覆盖"策略，而这两个
> client.js **不在强制覆盖白名单** → 从旧版升级的用户，外部目录保留旧文件，
> 页面仍是旧 UI（无三条杠侧栏、竖屏不适配）；只有干净安装/清数据重装的用户
> 才是新版 UI。真机反馈"下载 v1.3.x 页面还是旧版本"即此根因。

### 修复
- **MainActivity.java `FORCE_OVERWRITE_PREFIXES` 增加 2 项**（升级时强制覆盖）：
  - `dsh-client-ui-layout/lib/client.js`（侧栏改造：三条杠/浮层侧栏/gridColumn）
  - `dsh-client-ui-cordis/lib/client.js`（插件按钮 header 单实例）
- 版本号：versionCode 3 → **4**，versionName 1.3.1 → **1.3.2**
- buildenv 重建（清数据被删）：从 /sdcard/github 归档恢复 + 工具 wrapper 重写 + devhome 软链 + v1.3.x UI 文件同步

### 用户侧修复（已装旧版的用户）
- 方式一：直接升级 v1.3.2 → 启动时自动强制覆盖这两个文件（REVISION 变化触发补齐）
- 方式二：删除 `/sdcard/DeepSeekHarness/dshroot` 重开 App（全量重新解压）

### 验证
- [x] dex 含 MainActivity ✅（94140 bytes，构建校验通过）
- [x] 引擎自测 HTTP 200 ✅（v1.3.2 payload 完整实测）
- [x] 白名单含 layout/cordis client.js ✅（dex 字符串验证）
- [x] payload 含 v1.3.x 新版 UI（gridColumn / toggleSidebar / header.utilities）✅

---

## v1.3.1（移动端 UI 打磨 + 插件按钮核心化 · 2026-08-17 深夜 ~ 08-18）

### 移动端布局打磨（mobile.css + mobile.js，运行目录同步生效）
- **消息操作条多行**：`.p-xYUq_actions`（复制/赞踩/分支/时间/耗时/token）`flex-wrap:wrap !important`
  （压过插件运行时注入的同名规则），窄屏不再一行溢出。
- **标题栏让位三条杠**：`.wSkVaW_header` 窄屏 `padding-left:52px`。
- **正文/输入框扩宽**：消息区 `.Md3f7G_scroll` padding 32→8px；composer
  `--dsh-composer-side-clearance/inset` 16/8→4px。
- **输入栏按钮重叠修复**：滚动容器 `scrollbar-gutter:auto`（有会话时滚动条不再占位压窄输入栏）；
  输入栏右侧按钮保持一行（nowrap）+ 模型名限宽 26vw + gap 6px。
- **Bash 工具卡片防横向溢出**：命令/输出 `white-space:pre-wrap` + `word-break:break-all`。
- **后台任务菜单防溢出**：`.QsffPG_menu` 窄屏 `right:0` 左展开 + 限宽。
- **设置页单栏适配**：`.VOzbGW_panel` 窄屏上下排列（导航横排可横向滚动 + 内容区
  `overflow-y:auto` 可滚动）。
- **键盘防自动聚焦**：mobile.js 用 pointerdown 位置判断 focus 来源——切换话题/新会话
  自动聚焦输入框时立即 blur（不弹键盘），只有用户点击输入框才弹。

### 插件按钮（真·改核心源码）
- **`dsh-client-ui-cordis/lib/client.js`**：CordisPanel 注册从 `sidebar.footer.action`
  改为 `conversation.session.header.utilities`（**单一实例**）：
  - 修掉双实例 bug（sidebar+header 各注册一份 → 两个独立 open 状态 → 面板开在一侧、
    点另一侧按钮关不掉）；
  - 面板本身 fixed 全屏（bottom:128px 左下），不依赖侧边栏展开。
- **位置**：mobile.css 把 header 里的 `[data-cordis-badge]` `position:fixed` 到三条杠
  下方（52px/8px，32×32，隐藏文字只留图标）；**不动 DOM**（按钮留在 #root 内，
  React 事件委托才有效）。
- 侧边栏里不再有插件按钮（注册已移走）。

### 其他
- **Session log 按钮禁用**：补丁加 `session-log-download: disabled`（右上角导出 ZIP 入口移除）。
- **补丁自动加载澄清**：`$DSH_HOME/cordis.patch.yml` 由 profile-boot homePatches 自动加载，
  App 启动**不需要 --patch**；加了反而 duplicate 崩溃（曾误改 MainActivity 又撤回）。
- **备份**：`/sdcard/github/backup-20260817-可运行版/`（mobile-patch + dshroot 关键文件 + 可用 APK）。

### 验证
- 最终 APK：dex 含 MainActivity ✅、payload 含核心注册 ✅、引擎自测 HTTP 200 ✅
- 真机验证：插件按钮开关面板正常、AI 生成插件审批后可关闭 ✅

---

## v1.3.0（闪退修复 + 侧栏改造真正落地 · 2026-08-17 深夜）

> ⚠️ **v1.2.0 的 APK 是坏的（安装即闪退）**：build.sh 里 javac 路径硬编码指向
> 已不存在的旧 Termux 目录（/data/data/com.coomi.android/...），javac 失败但被
> `|| true` 吞掉，dex 里没有 MainActivity，安装后启动报 ClassNotFoundException。

### 修复内容
- **build.sh**：javac 路径改为从 DSH_DEV_HOME 推导 + 失败立即中止 + class 数非空校验
  + **dex 必须含 MainActivity 才放行**（防止再产出坏包）；构建环境 env.sh / d8 /
  apksigner 硬编码旧路径全部重写为新路径。
- **重新构建**：javac 49 个 class，dex 含 MainActivity（93KB），payload 引擎自测 HTTP 200。

### 侧栏改造（真·改核心文件，替代 v1.2.0 外部注入）
- **直接修改 `dsh-client-ui-layout/lib/client.js`（AppFrame 组件源码）**：
  - 窄屏（viewport<1024，竖屏+手机横屏）时 sidebar 列恒 0 宽 → 聊天区全宽；
  - 折叠时左上角渲染**三条杠按钮**（内联 SVG + 内联样式，点击 `actions.toggleSidebar()`）；
  - 展开时侧栏转 **fixed 浮层**（280px，z-30，阴影），不挤压聊天区；
  - 展开时渲染**全屏遮罩**（z-25），点击遮罩任意位置即收起侧栏；
  - 窄屏隐藏侧栏/详情拖拽把手；
  - **CenterColumn/DetailsColumn 显式指定 `gridColumn: 2/3`**——否则 sidebarCol 展开时
    转 fixed 脱离 grid 后，grid 自动放置会把聊天区排到第 1 列（0px）→ 聊天区消失、
    右边变成空白详情列（真机踩坑：展开侧栏后右侧纯色/内容靠左，靠这个修复）。
- **mobile-patch 清理**：删除 v1.2.0 的旧三条杠注入（mobile.js 第二个 IIFE + mobile.css
  相关段落），避免与 AppFrame 原生实现重复（双按钮/双实现冲突）；保留 v1.1.1 的
  软键盘适配与触摸优化。
- 类名事实纠正：`.pI_x6G_*`（layout）、`.hHd-Xa_*`（sidebar）、`data-sidebar-collapsed`
  都是**真实存在**的运行时插件 CSS module 类名（不在预构建 bundle 里，由
  ModuleLoader 动态注入），v1.2.0 的旧实现类名其实没写错，但改为原生实现更干净。
- 快速打包：payload.zip 仅 3 个小文件变化 → 用 `jar uf` 就地更新 APK 条目 +
  zipalign + 重签（约 2 分钟，跳过全量构建）。

### 验证
- 最终 APK：dex 含 MainActivity ✅、payload 含新 client.js ✅、引擎自测 HTTP 200 ✅
- 运行目录同步：外部 /sdcard/DeepSeekHarness/dshroot（App 立即生效，重启即可见）✅

---

## v1.2.0（竖屏 UI 改造 · 2026-08-17）

> 竖屏适配升级：**左侧竖栏（rail）改为左上角三条杠按钮**，聊天区全宽；
> 点三条杠等价于原 rail 顶部小鲸鱼按钮（展开/收起侧栏），功能不缺。

### 改动内容
- **mobile.css**：
  - 竖屏（portrait）下 AppFrame 侧栏列恒为 0 宽（`grid-template-columns: 0 minmax(0,1fr) 0 !important`），
    左侧 56px rail 整列隐藏，聊天区全宽；
  - 点三条杠展开侧栏时，侧栏以 **fixed 覆盖层**浮在聊天区上方（`position: fixed; z-index: 30;` + 阴影），
    **不挤压**聊天区；横屏不受影响；
  - 竖屏隐藏侧栏拖拽把手；
  - 新增 `.dsh-mobile-menu-btn`：左上角三条杠按钮，透明底、主题色线条（`--dsw-alias-label-secondary`），
    尺寸 36px（图标 22px，与小鲸鱼 24px 相当），按压时才出现柔和背景，风格与 App 主题一致。
- **mobile.js**：新增注入逻辑——
  - 竖屏 + rail 折叠（`data-sidebar-collapsed`）时显示三条杠按钮；
  - 点击 = 等价于点击原 rail 顶部小鲸鱼按钮（`.hHd-Xa_toggle.click()` → `toggleSidebar`）；
  - 展开侧栏后按钮自动隐藏（侧栏自带收起按钮），收起后恢复显示；
  - MutationObserver 监听 `data-sidebar-collapsed` 变化 + resize/orientationchange 刷新。

### 验证
- 新 APK（`android-app/DeepSeekHarness.apk`，109MB）构建成功并签名，包内 payload 已含 v2 mobile.css/js；
- 运行目录同步：`/sdcard/DeepSeekHarness/dshroot`、内部 `payload/dshroot`（立即生效，无需重装）。

---

## v1.1.1 稳定基线（原始记录）

> ⚠️ **说明**：本 PR 为**稳定基线**（对应实测可用的 v1.1.1），
> **UI 移动端适配属于半成品（WIP）**：侧边栏自动收起、设置页"点击跳转"等实验性
> UI 变换在部分设备上可能引入启动/渲染风险，故**不包含在本基线**（将以独立分支/后续版本提供）。
> 本基线优先保证：**启动稳定 + 基础移动端可用**。

> 本 PR 基于原作者 v0.1.0 源码，聚焦两类问题：
> **① 真机启动稳定性（node 运行时 + 服务器保活）② 基础移动端可用性（竖屏/触摸/退出）**
> 改动文件：`AndroidManifest.xml` / `build.sh` / `MainActivity.java` / `mobile-patch/*` / `README.md`

---

## 一、启动稳定性（修复真机 ERR_CONNECTION_REFUSED）

### 1.1 Node 运行时 soname 符号链接丢失（致命，已修复）
- **根因**：`build.sh` 用 `jar cMf` 打包 payload，**把符号链接全部压平成普通内容**；解压后
  `runtime/lib/` 只剩带版本号的文件（`libz.so.1.3.2` 等），`libz.so.1`、`libcrypto.so`、
  `libssl.so`、`libsqlite3.so.0` 全部缺失 → node 启动即报
  `CANNOT LINK EXECUTABLE: library "libz.so.1" not found`。
- **修复**：`build.sh` 在组装 payload 时**按 LINKS.txt 把 soname 目标复制成同名实体文件**
  （不依赖设备是否支持软链接，动态加载器按名字找文件即可）。经真机验证 node 正常启动。
  - 代价：payload 增大 ~34MB（版本化 .so 的实体副本）。

### 1.2 服务器保活：看门狗 + WebView 自动重试（新增）
- **根因**：原版 `webView.loadUrl()` 只执行一次；若 node 未就绪或进程被系统回收，页面永久停在
  `net::ERR_CONNECTION_REFUSED`，且没有任何恢复手段。
- **修复**（`MainActivity.java`）：
  - **WebView 失败重试**：主框架加载失败时每 2.5s 自动 `loadUrl(URL_HOME)`，直到服务器就绪（上限 120 次）。
  - **node 看门狗**：后台线程每 5s 检查 `healthOk()` + `nodeProcess.isAlive()`；node 死亡且服务不可用
    时自动重启引擎并刷新页面（20s 防抖避免风车重启）。

### 1.3 外部 dshroot 前端资源强制覆盖（保证 UI 资源随 APK 更新）
- **根因**：外部 `/sdcard/DeepSeekHarness/dshroot` 采用"已有文件永不覆盖"策略，
  旧版本的 `dist/mobile.css`/`mobile.js`/`index.html` 不会被新 APK 覆盖 → 移动端样式不生效。
- **修复**：将 `dsh-web-frontend/dist/mobile.css`、`mobile.js`、`index.html` 加入
  `FORCE_OVERWRITE_PREFIXES` 强制覆盖白名单，随 APK 更新。

---

## 二、基础移动端可用性

### 2.1 解锁竖屏（AndroidManifest.xml）
- `android:screenOrientation="sensorLandscape"` → `"unspecified"`（自由旋转）。
- 版本号升至 `versionCode=2 / versionName=1.1.0`。

### 2.2 mobile.css 重写（修复"死代码"）
- **根因**：原 mobile.css 使用的类名（`gdEzaW_`、`hHd-Xa_`、`pbvGtq_`、`qSYn7G_` 等）在
  真实前端构建（0.1.0-rc.6 dist）中**不存在**，全部规则无效。
- **修复**：改用从真实构建提取的类名（`_rail_1hk8w`、`_wrap_1ao1y`、`_answer_d4nqi`、
  `_markdown_1nba0`、`_block_10eou`、`_item_19372` 等）：触摸优化（点击目标 ≥44px）、
  竖屏内容全宽、鲸鱼蓝皮肤（`--dsw-alias-brand-primary: #4D6BFE`）。

### 2.3 mobile.js（稳定基线）：软键盘适配
- VisualViewport + translateY 方案，竖屏横屏通用，rAF 节流。
- 刻意**不包含**实验性 UI 变换（侧边栏自动收起、设置页点击跳转等），以保证各设备启动/渲染稳定。

### 2.4 退出交互（MainActivity.java）
- 右上角常驻「退出」浮动按钮（确认对话框后退出）。
- 系统返回键：有历史先 `goBack()`（可关侧边栏），无历史弹确认退出。

---

## 三、验证情况

| 项目 | 结果 |
|---|---|
| node 启动（soname 修复） | ✅ 真机验证 node 正常运行 |
| ERR_CONNECTION_REFUSED 恢复 | ✅ 看门狗 + 自动重试生效 |
| 竖屏自由旋转 | ✅ 已解锁 |
| 移动端样式注入生效 | ✅ 强制覆盖白名单保证更新 |
| 退出按钮 / 返回键 | ✅ |
| 依赖完整性 | ✅ payload 内 239 个依赖齐全（云端实测 dsh --version 可跑） |

## 四、构建与注意事项

- 构建：`bash android-app/build.sh`（需 android.jar、java-17、aapt/d8/zipalign/apksigner、release.jks）。
- 签名：本 PR 未包含签名密钥；安装包需自行签名。
- targetSdk 保持 28（≥29 会导致 node 二进制 EACCES）。
- 首次启动需解压 payload（2 万+ 文件，约 1-3 分钟），期间勿切后台。
- 外部存储权限未授予时回退内部 dshroot；授予后外部优先（已有文件不覆盖，白名单除外）。

## 真机加固（2026-10-06）

本轮针对真机（arm64）报障的修复，按发现顺序：

| 现象 | 根因 | 修法 |
|---|---|---|
| 真机引擎起不来、连日志都很少，安全模式同样失败 | payload 里混进 **x86_64** 的 libz/libssl/libcrypto（构建入口启用了模拟器适配 `DSH_X64_BARE_LIBS`），真机 arm64 上 node 的 OpenSSL dlopen 失败即崩 | 真机构建不设该变量；`build.sh` 在该分支加醒目警告；`tools/build-apk.sh --emulator` 自动把输出改名为 `*-x64.apk`，避免覆盖交付包 |
| 引导页"通知权限"点「去授权」无反应 | targetSdk=28 在 Android 13+ 上 `POST_NOTIFICATIONS` 运行时申请常常什么都不弹 | 直接打开系统「通知设置」页（并带包名 extra） |
| 首启同时出现"引导页 + 系统权限弹窗"，且后面「忽略电池优化」显示已配置 | `onCreate` 里无条件调用 `checkBatteryOptimization()`，抢在引导前弹 | 只在走完向导（`setup_done`）后检查 |
| **默认工作区建立失败**（`api/workspace/initializeDefault` 返回 200 但 `ok:false`） | 内核 `dsh-api-workspace-controller/lib/types/default-directory.js` 只处理 darwin/win32/linux，其它平台直接 `throw`；Node 在 Android 上 `process.platform === 'android'` → **默认工作区永远建不出来**（与权限、cwd 无关） | 用该文件自带的官方覆盖项 `config.documentsDirectory`（App 启动时保证 profile 补丁里有这条）；默认工作区 = `<documentsDirectory>/deepseek-harness/default-workspace`，App 的工作区偏好与之一致 |
| 插件登录第一次点击不跳浏览器 | 插件首次请求服务端只拿到 pending、**没有 authorizeUrl**（无地址可开） | 四层兜底：`window.open` shim、界面出现授权链接即自动交系统浏览器、主 WebView 外链拦截、原生 `onCreateWindow`；授权后回前台自动刷新界面，避免卡片停在 AUTH_INVALID |
| 模拟器里浏览器打不开 DS 平台（卡加载条一半） | 模拟器 DNS 只认 `/system/etc/hosts` 里写死的域名 | `tools/emu-netfix.sh` 把 guest DNS（UDP/TCP 53）DNAT 到公共 DNS（默认 223.5.5.5）；⚠ 规则在内存里，模拟器重启后需重跑 |

诊断设施（排查期间加，长期保留）：

- `files/workspace-diag.txt`：工作区判定事实（偏好值、四级候选目录可写性、权限状态、引擎 cwd），并**追加进 `dsh-web.log`**。
- `files/web-notes.log`：前端报错与接口调用（`window.onerror` / `unhandledrejection` / `console.error` / `fetch` 非 2xx 与 workspace 相关请求的**响应体**），同样追加进 `dsh-web.log`，并镜像到 `/sdcard/<变体目录>/`。
- 以上都在控制台「日志 → 分享 / 清空」的范围内。

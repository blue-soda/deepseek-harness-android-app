# vendor/ds-harness-remote 更新历史

> 以下是按时间保留的历史记录，当前内置版本与更新步骤以 [README.md](README.md) 为准。

## 0.6.6（2027-01-02）

- 从 npm 发布包 `@blue-soda/dsh-remote@0.6.6` 替换内置包（`dist` 与本地源码构建产物一致），保留原有 `node_modules`（运行时依赖未变）。
- 替换后重新打 Android 的 `webServer` 注入补丁；`tools/test-kernel.mjs` 通过。
- 0.6.6 启用 Host/浏览器桥的 P2P（WebRTC）传输与连接状态显示；自建 Server 需同步升级到 0.6.6+，旧 Server/Client 保持 Relay。
- 模拟器 1.27.0 验证：从 1.26.1（remote 0.6.3）覆盖安装后自动升级到 0.6.6，插件页显示 v0.6.6，remote 正常加载。

## 0.6.3（2026-12-31）

- 从本机 `ds-harness-remote` 源码仓库的 `packages/plugin` 构建产物替换内置包；包含 DSH 0.4.0-rc.2 适配，并移除 Android 客户端（Android 端继续作为 Host）。
- npm 上 0.6.3 当时仍在传播（`npm view` 仍为 0.6.2），因此本版用本地 0.6.3 构建产物。
- 替换后重新打 Android 的 `webServer` 注入补丁；`tools/test-kernel.mjs` 会检查该补丁是否还在。
- 真机复核：profile 中此前通过插件管理页安装的 `@blue-soda/dsh-remote` 0.6.1 会优先于内置包加载；仅从依赖/bundles 移除仍不够，因为 `cordis.patch.yml` 的 `id: ds-harness-remote` 条目和 `node_modules/@blue-soda/dsh-remote` 目录还在。1.26.1 起 App 启动时把内置包安装/升级为 profile 的 `@blue-soda/dsh-remote` 依赖（旧版本覆盖、用户更新版本保留），并写入 `dependencies`/`bundles`，所以插件页可见且远端上报正确版本。
- 真机 1.26.1 复验：从旧 0.6.1 profile 覆盖安装后启动，自动升级为 0.6.3，插件页显示 v0.6.3 且可停用/设置，Remote 已授权在线。

## 已验证 / 未验证（2026-10-05，模拟器 community）

- ✅ 插件随 APK 出厂、被同步到设备、注册进 profile bundles；
- ✅ 引擎加载成功：日志出现
  `[dsh-remote] host identity ready {…, "server":"https://dsh.r2049.cn"}`、
  `[dsh-remote] client remote-mode identity ready {…}`；
- ⚠ 未验证完：本环境 DNS 解析不了 `dsh.r2049.cn`，所以中继连接一直
  `{"code":"CONNECTION_FAILED","retryable":true}`；客户端面板也未在界面里确认
  （需要能连通中继的环境再看一次）。
- 预期内的噪音：`CODEX_BINARY_UNAVAILABLE`（Android 上没有 Codex 二进制）。

---

> **2026-10-14 更新到 0.5.0**：`npm i @blue-soda/dsh-remote@0.5.0`（125 个包 / 6645 文件 / 64.8 MB 原始），
> 按与构建期相同的口径裁剪后入库：丢 `*.map` / `*.d.ts` / `test(s)` / `example(s)` / `docs` / `.bin`
> → **3869 文件 49.6 MB**（旧版 0.4.32 是 3577 文件 31.1 MB；体积增长来自依赖树本身变大）。
> 旧的 0.4.32 副本备份在 `.cache/vendor-old-0432/`（未入库）。

> **2026-10-14 更新到 0.5.1**：走**方式 A**（npm 发布版），国内镜像
> `https://registry.npmmirror.com/@blue-soda/dsh-remote/-/dsh-remote-0.5.1.tgz` 直接命中
> （官方 registry 作为回退，本次未用到）。做法与 0.4.31 相同：**整包替换**（除 `node_modules/`
> 外全部清掉再铺新包），因为 `package.json` 的 `dependencies` 与 0.5.0 **逐项一致**
> （`@deepseek-ai/schemastery ^3.18.4` / `qrcode ^1.5.4` / `werift 0.24.4` / `ws ^8.21.3` / `zod ^3.24.1`），
> 所以 `node_modules/` 原样保留。
> 并按本文件记录的裁剪口径（丢 `*.map` / `*.d.ts` / `test(s)` / `example(s)` / `docs` / `.bin`）
> 清理：237 → **124 文件 / 2.39 MB**（0.5.0 时为 66 文件 / 2.36 MB —— 文件数变多是因为 0.5.1 的
> `dist/` 拆得更细，体积基本持平）。
> 随包校验：重新构建后在引擎日志里确认出现 `[dsh-remote] host identity ready …`，且 payload 内
> `dshhome/profiles/web/node_modules/ds-harness-remote/package.json` 的 version = 0.5.1。

> **2026-10-14 更新到 0.5.2**：仍走**方式 A**（npm 发布版），国内镜像
> `https://registry.npmmirror.com/@blue-soda/dsh-remote/-/dsh-remote-0.5.2.tgz` 直接命中。
> `dependencies` 与 0.5.1 **逐项一致** → `node_modules/` 原样保留；整包替换 + 按口径裁剪
> （丢 `*.map` / `*.d.ts` / `test(s)` / `example(s)` / `docs` / `.bin`）后：**66 文件 / 2.25 MB**。
> 与 0.5.1 同一批处理方式，随后重新构建三个包并在模拟器验收（含"覆盖安装也能拿到新版"）。

> **2026-10-20 更新到 0.5.3**：同「方式 A」（npm 发布版），镜像
> `https://registry.npmmirror.com/@blue-soda/dsh-remote/-/dsh-remote-0.5.3.tgz` 直接命中。
> `dependencies` 与 0.5.2 **逐项一致** → `node_modules/` 原样保留；整包替换 + 同口径裁剪后
> **66 文件 / 2.26 MB**。设备侧升级路径与前两版一致：覆盖安装后**启动一次引擎**即自动同步到新版。

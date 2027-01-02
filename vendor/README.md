# vendor/ —— 构建期内置的 DSH 插件

这里放**要随 APK 一起出厂**的 DSH 插件（设备端不联网安装）。

与 `dsh-patches/overlay/` 的区别：
- `dsh-patches/changes/` 保存上游代码差异，`overlay/` 放 Android 新增文件；
- `vendor/` —— **新增**一个插件包（连它的运行时依赖一起带上）。

## 当前内置

| 插件 | 版本 | 来源 | 说明 |
|---|---|---|---|
| `ds-harness-remote` | **0.6.6** | `@blue-soda/dsh-remote`（npm 发布包） | 远程访问 Host 插件；0.6.3 起客户端为桌面 / 浏览器 PWA，Android 端作为 Host；0.6.6 启用 Host/浏览器桥的 P2P（WebRTC）传输。自带 `dist/index.js`、`dist/client.js`、`dist/client.github.js`；`node_modules/` 内含 `@deepseek-ai/schemastery`、`qrcode`、`werift`、`ws`、`zod` 等运行时依赖。 |

历史更新记录（含 0.4.x–0.6.x 的踩坑与校验）见 [HISTORY.md](HISTORY.md)。

## 目录约定

当前内置使用 **npm 发布版扁平布局**，不要把本地仓库的 `packages/plugin/` 布局直接拷进来：

```
vendor/ds-harness-remote/       # 就是 npm 包根（package.json 在这一层）
  package.json
  dist/ bin/ locale/            # dist/index.js 是入口，dist/client*.js 是 Web 客户端
  cordis.patch.yml dsh-plugin.json public.d.ts README.md LICENSE
  node_modules/                 # 运行时依赖，自带齐全
```

`android-app/build.sh` 会把它整棵拷到
`staging/dshhome/profiles/web/node_modules/<插件名>`。

⚠ **必须放 profile 的 node_modules**：实测 bundle 名是从 profile 解析的
（`dsh plugin add` 也是装到那儿）；放到 DSH 树里引擎会报
`<插件名> (<插件名>): failed to import`。

App 侧在引擎启动前把内置包复制到 profile 的 `node_modules/@blue-soda/dsh-remote`（已装版本更旧或缺失时用内置版本覆盖，用户安装的更新版本保留），并把 `@blue-soda/dsh-remote` 写入 `profiles/web/package.json` 的 `dependencies` 与 `dsh.profile.bundles`（见 `MainActivity.ensureDefaultRemoteInstalledSync`）——这样 remote 会出现在 DSH 插件页并可管理，而不只是作为不可见的 bundle 挂在 profile 里。

## Android 兼容改动

内置 remote 的 `dist/index.js` 在 Web 模式注入依赖中显式等待 `webServer`。DSH 0.3.0 候选版的 connection 可能先于 WebServer 就绪，提前注册路由会导致 status 返回 405；DSH 0.4 起 `connection.rpc.handle` 更要求 WebServer 已存在，缺少这项注入会在启动时报 `connection: RPC channels require a WebServer`，同时 remote 控制接口返回 405。

用户通过插件管理页安装/升级的 `@blue-soda/dsh-remote`（例如 0.6.1）不经过 vendor，不带这项补丁。`MainActivity.patchInstalledRemotePlugin` 会在引擎启动前，对 `profiles/web/node_modules` 下的 `@blue-soda/dsh-remote`、内置 `ds-harness-remote` 以及 pnpm 存储目录做幂等的单行注入补丁（保留原文件为 `index.js.dsh-android-orig`），不改变插件版本。更新 vendor 后仍需确认内置 `dist/index.js` 已带补丁，并检查 `dshhome/logs/plugins.log` 不出现 `RPC channels require a WebServer`，remote 状态接口不再持续 405。

## 为什么不用运行时 `dsh plugin add`

维护者要求 Android 版默认就装好 `ds-harness-remote`（等价于
`dsh plugin --profile web add @blue-soda/dsh-remote`）。实测这条运行时装的路
在 Android 上有多处坑：

1. `git ls-remote` 在 payload 里报 `Error running …/payload/bin/git: Unable to get realpath of git`
   （该字符串不在 git 二进制里，`git --version` / `git-remote-https` 单独跑都正常 → Android/Termux 执行层问题）；
2. pnpm 对 `github:` 规格默认走 **ssh**（`git+ssh://git@github.com/…`），Android 上没 ssh key 必失败；
3. 该插件是 git-hosted，安装时要跑 `prepare` 构建，pnpm 会拦下来要求先在
   `profiles/web/pnpm-workspace.yaml` 写 `allowBuilds`。

所以改成构建期内置：在能联网的机器上装/拉好，产物直接打进 payload。

## 更新步骤

更新前先确认目标版本的 `package.json` 里 `files` 清单；内置只保留清单中的运行时文件，源码、测试、`*.map`、`*.d.ts` 等不进包。

### 方式 A：npm 发布版（推荐）

```bash
# 1) 下载并解出包
curl -L -o /tmp/dsh-remote.tgz \
  https://registry.npmjs.org/@blue-soda/dsh-remote/-/dsh-remote-<版本>.tgz
rm -rf /tmp/npm && mkdir -p /tmp/npm
tar -xzf /tmp/dsh-remote.tgz -C /tmp/npm

# 2) 整包替换，保留 node_modules（依赖清单变了再重装）
find vendor/ds-harness-remote -mindepth 1 -maxdepth 1 ! -name node_modules -exec rm -rf {} +
cp -a /tmp/npm/package/. vendor/ds-harness-remote/

# 3) 重打 Android 的 webServer 注入补丁（幂等）
sed -i 's/ctx.inject(\["settings", "connection", "typertGateway"\], activateWhenCarrierReady);/ctx.inject(["settings", "connection", "webServer", "typertGateway"], activateWhenCarrierReady);/' \
  vendor/ds-harness-remote/dist/index.js
grep -F 'ctx.inject(["settings", "connection", "webServer", "typertGateway"], activateWhenCarrierReady);' vendor/ds-harness-remote/dist/index.js
```

依赖清单变化时，在 `vendor/ds-harness-remote` 下执行
`npm install --omit=dev --ignore-scripts --no-audit --no-fund`，再清理 `*.map` / `*.d.ts` / 测试目录。

### 方式 B：本地仓库构建（未发布版本）

从 `ds-harness-remote` 源码仓库构建 `packages/plugin` 后，按 npm 发布版布局铺包：

```bash
# 在 ds-harness-remote 仓库中先构建 packages/plugin（按其 README / pnpm 脚本）
find <本仓库>/vendor/ds-harness-remote -mindepth 1 -maxdepth 1 ! -name node_modules -exec rm -rf {} +
cp -a packages/plugin/{bin,dist,locale,cordis.patch.yml,dsh-plugin.json,public.d.ts,README.md,LICENSE,package.json} \
  <本仓库>/vendor/ds-harness-remote/
# 如果依赖清单变化，再按方式 A 的说明重装 node_modules
```

铺包后同样执行上面的 `sed` 补丁步骤。不要把 `packages/plugin/src`、`tests` 或根 `index.js` 混入 vendor。

### 更新后检查

1. `bash tools/build-apk.sh`（或对应模拟器/发版脚本）。
2. 引擎日志出现 `[dsh-remote] host identity ready …`，且无 `failed to import`。
3. `dshhome/logs/plugins.log` 不出现 `RPC channels require a WebServer`。
4. 插件管理页显示预期版本；remote 状态接口不再持续 405。
5. `node tools/test-kernel.mjs`，并检查 `tools/overlay-drift.sh` 与 `tools/check-doc-links.sh`。

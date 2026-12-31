# Android 适配

上游 DSH 由 [npm 锁文件](../android-app/kernel/package-lock.json) 安装。仓库只保存 Android 改动和新增文件。

| 位置 | 作用 |
|---|---|
| `changes/` | 每个修改过的 JS 文件一份 unified diff。路径相对于内核的 node_modules，后缀为 .patch |
| [upstream.json](upstream.json) | DSH 版本、每个目标文件应用前后的 SHA-256 |
| `overlay/lib/` | 上游缺少的 sharp 兼容层和 Android node-pty 包 |
| [overlay-additions.txt](overlay-additions.txt) | 允许新增的路径和整包目录 |
| [apply.mjs](apply.mjs) | 使用锁文件中的 diff 模块应用补丁，替换 Android node-pty / sharp 兼容层，并注册 plugins 目录下的 Android 工具 |

构建先在内存中验证全部差异及哈希，再写入 staging。碰到未知的上游内容或补丁输出就停止。对已完成的树重复执行会跳过相同改动。前端样式和脚本由 [inject.sh](../mobile-patch/inject.sh) 单独注入。内置 remote 是独立的 web profile 插件，见 [vendor 说明](../vendor/README.md)。

## 修改已有补丁

在仓库根目录执行。先构建一遍，再只编辑 staging 中需要调整的已登记 JS。准备独立的未打补丁内核目录，避免两棵树混用。

```bash
bash tools/build-apk.sh --emulator --no-emu-libs
bash tools/fetch-kernel.sh .cache/clean-kernel
# 编辑 android-app/staging/dshroot/lib/node_modules 下的目标文件后
python3 tools/overlay-recapture.py --write --upstream .cache/clean-kernel
bash tools/build-apk.sh --emulator --no-emu-libs
bash tools/overlay-drift.sh
node tools/test-kernel.mjs
```

重生成工具会校验干净树哈希，拒绝写回空补丁并先备份。新增文件直接在 overlay 中维护。构建时 BuildVariant 从 changes、overlay 和 plugins 目录生成随包覆盖前缀。设备端对独立测试目录应用补丁可使用 `sh dsh-patches/apply.sh <dshroot/lib>`，该命令会替换 node-pty 和插件副本。

## 升级内核

1. 升级前保留旧版干净树和补丁结果。按[依赖说明](../android-app/kernel/README.md)更新版本和锁，在新目录执行冻结安装。
2. 对比新旧上游。逐项检查包名、导入、导出和带哈希的文件名。用新树作基线，保留上游新增的接口及行为。当前独占创建逻辑在 dsh-util-file-operations，进程检查在 dsh-subprocess-local 的 runner-launch 文件中。
3. 将复核过的改动移植到新树副本。更新 upstream.json 版本、目标路径及 upstream 哈希。新增目标先创建对应 .patch 文件，android 哈希可暂留空。用上面的 --write 命令重生成差异和 android 哈希。
4. 重建并运行测试，尤其检查 Web 登录页、终端、remote 和旧版本覆盖安装。详见[测试说明](../docs/TESTING.md)。

## 平台限制

Android 缺少上游原生 flock，当前使用空锁。同一个 DSH_HOME 只能由一个引擎进程写入。图片处理使用 JS 兼容层，无法提供全部原生 sharp 转码能力。

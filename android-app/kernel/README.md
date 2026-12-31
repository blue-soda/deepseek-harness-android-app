# Android 内核依赖

`package.json` 中的 `@deepseek-ai/dsh` 是唯一根依赖。构建机通过 `tools/fetch-kernel.sh` 执行 npm ci，目标为 Android ARM64，跳过安装脚本、开发依赖与可选依赖。脚本逐包检查官方 registry 地址和 SHA-512 完整性字段，再由 npm 校验下载内容。

```bash
# 从仓库根目录取一份未打补丁的树。输出目录应为空。
bash tools/fetch-kernel.sh .cache/clean-kernel
# 强制重建 tar 缓存
DSH_KERNEL_REFRESH=1 bash tools/fetch-kernel.sh .cache/fresh-kernel
```

升级先保存旧版干净树，再改 pin，更新锁并复查第三方版本变化。以下命令在本目录执行。

```bash
npm install --os=android --cpu=arm64 --ignore-scripts --omit=optional --no-audit
npm dedupe --os=android --cpu=arm64 --ignore-scripts --omit=optional --no-audit
```

检查内核的 `engines.node` 与 Android 随包 Node 是否匹配。将 Android 改动移植到新基线，见[补丁说明](../../dsh-patches/README.md)。不要提交本地 node_modules。

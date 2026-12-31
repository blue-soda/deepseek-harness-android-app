# 社区版发布与验收

## 本地准备

1. 在 `android-app/AndroidManifest.xml` 更新 versionName 并递增 versionCode。构建时追加 `-community`。同步更新 `CHANGES.md`，写明 DSH 是否为预发布版。
2. 执行[构建检查](BUILD.md)及[模拟器回归](TESTING.md)，保留实测环境和未覆盖项。
3. 在仓库根目录运行以下命令。发布脚本只构建本地文件。

```bash
bash tools/build-release.sh
(cd .cache/out && sha256sum -c DeepSeekHarness*.apk.sha256)
```

每个 APK 附有 `.apk.sha256` 和 `.apk.build-info.txt`。确认版本、包名、签名指纹、输入版本和工作区状态。构建信息可能有本机路径，公开前检查。仅选当前版本，目录可能保留历史包。

| 文件名末尾 | 用途 |
|---|---|
| `-arm64.apk` | ARM64 真机，默认形象 |
| `-arm64-original-look.apk` | ARM64 真机，原版形象 |
| `-x86_64.apk` | 支持 ARM 转译且已补库的测试模拟器 |

## 验收后发布

先确认源码已提交且目标标签指向实际构建提交。若构建信息为 modified，请从已确认的提交重新构建并验证。GitHub Release 草稿应包含三包、对应校验文件、更新说明、验证范围和已知限制。DSH 候选版建议勾选 Pre-release。检查草稿中的文件与本地哈希一致后再公开。

手动 Actions 工作流仅生成构建产物。旧脚本 `tools/release-upload.sh` 会操作远端资产并发布，不能用于本地验收。

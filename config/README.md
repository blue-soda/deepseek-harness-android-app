# Android 运行配置

构建会把 [cordis.patch.yml](cordis.patch.yml) 写到 `files/payload/dshhome/cordis.patch.yml`。DSH 自动加载这个文件，无需再传 `--patch`。Web profile 里的同名文件单独保存用户设置。修改首行版本标记时同步检查 MainActivity 的 `PATCH_CONFIG_MARKER`。

- 保留 sandbox 服务供工作流使用。禁用 bash-sandbox、pwsh-sandbox 和会话日志下载按钮，注册 bash-local、五个 Android 工具插件并启用 plugin-manager。
- 默认使用 `danger-full-access` 和 `approval: never`。本地 Bash 受 Android 应用权限限制，无法提供桌面版的文件系统隔离。请只在可信工作区使用，按需授予 Shizuku、Root 或无障碍权限。
- [mirrors.env](mirrors.env) 配置 npm、PyPI 和 GitHub 镜像。Termux Node 与 ICU 的版本和 SHA-256 见 [install-android-node.py](../tools/install-android-node.py)。
- [runtime-tools-files.txt](runtime-tools-files.txt) 记录模拟器包需要排除的 ARM64 工具和库。

# scripts/ — 打包、对齐补丁与更新器资产

本目录对应安装后的 `/usr/lib/deepseek-harness/` 与 `/usr/bin/dsh-updater` 内容；`build-deb.sh` 以其所在目录为 `SELF_DIR` 读取这些资产，因此可直接用于从源码复现构建。脚本中不含任何账号/本机路径；运行时会自动探测构建用户与目录（可用 `/etc/deepseek-harness/auto-updater.local.conf` 覆盖，示例见 `auto-updater.local.conf.example`）。

| 文件 | 作用 |
|---|---|
| `build-deb.sh` | 从上游 tag/分支构建 Linux `.deb`：checkout → 应用 `parity-linux.patch`（失败 `--3way` → 中止，除非 `DSH_ALLOW_UNPATCHED=1`）→ 全量编译/测试 → 封装 deb（含 postinst/postrm、桌面项、AppArmor、systemd、CUA 插件、更新器资产） |
| `parity-linux.patch` | 14 个上游文件的 Linux 对齐补丁（标题栏/WCO、托盘、CLI 管理、`dsh://`、快捷键运行时、更新体验、文件定位、CUA 自动注册、`flashFrame` 等）；以官方 tag `dsh-v0.3.0-rc.2` 为基线 |
| `auto-updater.sh` | 自动更新核心：检测 tag/master → 构建 → defer/立即安装 → 停止/重启桌面应用（含锁 fd 9 关闭与自愈） |
| `updater-env.sh` | 可移植环境：自动探测构建用户/路径；系统缺 Node/pnpm 或版本不符时回退应用内置 Electron-as-Node 24.22.3 + pnpm 11.28.5；提供桌面更新通道读写 helper |
| `resolve-upstream.mjs` | 解析上游 tag/master 与已安装 `build-info.json`（`tags/commits`、`updateAvailable`、`reason`） |
| `dsh-updater` | 用户/管理 CLI（安装到 `/usr/bin/dsh-updater`）：`status/check/update/apply-now/channel/log/help` |
| `auto-updater.conf.default` | `/etc/deepseek-harness/auto-updater.conf` 默认配置模板 |
| `auto-updater.local.conf.example` | 机器专有覆盖示例（实际文件放 `/etc/deepseek-harness/auto-updater.local.conf`） |
| `post-update-verify.sh` | 更新后验证脚本（root 运行）：版本、pending、主进程 fd9、锁 holders、`flock`、后续 `apply-now`、崩溃报告、ydotoold；输出到 `$VERIFY_OUT`（默认 `/tmp/deepseek-harness-post-update-verify.txt`） |
| `linux-cua-plugin/` | Vendored `dsh-plugin-linux-computer-use@0.8.1`（MIT；含 `LICENSE`、`linux-computer-use-prep.sh`；保留上游元数据并适配 Linux bundle 默认启用 MCP） |

## 复现构建（概要）

前置：Ubuntu 24.04+ / 26.04、`git`、`build-essential`、`musl-tools`、`bubblewrap`、`poppler-utils`、Electron 构建所需系统库、Node `^24.22.3 || >=26.13.1` 与 pnpm 11.28.5（或由 `updater-env.sh` 回退内置运行时）、可访问 GitHub。

```bash
# 准备脚本与资产（等价于安装后的 /usr/lib/deepseek-harness）
sudo mkdir -p /usr/lib/deepseek-harness
sudo cp -a scripts/. /usr/lib/deepseek-harness/
sudo install -m 0755 scripts/dsh-updater /usr/bin/dsh-updater

# 获取上游源码（示例）
git clone https://github.com/deepseek-ai/deepseek-harness.git ~/deepseek-harness
cd ~/deepseek-harness

# 从官方 tag 构建（输出路径与构建日志见输出）
sudo /usr/lib/deepseek-harness/build-deb.sh \
  --checkout dsh-v0.3.0-rc.2 --tag dsh-v0.3.0-rc.2 \
  --channel release --skip-fetch
```

- 构建耗时约 7–11 分钟；产物默认在 `DEB_OUTPUT_DIR`（可配置），并附带 `build-info.json`、`build-info-upstream.json`。
- 修改补丁后可用 `DSH_ALLOW_UNPATCHED=1` 仅做官方源码对照构建（会丢失 Linux 对齐，不推荐发布）。
- 更新器/本地覆盖：`/etc/deepseek-harness/auto-updater.conf` 由包安装；`auto-updater.local.conf` 放机器专有路径/用户。计时器 `deepseek-harness-updater.timer` 每 4 小时触发。

> 这些脚本在 `/usr/lib/deepseek-harness/` 下以 root 运行；请先阅读 README 的安全说明与 `docs/PARITY-REPORT.md`。

# 发布到 GitHub 指南（维护者）

本目录（`github-release/`）是可直接推送到 GitHub 的仓库内容；**297 MB 的 `.deb` 不要 `git add`**（超过 GitHub 单文件 100 MB 限制），应作为 GitHub Release 附件上传。

## 目录结构

```text
github-release/
├── README.md                 # 项目主文档（发布后 GitHub 首页）
├── LICENSE                   # 本仓库脚本/文档/补丁的 MIT 许可
├── NOTICE.md                 # 上游、第三方插件与商标声明
├── SHA256SUMS                # 安装包与公开报告的校验和（发布用）
├── .gitignore
├── screenshots/              # README 使用的脱敏截图（无个人账号/会话信息）
├── docs/
│   ├── PARITY-REPORT.md      # Linux 与 Windows 1:1 对齐与验证报告（公开版）
│   ├── POST-UPDATE-VERIFY.txt# 更新后实机验证输出
│   ├── PUBLISHING.md         # 本文件
│   └── RELEASE-NOTES.md      # Release 说明模板
└── scripts/                  # 打包/更新器/补丁/CUA 插件等可复现资产
    ├── build-deb.sh、auto-updater.sh、updater-env.sh、resolve-upstream.mjs、dsh-updater
    ├── auto-updater.conf.default、auto-updater.local.conf.example
    ├── parity-linux.patch
    ├── post-update-verify.sh
    └── linux-cua-plugin/     # vendored MIT 插件（含 LICENSE）
```

> 桌面上的内部验收报告（含验证机路径/流程）**未放入本仓库**，已重写为脱敏公开版 `docs/PARITY-REPORT.md`。

## 发布前检查清单

1. **个人信息扫描**（确保无意泄露用户名/主目录/凭据；以下应无匹配）：
   ```bash
   grep -rniE '/home/[a-z0-9_-]+|sudo-password|\.crash' . --exclude='*.deb' --exclude-dir=.git
   ```
   结果应为空；`screenshots/` 已遮挡账号区域。
2. **校验和**：发布用 `SHA256SUMS` 只包含安装包一行（与 Release 附件一致）。验证时把最终 `.deb` 放在 `SHA256SUMS` 同目录（或在桌面目录执行）：
   ```bash
   cd github-release
   cp "../deepseek-harness_0.3.0~rc.2+git20261215.061031.6cd7b9d_amd64.deb" deepseek-harness_0.3.0.rc.2+git20261215.061031.6cd7b9d_amd64.deb   # 仅本地校验，勿提交
   sha256sum -c SHA256SUMS
   rm -f deepseek-harness_*.deb
   ```
   期望 SHA-256：`c2efb66cb4fc2980f329c5dde6c52efc2c66401142c2f5ed197734b82e5177e3`。
3. **内容一致性**：确认 `README.md`、`docs/PARITY-REPORT.md` 与包内 `build-info.json`（`upstreamTag=dsh-v0.3.0-rc.2`、`commit=6cd7b9d`）一致；如重新构建，同步更新版本号、哈希、截图与报告。
4. **品牌/商标**：本仓库是**非官方社区 Linux 打包版**。上游代码为 MIT，但 DeepSeek 名称/鲸鱼标识可能受商标与品牌规范约束（见上游 `BRAND_GUIDELINES.md`）。README 与 Release 必须显著标明“非官方、与 DeepSeek AI 无隶属/背书关系”，并建议在公开大规模分发前确认上游品牌使用要求。
5. **第三方许可**：`scripts/linux-cua-plugin/` 为 MIT 第三方插件（附 `LICENSE`）；保留 `NOTICE.md` 与上游 MIT 声明。
6. **不要提交**：`*.deb`、`*.AppImage`、`node_modules/`、本地 `/etc/deepseek-harness/auto-updater.local.conf`、`~/.dsh/` 内容、任何账号/会话/日志；`.gitignore` 已覆盖 `*.deb` 等。

## 创建仓库并推送

```bash
cd github-release
git init -b main
git add .
git commit -m "DeepSeek Harness Linux desktop package v0.3.0-rc.2 (build 6cd7b9d)"
git remote add origin git@github.com:<OWNER>/<REPO>.git
git push -u origin main
```

目标仓库：`2415254816-creator/deepseek-harenss-Ubuntu-linux`（公开；沿用用户创建的仓库名）；建议 Description：
> Unofficial Linux desktop (.deb) build of DeepSeek Harness v0.3.0-rc.2 with Windows-parity UI, Linux Computer Use, and self-hosted updater.

建议 Topics：`deepseek-harness`、`deepseek`、`linux`、`ubuntu`、`debian`、`wayland`、`electron`、`ai-agent`、`computer-use`、`dsh-plugin`。

## 创建 Release 并上传安装包

Tag 建议：`linux-v0.3.0-rc.2.6cd7b9d`（与 deb 内 `6cd7b9d` 一致；以后每次重建递增）。

```bash
gh release create linux-v0.3.0-rc.2.6cd7b9d \
  "/home/<you>/Desktop/deepseek-harness_0.3.0~rc.2+git20261215.061031.6cd7b9d_amd64.deb" \
  "/home/<you>/Desktop/github-release/SHA256SUMS" \
  --title "DeepSeek Harness Linux 桌面版 0.3.0-rc.2（build 6cd7b9d）" \
  --notes-file docs/RELEASE-NOTES.md
```

或网页操作：**Releases → Draft a new release → 选择/创建 tag → 上传 `.deb` 与 `SHA256SUMS` → 粘贴 `docs/RELEASE-NOTES.md` 内容 → Publish**。

- GitHub Release 单个附件上限 2 GB，297 MB 可直接上传。
- 上传后，README 中的 `../../releases/latest` 链接即可用；`../../releases/download/linux-v0.3.0-rc.2.6cd7b9d/<deb 文件名>` 指向具体附件（若 tag 改名需同步 README）。**注意**：GitHub 会把附件名中的 `~` 改为 `.`（`0.3.0.rc.2+...`）；`SHA256SUMS`、README 安装命令与 Release 说明必须使用规范化后的附件名（或通配符 `deepseek-harness_*.deb`），上传后以页面实际下载名为准。
- `docs/RELEASE-NOTES.md` 已预填 `2415254816-creator/deepseek-harenss-Ubuntu-linux`；若改用其它仓库名，请同步替换（`sed -i "s#2415254816-creator/deepseek-harenss-Ubuntu-linux#<OWNER>/<REPO>#g" docs/RELEASE-NOTES.md`）。`README.md` 使用仓库相对链接，GitHub 自动解析，无需修改。
- 也可同时上传 `docs/PARITY-REPORT.md` 作为 Release 附件，方便只下载发布页的读者。

## 发布后验证

1. 打开仓库首页：截图能正常显示（`screenshots/...` 相对路径）；README 的下载链接指向 Release。
2. 从 Release 下载 `.deb` 与 `SHA256SUMS` 到干净目录：`sha256sum -c SHA256SUMS` 应 OK。
3. 在一台干净 Ubuntu 上按 README 安装、启动、开启 CUA、检查更新（至少 `dsh-updater check`）。
4. 确认页面无个人路径/账号；`git log --stat` 无 `.deb` 被提交。
5. 后续更新：上游新 tag 发布后，按 README 的“从源码构建”重新构建 → 更新 `README.md`/`docs/PARITY-REPORT.md`/`SHA256SUMS` → 打新 tag 与新 Release；**不要移动已发布的旧 tag**。

## 备选：仅发布 Release 不建仓库

如果暂时不想公开仓库，也可只创建 GitHub Release（仍建议保留一个最小仓库承载 README 与脚本，便于他人复现与审计）。`docs/PARITY-REPORT.md` 与 `scripts/` 的公开有助于建立信任，但不包含任何凭据或用户数据。

## 需要维护者确认的事项

- DeepSeek 品牌/鲸鱼标识在非官方再分发中的使用是否合规（建议发布前阅读上游 `BRAND_GUIDELINES.md`，必要时在 README/Release 首屏加更醒目的“非官方”声明或改用中性名称/图标）。
- 是否接受社区 Issue/PR；本包仅做 Linux 桌面打包与对齐，上游功能问题应引导至上游仓库。
- 自动更新器会以 root 编译上游源码并安装 `.deb`；如需更保守策略，可在 README 建议用户关闭 timer（`sudo systemctl disable --now deepseek-harness-updater.timer`）或仅使用 `dsh-updater check`。

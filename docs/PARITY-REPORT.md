# Linux 与 Windows 1:1 对齐及验证报告

本文记录本 Linux 桌面发行版相对 Windows 原生 DeepSeek Harness 的对齐范围、实现方式、验证证据与**已知差异**。配套主文档见 [`../README.md`](../README.md)。

- **基线**：上游官方 tag `dsh-v0.3.0-rc.2`（commit `3c8592f5417a5cb74e52832ac656260f3a3b58ee`）
- **最终构建**：`0.3.0~rc.2+git20261215.061031.6cd7b9d`（本地提交 `6cd7b9db079a602d17db286174f1108e8825dec6`）
- **安装包**：`deepseek-harness_0.3.0.rc.2+git20261215.061031.6cd7b9d_amd64.deb`（GitHub Release 附件名；`~` 被规范化为 `.`，包内 `debVersion` 仍为 `0.3.0~rc.2+...`；297 MB；SHA-256 `c2efb66cb4fc2980f329c5dde6c52efc2c66401142c2f5ed197734b82e5177e3`）
- **补丁**：`scripts/parity-linux.patch`（14 个上游文件；相对官方 tag 干净应用）
- **验证环境**：Ubuntu 26.04、GNOME 50.1、Wayland（X11 下通过 Xvfb + openbox 做整窗/原生按钮/对话框测试）、Electron 44.11.5、内置 Node 24.22.3 / pnpm 11.28.5、amd64。

> 说明：上游 `master` 当前比 `dsh-v0.3.0-rc.2` 领先 40 个提交（connector、pi-ai、UI 修复等）；本包默认**只跟踪官方 tag**，不包含这 40 个提交。切到“开发版/夜版”通道才会跟踪 `master`。

---

## 1. Windows 行为对齐清单

| # | Windows 行为 | Linux 实现 | 验证 |
|---|---|---|---|
| 1 | 官方品牌与标题，无“本地构建”标识 | 以 `--profile official` + `DSH_DESKTOP_OFFICIAL_CLIENT_PROFILE=1` 构建，标题 `DeepSeek Harness` | 截图 `screenshots/main-window.png`、`screenshots/welcome.png` |
| 2 | 隐藏系统标题栏 + 40px 自绘 caption（应用/编辑菜单）+ 窗口最小化/最大化/关闭 | 复用 Windows caption：`titleBarStyle:'hidden'` + `titleBarOverlay`（40px、主题色）、`data-windows-titlebar`、WCO 原生按钮、菜单与全屏同步 | 截图 `screenshots/app-menu.png`；X11 实测最大化/还原/最小化/关闭 |
| 3 | 窗口/任务栏图标与桌面项匹配 | `desktopName=deepseek-harness.desktop`；Wayland app_id / X11 `WM_CLASS=deepseek-harness`；`.desktop` 的 `StartupWMClass`；64px 鲸鱼窗口图标 | `xprop`: `WM_CLASS = "deepseek-harness","deepseek-harness"`、`_NET_WM_ICON = Icon (64 x 64)` |
| 4 | 系统托盘 + 恢复 + 打开/退出 | `DesktopTray` 在 Linux 创建 StatusNotifierItem；`Activate` 恢复隐藏窗口 | 实测 DBus 调用与窗口 map 状态 |
| 5 | 首次关闭提示 + 关闭到托盘 | `DesktopBackgroundNotice`；确认后写 `background-close-confirmed` 并隐藏；之后关闭直接进托盘 | 实测 `IsViewable → IsUnMapped → marker → Activate → IsViewable` |
| 6 | 无托盘时不能把窗口藏到不可恢复处 | 无 tray 时关闭窗口=正常退出；不安装首次关闭提示；AppIndicator 依赖写入 `Depends` | 代码分支 + 依赖表 |
| 7 | Windows 快捷键运行时（组合键、二段键、优先级、键帽、快捷键编辑器） | Linux desktop 映射 `desktop:windows` / schemaVersion 2 / 原生键盘路由；Web 端仍保持 Linux 语义 | `Ctrl+,` 等 X11 实测；代码见补丁 |
| 8 | 编辑右键菜单随界面语言本地化 | Linux 同样映射 Electron role 标签 | 代码分支 |
| 9 | 原生目录选择器 + 文件关联 | `zenity`、`libglib2.0-bin`（gio）进 `Depends` | `dpkg-deb -I` |
| 10 | `dsh://` 自定义协议 | `setAsDefaultProtocolClient('dsh')` + `/etc/xdg/mimeapps.list`（postinst 幂等写入，postrm 清理）；`dsh://open` 聚焦已有实例 | `xdg-mime query default`、`xdg-open dsh://open` |
| 11 | 应用菜单“管理 dsh 命令…” | 用户级 `~/.local/bin/dsh`；安装/修复/移除与 Windows 一致；**不预装全局 `/usr/bin/dsh`**，旧包遗留链接自动清理；卸载清理用户级链接与所有权记录 | 实测安装/移除与 `dsh --version` |
| 12 | 文件管理器中定位并选中 | 优先 `org.freedesktop.FileManager1.ShowItems`，失败回退 `xdg-open` 父目录 | 代码 + 验证机 FileManager1 存在 |
| 13 | 应用内检查更新 | 菜单/设置/侧栏角标统一调用 `dsh-updater check`；检查中状态/并发合并/本地化结果；可用时侧栏“新版本”角标 | 截图 `screenshots/update-check.png`；可用版本的角标实测 |
| 14 | 更新通道切换 | 正式版 → `release`（官方 tag）；开发/夜版 → `master`；持久化 settings；CLI `dsh-updater channel` 同步 | 切“开发版”写入 settings、后续检查 target 为 master；无报错 |
| 15 | 后台自动检查更新 | 启动/聚焦/恢复时静默 `dsh-updater check`；发现新版本更新侧栏角标；失败静默 | 实测切开发版后自动出现角标 |
| 16 | 更新完成自动重启并唤起 | `apply-now` 重启并传 `--updated`；主进程执行 `moveTop/focus` | 日志 `桌面应用已重新启动`；进程 `--updated` |
| 17 | 外部编辑器/文件打开、剪贴板、通知、麦克风、拖拽、登录 Shell 环境 | 上游跨平台实现；Linux 侧 `open-in-app` 支持 filemanager/VS Code/Cursor/Zed 等 | 上游代码 + 系统工具实测 |
| 18 | 欢迎窗口 | 隐藏 caption + 42px overlay + 主题近似底色；600×700；官方品牌；登录/API Key/稍后配置 | 截图 `screenshots/welcome.png`；WCO `visible=true`、524×42 |
| 19 | 后台更新通知 | `libnotify-bin`（`notify-send`） | 依赖表 + 更新器通知 |
| 20 | 本地归档/回滚 | 保留最近 3 个 `.deb` 与 `latest` 链接 | 更新器实现 |

## 2. Linux 专有实现与替代方案

### 2.1 Computer Use（桌面自动化）

- **原因**：上游内置 CUA 只有 macOS/Windows provider；`cua.patch.yml` 在 Linux 禁用 `ui-cua`。上游实验路径 Cua Driver 在 GNOME 50.1 上 `wayland_backend=fail`、`surface_identity_unproven`，不可用。
- **方案**：随包内置社区 MIT 插件 [`dsh-plugin-linux-computer-use`](https://github.com/BeiningCheng/dsh-plugin-linux-computer-use) `0.8.1`（`scripts/linux-cua-plugin/`，保留 LICENSE/README/CHANGELOG）。
  - 能力：xdg-desktop-portal 截屏（首次授权后可静默）、AT-SPI2 UI 树/引用操作、`/dev/uinput` 鼠标键盘、`wl-clipboard`、窗口列表/激活、等待/观察、进程、gsettings、通知、显示器信息等；本包实测注册 **35 个 `mcp__linux__*` 工具**，另有 `linux_mcp_doctor` 诊断。
  - **默认关闭**：首次启动只为 profile 写入依赖与 `node_modules` 链接（`.linux-cua-seeded`），不加入默认 bundles，与 Windows CUA 默认关闭一致。开启方式：**设置 → 插件 → Ubuntu 桌面自动化 (Computer Use)**。
  - postinst 自动准备系统：`/etc/udev/rules.d/60-uinput.rules`（uaccess/input 组）、当前用户 `/dev/uinput` ACL、`/usr/local/bin/dsh-linux-desktop-mcp`（优先用户同步副本，回退包内 server）、相关依赖。**不安装 `ydotoold` systemd 单元**（uinput 为主路径；避免该单元在 `/run` 下的 socket 权限问题）。
  - 验证：`linux-computer-use-prep.sh --verify` → `input injection: READY`；`--selftest` → AT-SPI 12 apps、键位绑定、portal/GStreamer 正常；真实会话中 `mcp__linux__window_list` 返回窗口、`mcp__linux__desktop_status` 返回 `input.ready=true`、`a11y.reachable=true`。

### 2.2 Office 只读预览

- Windows/macOS 原生预览依赖 shared-texture/frame-forwarding 原生扩展；上游仅构建 darwin/win32，Linux 无该原生栈。
- Linux 上实验性开关保留（Windows 默认也关闭），开启后**静默回退**：DOCX/PPTX → PDF 预览；XLSX/XLS → 表格查看器。无报错；但**没有**引擎级原生渲染、幻灯片放映、原生选择/缩放。
- 文档读写、格式转换、PDF/图片渲染与重算不依赖该预览链路，Linux 运行时冒烟测试已通过（DOCX/XLSX/PPTX → PDF、图片渲染、转换与重算）。

### 2.3 沙箱与 Shell

- Linux 默认 `tool-bash`（Windows 默认 `tool-pwsh`）；依赖 Windows PowerShell 专有语法的外部脚本需改写为 Bash。
- Linux 沙箱为 `bubblewrap` + 包内 `landlock-run`，实测 **full** 强制，支持额外可写根；`bubblewrap` 已加入 `Depends`。Windows 的 `sandbox-windows-acl` 为 partial（不限制读、受硬链接影响、额外可写根对 Shell 不生效）。Linux 侧安全边界更强，但平台能力不同，不能直接比较“功能相同”。

### 2.4 自动更新器

- 官方 Windows 使用 electron-updater 签名增量包 + Authenticode + 可选强制更新；本包为**自托管源码编译更新器**（`dsh-updater` + `/usr/lib/deepseek-harness/` 脚本 + systemd timer）：
  - 默认每 4 小时（或手动）检查上游；`release` 通道跟踪官方 tag `dsh-v*`，`master` 通道跟踪主干。
  - 流程：checkout 目标 → 应用 `parity-linux.patch`（正常 apply → 失败尝试 `--3way` → 仍失败则**中止并保留当前版本**并通知；紧急回退可 `DSH_ALLOW_UNPATCHED=1`）→ 全量编译/测试/打包（约 7–11 分钟）→ defer 排队或立即安装 → 关闭旧应用（主进程 TERM → 2 秒未退则 SIGKILL，避免 apport 18 秒转储与单实例竞态）→ 等待进程退出 → `apt-get install --allow-downgrades` → 释放更新锁 → 重启（`--updated`）并校验/重试。
  - 更新锁使用 flock；子进程 `9>&-` 关闭 fd，避免泄漏给常驻桌面进程；若旧版桌面进程仍持锁，`lock_held_only_by_desktop_app` 仅在确认持锁者全为 `/opt` 桌面进程时清理陈旧锁，真正并发任务仍跳过。
  - 版本号：`+git<UTC YYYYMMDD>.<UTC HHMMSS>.<short>`，同日重建单调递增；**无签名、无强制更新、无增量包**。
  - 配置：`/etc/deepseek-harness/auto-updater.conf`（包默认）+ `/etc/deepseek-harness/auto-updater.local.conf`（机器覆盖，不随包升级覆盖）。自动探测构建用户/路径；系统缺 Node/pnpm 或版本不符时回退到应用内置 Electron-as-Node 24.22.3 + pnpm 11.28.5。

### 2.5 其它包级改动

- **应用身份/图标**：`desktopName` + `StartupWMClass` + 64px 图标（Electron 44 X11 对大图 `_NET_WM_ICON` 有丢图问题）。
- **`flashFrame`**：`update-attention.ts` 在 Linux 也调用 `flashFrame(true/false)`（X11 urgency hint；Wayland 是否显示取决于任务栏；当前 unsigned 构建无强制更新策略，该路径主要作用于策略构建）。
- **依赖补齐**：`Depends` 含 `bubblewrap`、`poppler-utils`、`libglib2.0-bin`、`libnotify-bin`、`libayatana-appindicator3-1 | libappindicator3-1`、`python3`/`python3-gi`/AT-SPI/GdkPixbuf、`wl-clipboard`、`xdotool`、`acl`、`zenity` 等；`Recommends` 含 `xdg-desktop-portal`、`xdg-desktop-portal-gtk`、`gstreamer1.0-pipewire`、`gir1.2-secret-1`、`fonts-noto-cjk`、`build-essential`、`musl-tools`、`gnome-keyring` 等。
- **`dsh://` 协议**、移除全局 `/usr/bin/dsh`、用户级 CLI 管理、postinst/postrm 清理逻辑。

## 3. 已知差异（与 Windows 原生版）

| 维度 | Windows 原生 0.3.0-rc.2 | 本 Linux 发行版 | 性质 |
|---|---|---|---|
| CUA 架构/入口 | 官方内置 `cua-windows` + 专用开关/权限页 + `cua_run_code` 持久 TypeScript 编排 | 第三方 MIT 插件 `dsh-plugin-linux-computer-use@0.8.1`，35 个 `mcp__linux__*` 工具，开关在 设置→插件 | 上游无 Linux provider；GNOME 50 协议限制 |
| CUA 后台与权限粒度 | 窗口消息（`useSystemInput:false`）+ UIA，可后台不切焦点、不抢键鼠；单窗口静默截图；逐应用授权；键鼠碰撞提醒；会话岛活动追踪 | `/dev/uinput` + portal 全屏截图：必须前台并占用物理键鼠（60s 空闲保护）；首次截图需 portal 授权；无逐应用隔离；GTK4/Chromium 常缺控件矩形，需截图+坐标 | 架构限制，**无法等价** |
| 实时投屏 / 屏幕边框与光标动画 | shared-texture 原生扩展：app-cast、动画 | 无 | 平台限制 |
| Office 原生预览 | shared-texture 原生（默认关，实验性） | 无原生渲染/放映；PDF/表格回退 | 平台限制 |
| 更新与签名 | electron-updater 签名增量包、Authenticode、强制更新弹窗 | 自编译 unsigned `.deb`；无签名/强制/增量；约 7–11 分钟/次；补丁冲突中止保留现版 | 发布/签名链路差异 |
| Shell 工具 | 默认 `tool-pwsh` | 默认 `tool-bash` | 平台默认 |
| 进程沙箱 | `sandbox-windows-acl` partial | `bubblewrap` + `landlock-run` full | Linux 更强，但非相同机制 |
| 字体/窗口材质 | Segoe UI/微软雅黑；Acrylic | Noto Sans CJK/系统回退；不透明近似底色 | 字体授权/平台 |
| 任务栏闪烁 | `flashFrame` 完整支持 | Linux 已启用 `flashFrame`（X11 urgency；Wayland 取决于桌面） | 尽力对齐 |
| 安装器/卸载器 | NSIS 向导、开始菜单、策略/签名 | `.deb` + postinst/postrm + desktop/AppArmor/systemd | 平台限制 |
| 快捷键历史偏好 | — | 旧 `desktop:linux` 覆盖不再生效（新用 `desktop:windows`）；全新安装无影响 | 兼容性注意 |

## 4. 验证记录摘要

1. **构建**：多次从官方 tag 构建；补丁干净应用；构建流程含 10 个 gate、运行时冒烟（CLI 离线插件安装/移除、Office 转换/渲染/重算）、deb 打包。最终构建 `6cd7b9d` 约 7 分钟。
2. **X11 整窗/原生控件**：WCO 最大化/还原/最小化/关闭；应用菜单（关于/设置/检查更新/管理 dsh 命令/开发者工具/退出）；首次关闭提示→确认隐藏→托盘恢复；`管理 dsh 命令…` 安装/移除；`dsh://open`；截图见 `screenshots/`。
3. **更新器**：
   - 发现并修复 **12:14 重启竞态**（旧脚本 `pkill -TERM` 杀全部进程 → Electron SIGTRAP → apport 18 秒转储 → 单实例锁未释放 → 新实例未驻留）。修复后 13:30 自动更新 `65b07dd → a961762` 实测重启成功、无崩溃转储。
   - 发现并修复 **fd 9 锁泄漏**（13:30 重启的桌面进程继承更新锁，13:55 `apply-now` 被误判“另一个任务”跳过）。修复：子进程 `9>&-`、重启前释放锁、陈旧锁自愈；单测对比旧/新行为：旧 `fd77 -> lock, LOCK_ACQUIRABLE=no`；新 `no fd77, LOCK_ACQUIRABLE=yes`；陈旧锁识别 app/updater 分别 `yes/no`。
   - 最终包自动升级后实测（`docs/POST-UPDATE-VERIFY.txt`，2026-12-15T14:23:40+08:00）：`dpkg` 与 `build-info` 为 `6cd7b9d`；pending 清空；主进程 `fd9 -> socket:[…]`（非锁）；锁 holders **none**；`LOCK_FREE_OK`、`LOCK_ACQUIRABLE=yes`；随后再运行无 pending 的 `dsh-updater apply-now` 退出 0 并报“已是最新版本，无需重新编译”；无崩溃报告；`ydotoold` inactive。
4. **CUA**：插件默认关闭 → 开启后 MCP 启动；真实会话调用 `window_list` / `desktop_status` 成功；`--selftest`/`--verify` 通过；实际注册 35 个 `mcp__linux__*` 工具 + `linux_mcp_doctor`。
5. **全新用户**：独立 Linux 用户、空 HOME、最终构建副本：欢迎窗品牌/WCO 正常；profile 自动 seed CUA 依赖与链接；无全局 `dsh`；从 `$HOME` 启动无权限错误。
6. **通道解析**：`release` → `updateAvailable=false`（`3c8592f541` 已对应最新 tag）；`master` → `updateAvailable=true`（领先 40 提交，预期）。
7. **可移植性**：无 local override 时自动探测用户/路径；`env -i PATH=/usr/bin:/bin` 下内置 Node 24.22.3/pnpm 11.28.5 生效。

## 5. 版本历史

| 构建 | 基线 | 说明 |
|---|---|---|
| `a961762` | 官方 tag rc.2 | 首次纠正为 tag 基线（此前 `65b07dd` 误用 master，领先 40 提交）；修复关闭/重启竞态与补丁失败策略 |
| `89f0694` | 官方 tag rc.2 | 补齐 `bubblewrap`/`poppler-utils`、portal Recommends、Linux `flashFrame`、`pending-commit` 清理 |
| **`6cd7b9d`** | 官方 tag rc.2 | 修复 fd 9 锁泄漏 + 陈旧锁自愈；版本号时间戳单调递增；最终交付 |

## 6. 安全说明

- 本包为**非官方社区构建**，未经过 DeepSeek 官方安全审计；上游本身为 developer preview，请阅读上游 [SAFETY.md](https://github.com/deepseek-ai/deepseek-harness/blob/dsh-v0.3.0-rc.2/SAFETY.md)。
- `.deb` 未做代码签名；请用 `SHA256SUMS` 校验下载文件，并优先从本仓库 Releases 获取。
- 自动更新器以 root 运行（`sudo dsh-updater ...` / systemd timer），会拉取上游源码、应用本地补丁、编译并安装 `.deb`；**不要**在不可信网络/被篡改的仓库上运行；如需完全手动控制，可禁用 timer 或仅用 `dsh-updater check`。
- Computer Use 使用 `/dev/uinput` 做**系统级**键鼠注入（等同真实输入设备），并可通过 portal 截图；请仅在你信任的会话中启用，不在锁屏/敏感操作期间无人值守运行。`unlock_screen` 默认关闭。
- 包内不包含账号凭据或会话数据；登录凭据由用户运行后自行保存（`~/.dsh/`）。请妥善保护 `~/.dsh/`、`~/.config/@deepseek-ai/` 与 sudo 凭据。
- 上游及第三方插件的安全边界见各自仓库；本仓库的脚本与补丁不构成对上游代码的安全担保。

## 7. 复现与校验

```bash
# 校验下载的安装包
sha256sum -c SHA256SUMS

# 查看包元数据与构建信息（安装后）
dpkg-deb -f deepseek-harness_*.deb Version Depends Recommends
cat "/opt/DeepSeek Harness/build-info.json"

# 更新器自检
dsh-updater status
dsh-updater check
flock -n /tmp/deepseek-harness-auto-updater.lock -c 'echo LOCK_FREE'
```

构建复现见 [`../README.md`](../README.md) 的“从源码构建”章节与 `scripts/`。完整测试证据（截图、`POST-UPDATE-VERIFY.txt`）随仓库提供；若需要逐项现场核对，可按 README 的“验收与验证”步骤执行。

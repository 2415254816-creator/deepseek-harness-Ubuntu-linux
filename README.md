# DeepSeek Harness · Linux 桌面版（Ubuntu / Debian `.deb`）

[![Upstream](https://img.shields.io/badge/upstream-dsh--v0.3.0--rc.2-1f6feb)](https://github.com/deepseek-ai/deepseek-harness/releases/tag/dsh-v0.3.0-rc.2)
[![Build](https://img.shields.io/badge/build-6cd7b9d-2da44e)](#版本与下载)
[![Platform](https://img.shields.io/badge/platform-Ubuntu%2024.04%2B%20%7C%2026.04%20%C2%B7%20amd64-orange)](#61-系统要求)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
[![Unofficial](https://img.shields.io/badge/status-unofficial%20community%20build-yellow)](#免责声明)

> 把官方 **DeepSeek Harness** 的桌面体验带到 Linux：与 Windows 版对齐的窗口 / 托盘 / 快捷键 / 更新体验，加上 Linux Computer Use、完整依赖与可复现的源码更新器。

## 免责声明

> [!IMPORTANT]
> **非官方社区构建**：本项目不是 DeepSeek 官方发布，与 DeepSeek AI 不存在隶属、合作或背书关系。DeepSeek Harness 是 DeepSeek AI 开源的 MIT 项目；本仓库只负责 **Linux 桌面打包、对齐补丁、Linux 适配与验证**。上游功能与缺陷请反馈至[上游仓库](https://github.com/deepseek-ai/deepseek-harness)。DeepSeek 名称及标识归权利人所有；公开分发前请阅读 [`NOTICE.md`](NOTICE.md) 与 [`docs/PUBLISHING.md`](docs/PUBLISHING.md)。

**目录**：[项目简介](#1-项目简介) · [截图](#2-截图) · [功能特性](#3-功能特性) · [Computer Use](#4-linux-computer-use) · [Office](#5-office-文档与预览) · [安装](#6-安装与系统要求) · [快速上手](#7-快速上手) · [自动更新](#8-自动更新) · [与 Windows 的差异](#9-与-windows-原生版的差异) · [验证记录](#10-验证与质量记录) · [从源码构建](#11-从源码构建) · [安全说明](#13-安全说明) · [FAQ](#14-faq--故障排查) · [English](#17-english-summary)

---

## 1. 项目简介

**DeepSeek Harness（`dsh`）** 是 [DeepSeek AI](https://deepseek.com) 开源的智能体运行框架（agent harness），构建于 **“一切皆插件”** 的架构之上，由 [Cordis](https://github.com/cordiverse/cordis) 驱动。它以桌面应用 / Web UI / CLI / SDK / ACP 等形态运行，让模型在工作区中读写文件、执行命令、委派子任务、维护计划、调用插件与 MCP、执行定时自动化、操作桌面与处理 Office 文档。

- 官方仓库：<https://github.com/deepseek-ai/deepseek-harness>
- 官方文档：<https://deepseek-harness.github.io/deepseek-harness/>
- 上游安全说明：<https://github.com/deepseek-ai/deepseek-harness/blob/dsh-v0.3.0-rc.2/SAFETY.md>
- 上游许可：MIT（Copyright © 2026 DeepSeek）

**本项目做了什么**：官方桌面端目前面向 Windows / macOS；Linux 用户没有官方 `.deb`。本发行版基于官方 **`dsh-v0.3.0-rc.2` 标签**（commit `3c8592f541`）构建完整可安装的 Ubuntu/Debian 桌面包，并：

1. **对齐 Windows 桌面行为**：官方品牌与标题栏、40px 自绘 caption + 窗口按钮、应用/编辑菜单、托盘与关闭到托盘、欢迎窗口、Windows 快捷键运行时、`dsh://` 协议、用户级 `dsh` 命令管理、文件管理器定位、更新检查/通道/角标/更新后自动重启等。
2. **补齐 Linux 能力**：内置社区 Wayland Computer Use 插件（默认关闭、可一键开启）与系统权限准备；Office 转换/渲染所需依赖；`bubblewrap` 沙箱、`poppler-utils`、portal 等。
3. **提供自托管自动更新器**：`dsh-updater` 跟踪官方 tag/master → 拉取源码 → 应用补丁 → 全量编译测试 → 打包 `.deb` → 安装并重启；补丁冲突时中止并保留现版；修复重启竞态、更新锁泄漏与版本单调性。
4. **公开与可复现**：对齐补丁、打包/更新脚本、验证报告、截图、校验和全部公开；`build-info.json` 记录上游 tag/commit 与本地补丁 commit。

### 版本与下载

| 项 | 值 |
|---|---|
| 安装包 | Release 附件：`deepseek-harness_0.3.0.rc.2+git20261215.061031.6cd7b9d_amd64.deb`（GitHub 会将文件名中的 `~` 规范化为 `.`；包内版本仍为 `0.3.0~rc.2+...`，用 `deepseek-harness_*.deb` 通配安装即可） |
| 下载 | 见本仓库 [Releases](../../releases/latest)；文档与脚本在本仓库 |
| SHA-256 | `c2efb66cb4fc2980f329c5dde6c52efc2c66401142c2f5ed197734b82e5177e3` |
| 大小 | 297 MB（安装后约 1.21 GiB / `Installed-Size` 1,263,940 KB） |
| 包版本 | `0.3.0~rc.2+git20261215.061031.6cd7b9d`（应用内显示 `0.3.0-rc.2`） |
| 上游基线 | 官方 tag `dsh-v0.3.0-rc.2`，commit `3c8592f5417a5cb74e52832ac656260f3a3b58ee` |
| 本地补丁提交 | `6cd7b9db079a602d17db286174f1108e8825dec6`（14 个上游文件，见 `scripts/parity-linux.patch`） |
| 构建时间 | 2026-12-15 14:15 CST（06:15 UTC；`builtAt: 2026-12-15T06:15:27Z`） |
| 许可 | 上游及本仓库脚本/补丁/文档：MIT；内置 LibreOfficeKit：MPL-2.0；详见 [`LICENSE`](LICENSE)、[`NOTICE.md`](NOTICE.md) |

> **为什么不是 `master`？** 上游 `master` 在 `dsh-v0.3.0-rc.2` 之后又合并了 40 个提交（connector、pi-ai、UI 修复等）。Windows 官方稳定版对应的是 **tag**；本包默认正式版通道只跟踪官方 tag，保证内容与 Windows rc.2 同源同基线；切换到“开发版/夜版”通道才会跟踪 master。

---

## 2. 截图

> 截图来自本包在 Linux（X11 测试窗口）上的实际运行；演示账号区域已脱敏，未包含个人数据。

| 主界面：官方品牌、40px 自绘标题栏、WCO 窗口按钮、stock profile | 首次启动欢迎窗口 |
|---|---|
| ![主界面](screenshots/main-window.png) | ![欢迎窗口](screenshots/welcome.png) |

| 设置 → 插件：Linux Computer Use（默认关闭，一键开启） | Computer Use 详情（截屏 / AT-SPI / uinput 等说明） |
|---|---|
| ![插件页](screenshots/cua-plugins.png) | ![CUA 详情](screenshots/cua-detail.png) |

| 应用菜单（检查更新 / 管理 dsh 命令 / 设置…） | 检查更新（默认正式版通道，当前为最新） |
|---|---|
| ![应用菜单](screenshots/app-menu.png) | ![检查更新](screenshots/update-check.png) |

---

## 3. 功能特性

### 3.1 上游核心能力（完整保留）

| 能力 | 说明 |
|---|---|
| **智能体会话与工作区** | 选择工作区/项目，Agent 可读写文件、运行命令、维护计划、委派子代理；会话持久化、可继续、可搜索。 |
| **模式与编排** | 标准模式/计划模式等 preset；子智能体层级、数量与模型配置；会话间消息；变更请求与工作树（GitHub PR / GitLab MR 视图）；目标（Goal）与任务列表。 |
| **工具与扩展** | 文件系统、Shell（Linux 为 `tool-bash`）、搜索、网页搜索/获取、计划、提醒等工具；支持 Skills、MCP 服务器、插件管理、自定义插件索引与插件市场（按需开启）。 |
| **自动化任务** | Schedule 提醒：RFC 5545 重复规则、时区、投递到当前会话/新会话/每次新会话；自动化任务页面可查看、运行、暂停、修改。 |
| **模型与账号** | 登录 DeepSeek 账号或配置 API Key；支持自定义/OpenAI 兼容端点与其他提供方（以[上游 providers 文档](https://deepseek-harness.github.io/deepseek-harness/)为准）。 |
| **权限与安全** | 工作区内修改 / 只读 / 完全访问等权限策略；审批提示；自动授权审查；Linux 沙箱为 `bubblewrap` + `landlock-run` **full** 强制。 |
| **Office 文档** | DOCX / XLSX / PPTX 的读取、创建、编辑、转换、PDF/图片渲染与表格重算；内置 LibreOfficeKit 引擎与 Office skills。详见 [§5](#5-office-文档与预览)。 |
| **Computer Use** | 桌面截屏、UI 树、键鼠、剪贴板等；Linux 上由内置社区插件提供。详见 [§4](#4-linux-computer-use)。 |
| **连接器与官方插件** | 可按需安装连接器/官方插件（如飞书、企业微信、钉钉、腾讯会议、Notion、腾讯文档、Linear 等，依上游插件生态与索引而定）。 |
| **多端与集成** | Desktop、Web UI、CLI/headless、ACP、SDK/Python SDK；DeepSeek 对话导入；公开部署（反向代理）等（见上游文档）。 |
| **界面** | 中文/English 界面；侧栏、会话、工作区、设置、插件、自动化任务；模型菜单与面板等。 |

> 上游处于 developer preview，功能与配置可能随版本变化；以官方文档与上游源码为准。

### 3.2 本 Linux 桌面版新增/对齐项

| 特性 | 说明 |
|---|---|
| **应用身份与图标** | `.desktop` 的 `StartupWMClass=deepseek-harness`、Wayland app_id / X11 `WM_CLASS=deepseek-harness`、64px 鲸鱼窗口图标（修复 Electron 44 X11 大图 `_NET_WM_ICON` 丢图）。 |
| **Windows 风格标题栏** | 隐藏系统标题栏，40px 自绘 caption（应用/编辑菜单）+ WCO 最小化/最大化/关闭，全屏同步。 |
| **托盘与关闭** | 系统托盘（StatusNotifierItem）+ 首次关闭提示 + 关闭到托盘；**无托盘环境**（如无 AppIndicator 扩展的 GNOME）关闭窗口=正常退出，不会把窗口藏到不可恢复处。 |
| **欢迎窗口** | 官方品牌、隐藏 caption + 42px overlay、登录 / 添加 API Key / 稍后配置。 |
| **快捷键** | Linux 桌面端采用 Windows 快捷键运行时（二段键、优先级、键帽格式、快捷键编辑器）；Web 端保持 Linux 语义。 |
| **`dsh` 命令管理** | 应用菜单 →“管理 dsh 命令…”：用户级 `~/.local/bin/dsh` 安装/修复/移除；**不再预装全局 `/usr/bin/dsh`**（与 Windows 一致）。 |
| **协议与文件** | `dsh://` 系统级默认处理（`/etc/xdg/mimeapps.list`）；文件管理器定位选中（FileManager1）；zenity 目录选择器。 |
| **更新体验** | 菜单/设置/侧栏统一调用 `dsh-updater`；检查中状态、并发合并、侧栏“新版本”角标、通道切换、自动检查、更新后 `--updated` 自动重启并聚焦。 |
| **Linux Computer Use** | 内置 MIT 社区插件（默认关闭，一键开启）；postinst 自动准备 `uinput` / AT-SPI / 启动器。 |
| **Office 依赖与渲染** | `poppler-utils` 声明为依赖；内置 LibreOfficeKit 引擎；转换/渲染测试通过。 |
| **沙箱与依赖** | `bubblewrap`、`poppler-utils`、`libglib2.0-bin`、`libnotify-bin`、AppIndicator、AT-SPI、`wl-clipboard`、`xdotool`、`acl`、`zenity` 等写入 `Depends`；桌面 portal/pipewire/secret 等写入 `Recommends`。 |
| **更新器可靠性** | 重启竞态修复、更新锁 fd 9 不再泄漏并带陈旧锁自愈、补丁失败显式中止、版本号时间戳单调、`pending-commit` 清理、systemd 4 小时巡检。 |
| **任务栏 attention** | Linux 也调用 `flashFrame`（X11 urgency hint；Wayland 是否显示取决于任务栏）。 |

完整逐项对照与验证证据见 [`docs/PARITY-REPORT.md`](docs/PARITY-REPORT.md)。

---

## 4. Linux Computer Use

### 4.1 与 Windows 内置 CUA 的关系

Windows 原生版内置 `cua-windows`（窗口消息 + UIA）与专用权限页/`cua_run_code`。上游 **没有 Linux 原生 CUA provider**，`cua.patch.yml` 在 Linux 禁用官方组件；上游实验路径 Cua Driver 在 GNOME 50 上不可用（无 foreign-toplevel/screencopy/ext-image/virtual-pointer 等）。

本包采用目前可用的 Linux 方案：内置 MIT 开源的 **`dsh-plugin-linux-computer-use@0.8.1`**，以 **`mcp__linux__*`** 工具向模型提供桌面能力。**它不是 Windows 那套内置 CUA 的等价界面**；能力与限制如下。

### 4.2 能做什么

| 能力 | Linux 实现 |
|---|---|
| 截屏 | `xdg-desktop-portal` Screenshot（首次需用户授权一次，之后可静默；约 0.5 秒/张）；ScreenCast+`pipewiresrc` 保留为回退 |
| 鼠标 / 键盘 | 直写 `/dev/uinput`（内核级；`ydotool` 为可选回退） |
| UI 树 / 找元素 / 按引用点击 | AT-SPI2（GNOME 原生应用完整；GTK4/Chromium 常缺元素矩形，见限制） |
| 剪贴板 | `wl-clipboard`（`wl-copy` / `wl-paste`） |
| 窗口 / 显示器 | 窗口列表、激活（XWayland 用 `xdotool`；原生 Wayland 用 Alt+Tab/Super+Tab 循环）、显示器信息 |
| 等待 / 观察 | `wait_until`、`watch`（窗口/UI 节点/文件/画面变化/用户空闲/截图稳定） |
| 进程 / 设置 / 通知 | 进程列表与受控终止、`gsettings`/dconf、`notify-send` |
| 规模 | 本包实测注册 **35 个 `mcp__linux__*` 工具**，另有 `linux_mcp_doctor` 诊断工具（插件自身文档中的计数随版本略有差异） |

### 4.3 如何开启

1. 安装 `.deb`（postinst 已自动准备 `uinput` 权限、AT-SPI 依赖、`/usr/local/bin/dsh-linux-desktop-mcp` 启动器）。
2. 启动 DeepSeek Harness，打开 **设置 → 插件**。
3. 找到 **Ubuntu 桌面自动化 (Computer Use)**（已安装插件区），打开开关；刷新后 MCP 桥接生效。
4. 首次截屏会弹出 GNOME 的 portal 授权框；允许后后续截屏可静默。
5. 验证：让 Agent 调用 `mcp__linux__desktop_status` / `mcp__linux__window_list`，或运行 `linux_mcp_doctor`；也可运行：
   ```bash
   /usr/lib/deepseek-harness/linux-cua-plugin/linux-computer-use-prep.sh --verify
   # 期望：input injection: READY
   ```
   插件默认关闭；如只想试用，可在插件详情中随时关闭或卸载（卸载不会删除系统准备，可用 `linux-computer-use-prep.sh --uninstall` 回滚）。

### 4.4 限制与风险（请务必阅读）

- **必须前台并占用物理键鼠**：uinput 是系统级输入，操作时不能“后台无感”并行使用电脑；有 60 秒空闲保护，锁屏时默认拒绝注入。
- **无逐应用权限隔离 / 键鼠碰撞提醒 / 会话岛活动追踪**：这些是 Windows 内置 CUA provider 的能力，本插件不具备。
- **首次截屏需要 portal 授权**；无 per-window 静默截图。
- **GTK4 与 Chromium/Electron 窗口**常不向 AT-SPI 暴露元素屏幕矩形：`ui_tree`/`ui_find` 仍可读结构，但 `marks` 可能为空，需截图后按坐标点击；Chromium 需应用自身开启 accessibility。
- **无应用实时投屏（app-cast）、无屏幕边框/光标动画**；Office 画面转发亦不可用（见 [§9](#9-与-windows-原生版的差异)）。
- 插件 `0.8.1` 主要面向 Ubuntu 24.04 / GNOME 46；本包在 Ubuntu 26.04 / GNOME 50.1 上核心路径实测可用，但不保证所有桌面环境（KDE、非 GNOME Wayland、X11 会话等）一致。
- **安全**：仅在你信任的会话中启用；不要在无人值守的敏感环境使用；不要在会话中暴露凭据。本包不安装 `ydotoold` systemd 单元（主路径 uinput；该单元在部分系统存在 socket 权限问题）。

---

## 5. Office 文档与预览

- **读写/转换/渲染**：上游 Office 能力完整保留（DOCX/XLSX/PPTX 读取、创建、编辑、转换、PDF/图片渲染与重算）。包内自带 **LibreOfficeKit** 预编译引擎（`@deepseek-ai/libreoffice-kit-linux-x64-glibc`，MPL-2.0）；PDF 栅格渲染使用系统 **`poppler-utils`**（已写入 `Depends`）。构建时的运行时冒烟验证包含 DOCX/XLSX/PPTX → PDF、图片渲染、转换与重算，全部通过。
- **实验性原生预览**：Windows/macOS 的“Office 原生画面转发/引擎级预览”依赖 shared-texture 原生扩展，Linux 无该实现。本包保留该实验开关（Windows 默认也关闭）；在 Linux 开启后**静默回退**为现有 PDF 预览（DOCX/PPTX）或表格查看器（XLSX/XLS），无报错。**没有**原生渲染、幻灯片放映、原生文字选择/缩放。
- 结论：**文档读写/转换/默认预览可用；原生实时预览与放映不可用**。详见 [`docs/PARITY-REPORT.md`](docs/PARITY-REPORT.md)。

---

## 6. 安装与系统要求

### 6.1 系统要求

| 项 | 要求 |
|---|---|
| 发行版 | Ubuntu 24.04 / 26.04（Debian 系可尝试；以 Ubuntu 为主）；**amd64** |
| 桌面 | GNOME（Wayland 推荐，X11 亦可）；托盘需要 AppIndicator 支持 |
| 磁盘 | 安装包 297 MB；安装后约 1.21 GiB（另加用户数据/缓存） |
| 内存 | 建议 8 GB+（Electron + LibreOfficeKit + 运行时） |
| 内核 | Ubuntu 24.04+ 默认内核（Landlock、`/dev/uinput`、bubblewrap 可用） |
| 依赖 | `apt install` 自动处理（见 `Depends`/`Recommends`）；CUA 需要 `python3-gi`、AT-SPI、`wl-clipboard`、`xdg-desktop-portal`（已在依赖/推荐中） |
| 网络 | 登录/模型调用、插件安装与自动更新需要网络；离线可运行已安装功能（不使用在线更新） |

### 6.2 校验与安装

1. 从本仓库 [Releases](../../releases/latest) 下载 `.deb` 与 `SHA256SUMS`；校验：
   ```bash
   sha256sum -c SHA256SUMS
   ```
   期望安装包 SHA-256：`c2efb66cb4fc2980f329c5dde6c52efc2c66401142c2f5ed197734b82e5177e3`。
2. 安装（推荐 `apt`，自动解决依赖）：
   ```bash
   sudo apt install ./deepseek-harness_*.deb
   ```
   或：
   ```bash
   sudo dpkg -i ./deepseek-harness_*.deb
   sudo apt-get -f install
   ```
3. 验证安装：
   ```bash
   dpkg -l deepseek-harness
   cat "/opt/DeepSeek Harness/build-info.json"
   dsh-updater status
   ```
   `build-info.json` 应显示 `version: 0.3.0-rc.2`、`tag: dsh-v0.3.0-rc.2`、`upstreamCommit: 3c8592f541...`、`shortCommit: 6cd7b9d`。
4. 启动：从应用菜单打开 **DeepSeek Harness**，或执行 `/opt/DeepSeek Harness/deepseek-harness`。首次启动显示欢迎窗口（登录 DeepSeek 账号 / 添加 API Key / 稍后配置）。
5. 从旧版本升级：本机自动更新器使用 `--allow-downgrades`（本地版本号 `+git<UTC时间>.<short>` 按字典序比较，不保证时间递进）。手动安装旧包时如提示降级：
   ```bash
   sudo apt install --allow-downgrades ./deepseek-harness_*.deb
   ```
6. 卸载：
   ```bash
   sudo apt remove deepseek-harness
   # 或连同系统配置清理
   sudo apt purge deepseek-harness
   ```
   postrm 会清理 udev 规则、`/usr/local/bin/dsh-linux-desktop-mcp`、mimeapps 项与用户级 `dsh` 链接；**用户数据**（`~/.dsh`、`~/.config/@deepseek-ai`、`~/.local/share/dsh-linux-computer-use`）不会自动删除，请自行备份/清理。

> **其它发行版**：依赖名针对 Ubuntu 24.04/26.04。Fedora/Arch 等可用上游 npm/源码运行，但本 `.deb` 未在其上系统验证。

### 6.3 安装后系统位置

| 路径 | 内容 |
|---|---|
| `/opt/DeepSeek Harness/` | 应用本体、运行时、`build-info.json`、`resources/app.asar` |
| `/usr/bin/deepseek-harness` | 通过 alternatives 启动桌面端 |
| `/usr/share/applications/deepseek-harness.desktop` | 桌面项（`StartupWMClass=deepseek-harness`） |
| `/usr/lib/deepseek-harness/` | 更新器脚本、`parity-linux.patch`、`updater-env.sh`、`linux-cua-plugin/` |
| `/usr/bin/dsh-updater` | 更新器管理 CLI |
| `/etc/deepseek-harness/auto-updater.conf` | 更新器默认配置；`auto-updater.local.conf` 为本机覆盖 |
| `/etc/systemd/system` 或 `/usr/lib/systemd/system/deepseek-harness-updater.{timer,service}` | 4 小时自动巡检 |
| `/usr/local/bin/dsh-linux-desktop-mcp` | CUA MCP 启动器（postinst 安装） |
| `/etc/udev/rules.d/60-uinput.rules` | `/dev/uinput` uaccess/input 组规则（postinst 安装） |
| `~/.dsh/` | 用户 profile、会话、凭据、设置（不随包） |

---

## 7. 快速上手

1. **登录/模型**：欢迎窗登录 DeepSeek 账号，或“添加 API Key”（也可稍后到 设置 → 模型 配置；支持自定义 OpenAI 兼容端点，详见上游 providers 文档）。
2. **选择工作区**：侧栏选择/添加工作区目录；工作区是 Agent 的文件系统根。
3. **开始会话**：输入任务，例如：
   - `总结这个仓库的结构，指出主要包和入口`
   - `运行测试并修复失败项`
   - `把这个 DOCX 转成 PDF 并渲染前两页为图片`
   - `每天早上 9 点提醒我检查 CI 状态`（自动化任务）
4. **权限模式**：输入框旁的权限选择（工作区内修改 / 只读 / 完全访问）；需要审批的操作会先询问（取决于策略）。
5. **开启 Computer Use**：设置 → 插件 → Ubuntu 桌面自动化 (Computer Use) → 开启；首次截屏允许 portal 权限；之后可让 Agent“截屏并告诉我屏幕上有什么”“打开设置并把音量调低”等。
6. **`dsh` CLI**：应用菜单 → 管理 dsh 命令… → 安装；新终端中 `dsh --version`。CLI 支持 `dsh web`、`dsh plugin`、profile 等（见上游 CLI 文档）。
7. **检查更新**：应用菜单 → 检查更新…；或 `dsh-updater check`；设置 → 通用 → 更新渠道（正式版/开发版/夜版）。
8. **导入 DeepSeek 对话**（上游功能）：按上游 `deepseek-chat-import` 指南操作。

---

## 8. 自动更新

本包不使用官方签名增量更新，而是**自托管源码构建更新器**：默认每 4 小时由 systemd timer 检查一次（也可手动），发现新版本时在后台编译并打包 `.deb`，安装后自动重启桌面端。

### 8.1 通道

| 桌面设置 | 跟踪目标 | 说明 |
|---|---|---|
| 正式版（默认） | 官方发布 tag `dsh-v*` | 与 Windows 稳定版同基线（当前 `dsh-v0.3.0-rc.2`） |
| 开发版 / 夜版 | 官方 `master` 最新提交 | 当前比 tag 多 40 个提交；会看到“新版本 master”，属预期 |
| CLI | `dsh-updater channel [release\|master]` | 查看/切换并同步桌面设置 |

### 8.2 CLI 命令

```text
dsh-updater status                  查看已安装版本、定时服务、通道、历史 .deb
dsh-updater check [--channel ch]    联网检查是否有新版本（不编译）
dsh-updater update [--force] [--apply-now] [--channel ch]
                                    立即检查 → 编译 → 打包 → 安装更新
dsh-updater apply-now               立即安装后台已编译好的待安装包并重启
dsh-updater channel [release|master]查看/切换跟踪通道
dsh-updater log [-f]                查看自动更新日志（/var/log/deepseek-harness-updater.log）
```

- 更新流程：checkout 目标 → 应用 `parity-linux.patch`（`git apply` → 失败 `--3way` → 仍失败则**中止并保留当前版本**并通知；紧急回退 `DSH_ALLOW_UNPATCHED=1`）→ 全量构建/测试（约 **7–11 分钟**）→ `defer` 排队或立即安装 → 停止旧应用（主进程 TERM → 2 秒未退则 SIGKILL）→ 等待全部退出 → `apt-get install --allow-downgrades` → 释放更新锁 → 启动 `--updated` 并校验/重试。
- 更新器持锁 fd 9 不会泄漏给桌面进程（子进程 `9>&-`、重启前释放锁）；若旧版桌面进程仍持锁，会在确认持锁者全为 `/opt` 桌面进程后清理陈旧锁，真正并发的编译/更新任务仍会被互斥跳过。
- 版本号：`+git<UTC YYYYMMDD>.<UTC HHMMSS>.<short>`（例如 `+git20261215.061031.6cd7b9d`），同一基线重复构建单调递增；与旧短哈希格式之间可能有一次字典序降低，更新器已用 `--allow-downgrades` 处理。
- **无代码签名、无强制更新、无增量包**：每次从源码全量编译；请自行确保 GitHub/网络与构建环境可信。

### 8.3 配置、日志与关闭

- 配置：`/etc/deepseek-harness/auto-updater.conf`（包默认）；本机覆盖写 `/etc/deepseek-harness/auto-updater.local.conf`（不随升级覆盖；示例见 `scripts/auto-updater.local.conf.example`）。可配置 `BUILD_USER`、`REPO_DIR`、`DEB_OUTPUT_DIR`、`UPSTREAM_URL`、`TRACK_CHANNEL`、`INSTALL_MODE`、`KEEP_DEB_COUNT`。
- 无系统 Node/pnpm 或版本不符合 `^24.22.3 || >=26.13.1` 时，自动回退到应用内置 Electron-as-Node 24.22.3 + pnpm 11.28.5。
- 日志：`/var/log/deepseek-harness-updater.log`；`dsh-updater log -f` 实时跟踪。
- 关闭自动更新（保留手动）：
  ```bash
  sudo systemctl disable --now deepseek-harness-updater.timer
  ```
  重新启用：`sudo systemctl enable --now deepseek-harness-updater.timer`。

---

## 9. 与 Windows 原生版的差异

本包在 Linux 平台能力内尽可能对齐 Windows 桌面体验，但**不是逐二进制/逐 UI 完全相同**。主要差异：

| 维度 | Windows 原生 0.3.0-rc.2 | 本 Linux 包 |
|---|---|---|
| CUA 架构/入口 | 官方内置 `cua-windows` + 专用设置/权限页 + `cua_run_code` 持久编排 | 社区 MIT 插件 `dsh-plugin-linux-computer-use@0.8.1`，35 个 `mcp__linux__*` 工具，开关在 设置→插件 |
| CUA 后台与权限粒度 | 窗口消息（`useSystemInput:false`）+ UIA，可后台不切焦点/不抢键鼠；单窗口静默截图；逐应用授权；键鼠碰撞提醒；会话岛活动追踪 | `/dev/uinput` + portal 全屏截图：必须前台并占用物理键鼠；首次授权；无逐应用隔离；GTK4/Chromium 缺控件矩形 |
| 实时投屏 / 屏幕边框与光标动画 | shared-texture 原生：app-cast、动画 | 不可用 |
| Office 原生预览 | shared-texture 原生（默认关，实验性） | 无原生渲染/放映；PDF/表格回退 |
| 更新与签名 | electron-updater 签名增量包、Authenticode、强制更新弹窗 | 自编译 unsigned `.deb`；无签名/强制/增量；约 7–11 分钟/次；补丁冲突显式中止保留现版 |
| Shell 工具 | 默认 `tool-pwsh`（PowerShell） | 默认 `tool-bash`；PowerShell 专有脚本需改写 |
| 进程沙箱 | `sandbox-windows-acl` partial | `bubblewrap` + `landlock-run` **full**（Linux 更强，但机制不同） |
| 字体 / 窗口材质 | Segoe UI/微软雅黑；Acrylic | Noto Sans CJK/系统回退；不透明近似底色 |
| 任务栏闪烁 | `flashFrame` 完整支持 | 已启用 `flashFrame`（X11 urgency hint；Wayland 取决于任务栏；无强制策略构建中较少触发） |
| 安装器/卸载器 | NSIS 向导、开始菜单、策略/签名 | `.deb` + postinst/postrm + desktop/AppArmor/systemd |
| 快捷键历史偏好 | — | 旧 `desktop:linux` 覆盖不再生效（新用 `desktop:windows`）；全新安装无影响 |
| 版本内容 | 官方 tag `dsh-v0.3.0-rc.2`（`3c8592f5`） | 同 tag + 14 文件 Linux 对齐补丁；不含 master 领先的 40 提交 |

> 详细的逐项核实、测试证据与实现说明见 [`docs/PARITY-REPORT.md`](docs/PARITY-REPORT.md)。**如果你的验收要求包含 Windows 原生 CUA 后台无感操作/逐应用权限/实时投屏/Office 原生渲染/官方签名强制更新，那么这些在 Linux 上无法由本包等价提供**，需要上游实现 Linux 原生 provider、共享纹理与官方发布渠道。

---

## 10. 验证与质量记录

本包经过多轮实机测试（构建、X11 整窗与原生对话框、Wayland 真实会话的 CUA/更新、全新用户、更新端到端、锁泄漏回归）：

- **构建**：从官方 tag `dsh-v0.3.0-rc.2` + 补丁构建；10 个构建 gate 通过；运行时冒烟（CLI 离线插件安装/移除、Office 转换/渲染/重算）通过；包内 `build-info` 与 asar `desktopName` 校验通过。
- **桌面行为**：窗口 `WM_CLASS=deepseek-harness`、`_NET_WM_ICON` 64×64；WCO 最大化/还原/最小化/关闭；应用菜单；首次关闭提示→确认隐藏→托盘恢复；`管理 dsh 命令…` 安装/移除；`dsh://open`；更新检查与通道切换/自动检查角标；CUA 卡片与详情。
- **CUA**：插件默认关闭 → 开启后 MCP 启动；真实会话调用 `mcp__linux__window_list` / `mcp__linux__desktop_status` 成功；`--verify` 显示 `input injection: READY`；`--selftest` 显示 AT-SPI 12 apps、键位与 portal/GStreamer 正常。
- **更新端到端**：
  - 修复 12:14 的重启竞态（apport 18 秒转储 + 单实例锁）后，13:30 自动更新实测重启成功、无崩溃转储。
  - 修复 **fd 9 锁泄漏**（更新重启后的桌面进程继承 flock fd，导致后续 `apply-now` 被误判“另一个任务”而跳过）后，最终包自动更新成功；`docs/POST-UPDATE-VERIFY.txt` 记录：版本 `6cd7b9d`、pending 清空、主进程 `fd9 -> socket:[…]`、锁 holders `none`、`LOCK_FREE_OK`/`LOCK_ACQUIRABLE=yes`、再跑一次无 pending 的 `dsh-updater apply-now` 退出 0 并报“已是最新版本”、无崩溃报告、`ydotoold` inactive。
- **全新用户**：独立 Linux 用户 + 空 HOME + 最终构建副本：欢迎窗官方品牌/WCO 正常；profile 自动 seed CUA 依赖与 `node_modules` 链接；无全局 `dsh`；从 `$HOME` 启动无权限错误。
- **可移植性**：无本地覆盖自动探测用户/路径；`env -i PATH=/usr/bin:/bin` 下内置 Node/pnpm 回退生效；`release` 解析为最新，`master` 正确识别领先 40 提交。
- **安装包元数据**：`Depends` 含 `bubblewrap`、`poppler-utils` 等；`Recommends` 含 portal/pipewire/secret/fonts 等；`scripts/parity-linux.patch` 含 14 文件（含 Linux `flashFrame`）。

**自行验证**：

```bash
# 校验包
sha256sum -c SHA256SUMS

# 安装后核对
dpkg -l deepseek-harness
cat "/opt/DeepSeek Harness/build-info.json"
dsh-updater check
flock -n /tmp/deepseek-harness-auto-updater.lock -c 'echo LOCK_FREE'
fuser -v /tmp/deepseek-harness-auto-updater.lock || echo "no lock holders"

# CUA（需先开启插件）
/usr/lib/deepseek-harness/linux-cua-plugin/linux-computer-use-prep.sh --verify
```

证据文件：`docs/PARITY-REPORT.md`、`docs/POST-UPDATE-VERIFY.txt`、`screenshots/`。

**版本历史**：

| 构建 | 基线 | 说明 |
|---|---|---|
| `a961762` | 官方 tag rc.2 | 首次纠正为 tag 基线；修复关闭/重启竞态、补丁失败策略 |
| `89f0694` | 官方 tag rc.2 | 补 `bubblewrap`/`poppler-utils`、portal Recommends、Linux `flashFrame`、`pending-commit` 清理 |
| **`6cd7b9d`** | 官方 tag rc.2 | 修复更新锁 fd 9 泄漏 + 陈旧锁自愈；版本号时间戳单调；最终交付 |

> 更早的 `65b07dd` 为早期验证构建（基于 master，比官方 rc.2 多 40 提交），已被 tag 基线取代，不对外交付。

---

## 11. 从源码构建

### 11.1 前置条件

- Ubuntu 24.04 / 26.04 amd64；`git`、`build-essential`、`musl-tools`、`bubblewrap`、`poppler-utils` 及 Electron 构建所需系统库（`libgtk-3-dev`、`libnss3`、`libasound2` 等；`build-deb.sh` 会检查/提示）。
- Node.js `^24.22.3 || >=26.13.1`、pnpm `11.28.5`（或让 `updater-env.sh` 使用应用内置运行时）；可访问 GitHub 与 npm registry。
- 约 2–3 GB 临时磁盘空间（pnpm store、构建产物、Electron 打包）；构建耗时约 **7–11 分钟**（视机器与缓存）。

### 11.2 步骤

```bash
# 1) 获取本仓库（脚本 + 对齐补丁 + CUA 插件 + 文档）
git clone https://github.com/2415254816-creator/deepseek-harenss-Ubuntu-linux.git
cd deepseek-harenss-Ubuntu-linux

# 2) 安装打包/更新器资产（等价于安装后的 /usr/lib/deepseek-harness）
sudo mkdir -p /usr/lib/deepseek-harness
sudo cp -a scripts/. /usr/lib/deepseek-harness/
sudo install -m 0755 scripts/dsh-updater /usr/bin/dsh-updater

# 3) 获取上游源码（干净 checkout）
git clone https://github.com/deepseek-ai/deepseek-harness.git ~/deepseek-harness
cd ~/deepseek-harness

# 4) 从官方 tag 构建（补丁会自动应用；结果路径写入 /tmp/result.txt）
sudo /usr/lib/deepseek-harness/build-deb.sh \
  --checkout dsh-v0.3.0-rc.2 \
  --tag dsh-v0.3.0-rc.2 \
  --channel release --skip-fetch \
  --result-file /tmp/result.txt
cat /tmp/result.txt
```

- 产物默认输出到 `DEB_OUTPUT_DIR`（未配置时为构建用户家目录下 `.local/share/deepseek-harness/packages`；可通过 `/etc/deepseek-harness/auto-updater.local.conf` 覆盖）；同时生成 `build-info.json` / `build-info-upstream.json` 并写入包内 `/opt/DeepSeek Harness/`。
- 补丁应用策略：`git apply` → 失败尝试 `--3way` → 仍失败则**中止构建**（避免发布丢失 Linux 对齐的包）；仅 `DSH_ALLOW_UNPATCHED=1` 允许构建官方源码（会丢失 Linux 对齐，不建议发布）。
- 更新上游后如需维护补丁：基于新 tag 检查 `git apply`，解决冲突并重新生成 `scripts/parity-linux.patch`（相对基础 tag 的 `git diff`），再按上述流程构建；同时更新 README/报告的版本与哈希。

### 11.3 复现包内构建信息

```bash
dpkg-deb -R deepseek-harness_*.deb /tmp/deb
cat "/tmp/deb/opt/DeepSeek Harness/build-info.json"
# 期望 tag=dsh-v0.3.0-rc.2, upstreamCommit=3c8592f541..., shortCommit=6cd7b9d
```

更详细的脚本说明见 [`scripts/README.md`](scripts/README.md)。

---

## 12. 项目结构

```text
.
├── README.md                     # 本文件
├── LICENSE                       # MIT（打包脚本/补丁/文档；上游与第三方许可见 NOTICE）
├── NOTICE.md                     # 上游、第三方插件、运行时组件与商标声明
├── SHA256SUMS                    # 安装包 + 公开报告校验和
├── .gitignore                    # 不提交 .deb/日志/本地配置
├── screenshots/                  # README 截图（脱敏）
├── docs/
│   ├── PARITY-REPORT.md          # Linux 与 Windows 1:1 对齐及验证报告（公开版）
│   ├── POST-UPDATE-VERIFY.txt    # 更新后实机验证输出
│   ├── PUBLISHING.md             # GitHub 发布清单与命令
│   └── RELEASE-NOTES.md          # Release 说明
└── scripts/                      # 可复现资产（等价于 /usr/lib/deepseek-harness）
    ├── build-deb.sh              # 构建 .deb
    ├── parity-linux.patch        # 14 文件 Linux 对齐补丁
    ├── auto-updater.sh / updater-env.sh / resolve-upstream.mjs / dsh-updater
    ├── auto-updater.conf.default / auto-updater.local.conf.example
    ├── post-update-verify.sh     # 更新后验证脚本
    ├── linux-cua-plugin/         # vendored MIT Computer Use 插件
    └── README.md                 # 脚本与构建说明
```

安装包 `.deb` 作为 **GitHub Release 附件**发布（未纳入 git；见 [`docs/PUBLISHING.md`](docs/PUBLISHING.md)）。

---

## 13. 安全说明

- **非官方、非审计**：本包是社区 Linux 打包版，未经过 DeepSeek 官方安全审计；上游本身处于 developer preview，请阅读上游 [SAFETY.md](https://github.com/deepseek-ai/deepseek-harness/blob/dsh-v0.3.0-rc.2/SAFETY.md)。不要在不可信工作负载上把它当作唯一安全控制；建议在虚拟机/专用环境中运行敏感任务。
- **未签名**：`.deb` 未做代码签名。请只从本仓库 Releases 下载，并用 `SHA256SUMS` 校验；不要使用来源不明的镜像包。
- **自动更新器以 root 运行**：`dsh-updater` 与 systemd timer 会拉取上游源码、应用本地补丁、编译并安装 `.deb`；若 GitHub/网络/本地仓库被篡改，风险由环境承担。可关闭 timer 仅手动更新（[§8.3](#83-配置日志与关闭)）。
- **Computer Use 是系统级输入**：`/dev/uinput` 注入等同真实键鼠，可操作任意可见应用；portal 截屏可读取屏幕内容。仅在你信任的会话中启用，不要在锁屏/敏感界面/无人值守时使用；`unlock_screen` 默认关闭。
- **凭据与数据**：包内不包含账号凭据或会话数据；登录令牌/API Key/会话保存在用户目录（`~/.dsh`、`~/.config/@deepseek-ai` 等），请保护这些目录与 sudo 凭据；定期备份工作区。
- **第三方插件**：`dsh-plugin-linux-computer-use` 为 MIT 第三方项目（随附 LICENSE）；插件的 MCP 服务与上游代码同样运行在你的用户权限下。开启第三方插件前请审阅来源。
- **上游与离线**：上游功能可能联网（模型 API、插件安装、网页获取等）；离线场景请自行评估数据流向。本仓库未添加额外遥测。

---

## 14. FAQ / 故障排查

**Q1. 这是 DeepSeek 官方版吗？**
不是。它是基于官方 MIT 源码 tag `dsh-v0.3.0-rc.2` 的社区 Linux 打包版（附加 Linux 对齐补丁、CUA 插件、更新器）。上游功能/缺陷请走官方仓库；本仓库负责 Linux 打包与对齐问题。

**Q2. 为什么应用内没有 Windows 那个 Computer Use 开关/权限页？**
上游内置 CUA 无 Linux provider。本包改用插件方案：设置 → 插件 → **Ubuntu 桌面自动化 (Computer Use)**。没有 `cua_run_code`、逐应用授权、后台无感操作、app-cast/光标动画；详见 [§4](#4-linux-computer-use) 与 [`docs/PARITY-REPORT.md`](docs/PARITY-REPORT.md)。

**Q3. 开启 CUA 后首次截屏弹窗？**
这是 xdg-desktop-portal 的 Screenshot 授权；允许一次后后续可静默。若拒绝，需要到系统隐私设置中重置/重新授权。

**Q4. 能按 UI 元素点击吗？GTK4/Chromium 为什么不行？**
AT-SPI 对 GNOME 原生应用提供完整树与矩形；GTK4 与 Chromium/Electron 常不暴露元素矩形，`ui_tree`/`ui_find` 可能无 `marks`，只能截图后按坐标点击；Chromium 可尝试为对应应用开启 accessibility。

**Q5. 关闭窗口后应用消失了/托盘图标不显示？**
托盘依赖桌面 StatusNotifier/AppIndicator 支持（GNOME 需 AppIndicator 扩展）。无托盘时本包会让关闭窗口=退出（避免藏到不可恢复）；安装 `libayatana-appindicator3-1`（已在依赖中）并启用桌面扩展后即可使用托盘与关闭到托盘。也可从应用菜单“退出”。

**Q6. 检查更新/自动更新报“检测到另一个 DeepSeek Harness 更新/编译任务正在运行”？**
说明有真实并发任务，或旧版本曾把更新锁 fd 9 泄漏给桌面进程。最终版 `6cd7b9d` 已修复泄漏并自动清理“仅由 /opt 桌面进程持有”的陈旧锁。若手工确认没有编译任务在跑，可删除锁文件后重试：
```bash
fuser -v /tmp/deepseek-harness-auto-updater.lock   # 确认无任务
sudo rm -f /tmp/deepseek-harness-auto-updater.lock
sudo dsh-updater apply-now
```
（真正并发时应等待任务完成。）

**Q7. 自动更新失败/提示补丁无法应用？**
上游改动可能与本地 `parity-linux.patch` 冲突。更新器会**中止并保留当前版本**（不会静默装成无对齐的官方版）并发通知；查看 `dsh-updater log`。需更新补丁后重新构建（见 [§11](#11-从源码构建)）；紧急可用 `DSH_ALLOW_UNPATCHED=1` 手动构建官方源码（不推荐）。

**Q8. 为什么安装时提示版本“降级”？**
本地版本后缀为 `+git<UTC时间>.<short>`；旧版短哈希格式（如 `a961762`）与新时间戳格式之间可能出现一次字典序降低。更新器已带 `--allow-downgrades`；手动安装请加 `--allow-downgrades`。后续时间戳版本单调递增。

**Q9. 为什么 `dsh` 命令找不到？**
默认不预装全局 `/usr/bin/dsh`（与 Windows 一致）。请到应用菜单 → 管理 dsh 命令… → 安装到 `~/.local/bin/dsh`；打开新终端后 `dsh --version`。

**Q10. 如何更新到更新的上游版本 / 回滚？**
自动：`dsh-updater check` / 等待 4 小时巡检 / `sudo dsh-updater update`（开发版通道跟踪 master）；手动：按 [§11](#11-从源码构建) 构建新 tag 并 `apt install`。回滚：安装归档中的旧 `.deb`（必要时 `--allow-downgrades`）；用户数据在 `~/.dsh`，回滚前建议备份。归档保留最近 3 个 `.deb`。

**Q11. Office 文件能打开吗？原生预览呢？**
能读取/创建/编辑/转换/渲染 DOCX/XLSX/PPTX 与 PDF；原生画面转发/PPT 放映预览在 Linux 不可用，实验开关回退为 PDF/表格查看器。详见 [§5](#5-office-文档与预览)。

**Q12. 如何关闭/回滚 CUA 的系统准备？**
在插件页关闭/卸载插件即可停止使用；系统级准备可用：
```bash
sudo /usr/lib/deepseek-harness/linux-cua-plugin/linux-computer-use-prep.sh --uninstall
```
（卸载 `.deb` 的 postrm 也会清理 udev 规则与启动器。）

**Q13. 日志在哪？**
更新器：`/var/log/deepseek-harness-updater.log`（`dsh-updater log -f`）；应用/会话日志位于 `~/.dsh`、`~/.config/@deepseek-ai/dsh-desktop` 等用户目录；CUA 服务日志：`~/.cache/dsh-linux-cu/server.log`。

**Q14. 支持哪些桌面/会话？**
主要目标 Ubuntu 24.04/26.04 GNOME Wayland；X11 下已实测标题栏按钮/菜单/对话框；其他桌面/非 GNOME Wayland 未系统验证。若需强制 X11，可尝试 `--ozone-platform=x11` 启动参数（仅排障用途）。

**Q15. 为什么没有 PowerShell / 为什么沙箱与 Windows 不同？**
Linux 默认 `tool-bash`（Windows 默认 `tool-pwsh`）；Linux 沙箱为 `bubblewrap` + `landlock-run` full 强制（Windows 为 partial）。平台机制不同，详见 [§9](#9-与-windows-原生版的差异)。

---

## 15. 发布到 GitHub（维护者）

本目录已按可发布结构整理。发布前请阅读 [`docs/PUBLISHING.md`](docs/PUBLISHING.md)：

1. 在全新目录应用本包：清理/检查无个人数据；`sha256sum -c SHA256SUMS`；确认版本/哈希与 `docs/PARITY-REPORT.md` 一致；确认非官方声明与 `NOTICE.md` 醒目。
2. 创建仓库并推送本目录（**不要** `git add` 297 MB 的 `.deb`；`.gitignore` 已排除）。
3. 创建 Release（建议 tag `linux-v0.3.0-rc.2.6cd7b9d`），上传桌面上的 `.deb` 与 `SHA256SUMS`，粘贴 [`docs/RELEASE-NOTES.md`](docs/RELEASE-NOTES.md)。
4. 发布后从 Release 重新下载校验、按 README 在干净 Ubuntu 上走一遍安装/CUA/更新检查。

> 重要：DeepSeek 品牌/鲸鱼标识在非官方再分发中的使用请先确认合规（参考上游 `BRAND_GUIDELINES.md`）；如无把握，可在 README/Release 首屏加更醒目的“非官方”说明，或与上游沟通后再公开大规模分发。

---

## 16. 致谢、许可与商标

- **DeepSeek Harness** © 2026 DeepSeek AI，MIT License — <https://github.com/deepseek-ai/deepseek-harness>（基线 tag `dsh-v0.3.0-rc.2`）。
- **dsh-plugin-linux-computer-use** `0.8.1` © 2026 contributors，MIT License — <https://github.com/BeiningCheng/dsh-plugin-linux-computer-use>（随包内置，保留原许可）。
- **Electron 44 / Chromium / Node.js / pnpm** 等运行时与依赖遵循各自许可；**LibreOfficeKit**（MPL-2.0）、**Poppler**（GPL-2.0+）等组件声明见 [`NOTICE.md`](NOTICE.md) 与包内许可文件。
- 本仓库的 Linux 打包脚本、对齐补丁、文档与截图：MIT（见 [`LICENSE`](LICENSE)）。
- **商标**：DeepSeek、DeepSeek Harness 名称与鲸鱼标识归其权利人所有；本仓库为非官方社区构建，不代表 DeepSeek AI 的认可或支持。

---

## 17. English Summary

**DeepSeek Harness — Linux Desktop Edition (Ubuntu/Debian `.deb`)** — an **unofficial community Linux build** of the open-source [DeepSeek Harness](https://github.com/deepseek-ai/deepseek-harness) agent harness, based on the official tag **`dsh-v0.3.0-rc.2`** (`3c8592f541`) plus a 14-file Linux parity patch (`6cd7b9d`). Final package: `deepseek-harness_0.3.0.rc.2+git20261215.061031.6cd7b9d_amd64.deb` on the Release page (297 MB; SHA-256 `c2efb66c…5177e3`; GitHub normalizes `~` in asset names to `.`, the internal Debian version keeps `~rc.2`), available in [Releases](../../releases/latest).

**What it adds for Linux:** official branding with a Windows-style 40px custom title bar (app/edit menus + WCO controls), system tray / close-to-tray / first-close notice, welcome window, Windows shortcut runtime, `dsh://` handler, user-level `dsh` CLI management, FileManager1 reveal, update checks/channels/auto-check badge/relaunch, Linux **Computer Use** via the bundled MIT `dsh-plugin-linux-computer-use@0.8.1` (35 `mcp__linux__*` tools, default **off**, enable in Settings → Plugins), dependency fixes (`bubblewrap`, `poppler-utils`, portals, AppIndicator, AT-SPI, wl-clipboard…), and a self-hosted source-build updater (`dsh-updater`, 4-hour systemd timer, release-tag/master channels, patch-conflict abort, lock/restart reliability fixes).

**Install:**
```bash
sha256sum -c SHA256SUMS
sudo apt install ./deepseek-harness_*.deb
```

**Known limitations (honest):** Linux CUA is **not** the official Windows provider — it uses `uinput` + portal screenshots, requires foreground/steals physical input, has no per-app authorization, no background UIA/window-message operation, no single-window silent capture, and GTK4/Chromium windows often lack element rectangles (screenshot + coordinates). Shared-texture features (CUA app-cast, cursor/border animations, experimental Office native frame forwarding) are unavailable; Office falls back to PDF/spreadsheet preview. Updates are unsigned, full source rebuilds (~7–11 min), with no forced updates/Authenticode/signed deltas. Windows ships `tool-pwsh`; Linux ships `tool-bash` and a stronger full `bubblewrap`+`landlock` sandbox. Fonts/Acrylic differ. `master` is 40 commits ahead of the rc.2 tag and is only tracked by the develop/nightly channel; the default release channel follows official tags.

**License & disclaimer:** Upstream DeepSeek Harness is MIT © 2026 DeepSeek; the vendored CUA plugin is MIT. This repository's packaging/scripts/docs are MIT. This is an unofficial community build, not affiliated with or endorsed by DeepSeek AI; DeepSeek names/logos belong to their owners. Read [`NOTICE.md`](NOTICE.md), [`docs/PARITY-REPORT.md`](docs/PARITY-REPORT.md), and the upstream [SAFETY.md](https://github.com/deepseek-ai/deepseek-harness/blob/dsh-v0.3.0-rc.2/SAFETY.md) before use. Maintainer publishing steps: [`docs/PUBLISHING.md`](docs/PUBLISHING.md).

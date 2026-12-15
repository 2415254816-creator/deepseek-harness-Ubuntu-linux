# DeepSeek Harness Linux 桌面版 0.3.0-rc.2（build 6cd7b9d）

> 非官方社区 Linux 打包发行版，基于 DeepSeek Harness 官方 tag `dsh-v0.3.0-rc.2`。

## 下载

- `deepseek-harness_0.3.0.rc.2+git20261215.061031.6cd7b9d_amd64.deb`（297 MB；GitHub 将文件名中的 `~` 规范化为 `.`，包内版本仍为 `0.3.0~rc.2+...`）
- `SHA256SUMS`（校验和）
- 详细说明：[README.md](https://github.com/2415254816-creator/deepseek-harenss-Ubuntu-linux/blob/main/README.md) · 对齐与验证：[docs/PARITY-REPORT.md](https://github.com/2415254816-creator/deepseek-harenss-Ubuntu-linux/blob/main/docs/PARITY-REPORT.md)

SHA-256（安装包）：
```text
c2efb66cb4fc2980f329c5dde6c52efc2c66401142c2f5ed197734b82e5177e3
```

## 亮点

- 与官方 Windows 版对齐的桌面体验：官方品牌、40px 自绘标题栏 + 窗口按钮、应用/编辑菜单、托盘/关闭到托盘/无托盘安全回退、欢迎窗、Windows 快捷键运行时、`dsh://` 协议、用户级 `dsh` 命令管理、文件管理器定位、更新检查/通道/自动检查角标/更新后自动重启。
- 官方 tag `dsh-v0.3.0-rc.2`（`3c8592f541`）+ 14 文件 Linux 对齐补丁；默认正式版通道只跟踪官方 tag，不含 master 领先的 40 提交。
- Linux Computer Use：内置 MIT 社区插件 `dsh-plugin-linux-computer-use@0.8.1`（Wayland GNOME：portal 截屏、AT-SPI、uinput 键鼠、剪贴板等），**默认关闭**，设置→插件一键开启；postinst 自动准备 `uinput` 权限与启动器。
- 自托管自动更新器 `dsh-updater`：tag/master 检测 → 补丁 → 全量编译 → `.deb`；补丁冲突中止并保留现版；修复重启竞态、更新锁 fd 泄漏与版本号单调性。
- 依赖补齐：`bubblewrap`、`poppler-utils`、portal、AppIndicator、AT-SPI、wl-clipboard、xdotool 等；精简 Ubuntu 也可获得完整沙箱/PDF 渲染。

## 已知限制（摘要）

- CUA 不是 Windows 内置 `cua-windows`：无 `cua_run_code`、无逐应用授权/后台无感操作/单窗口静默截屏/光标动画/app-cast；GTK4/Chromium 常缺控件矩形，需截图+坐标。
- Office 原生画面转发/原生渲染/PPT 放映在 Linux 不可用；实验开关回退为 PDF/表格预览。
- 无官方签名增量更新/强制更新；自动更新为本地源码编译 unsigned `.deb`（约 7–11 分钟/次）。
- `tool-bash` vs Windows `tool-pwsh`；沙箱为 full `bubblewrap`+`landlock`（Windows 为 partial）。
- Acrylic/微软雅黑不可用；`flashFrame` 在 X11 为 urgency hint，Wayland 取决于任务栏。
- 完整差异见 [`PARITY-REPORT.md`](https://github.com/2415254816-creator/deepseek-harenss-Ubuntu-linux/blob/main/docs/PARITY-REPORT.md)。

## 安装

```bash
sha256sum -c SHA256SUMS
sudo apt install ./deepseek-harness_*.deb
```

建议系统：Ubuntu 24.04+ / 26.04，GNOME Wayland（X11 亦可），amd64。详细依赖、CUA 开启、更新器、构建复现与 FAQ 见 README。

## 验证

- 构建日志与运行时冒烟通过（CLI 离线插件安装/移除、Office 转换/渲染/重算）。
- 更新后实机验证：`docs/POST-UPDATE-VERIFY.txt`（版本/无 pending/主进程 fd9 非锁/锁可获取/后续 `apply-now` 报已是最新/无崩溃）。
- 完整测试记录：[`PARITY-REPORT.md`](https://github.com/2415254816-creator/deepseek-harenss-Ubuntu-linux/blob/main/docs/PARITY-REPORT.md)。

## 致谢与许可

- DeepSeek Harness © DeepSeek AI，MIT License：<https://github.com/deepseek-ai/deepseek-harness>
- Linux Computer Use 插件：`dsh-plugin-linux-computer-use` © contributors，MIT，<https://github.com/BeiningCheng/dsh-plugin-linux-computer-use>
- 本 Linux 打包脚本/补丁/文档：MIT（见 `LICENSE`、`NOTICE.md`）。

# NOTICE / 第三方组件与声明

本仓库是 **DeepSeek Harness 的非官方 Linux 桌面打包发行版**（unofficial community build），与 DeepSeek AI 不存在隶属、合作或背书关系。DeepSeek、DeepSeek Harness 名称及相关标识归其权利人所有。

## 上游项目

- **DeepSeek Harness**（`@deepseek-ai/dsh`）© 2026 DeepSeek，**MIT License**。
  - 源码：<https://github.com/deepseek-ai/deepseek-harness>
  - 基线 tag：`dsh-v0.3.0-rc.2`（commit `3c8592f5417a5cb74e52832ac656260f3a3b58ee`）
  - 文档：<https://deepseek-harness.github.io/deepseek-harness/>
  - 本安装包包含上游构建产物（Electron 桌面应用、DSH 运行时、`@deepseek-ai/*` 组合包、Office/Python 运行时等），并附带 `scripts/parity-linux.patch` 的 Linux 对齐补丁。
  - 上游安全说明：<https://github.com/deepseek-ai/deepseek-harness/blob/dsh-v0.3.0-rc.2/SAFETY.md>
  - 上游品牌规范：<https://github.com/deepseek-ai/deepseek-harness/blob/dsh-v0.3.0-rc.2/BRAND_GUIDELINES.md>

## 第三方插件（随包内置，MIT）

- **dsh-plugin-linux-computer-use** `0.8.1` © 2026 dsh-plugin-linux-computer-use contributors，**MIT License**。
  - 源码：<https://github.com/BeiningCheng/dsh-plugin-linux-computer-use>
  - npm：<https://www.npmjs.com/package/dsh-plugin-linux-computer-use>
  - 副本：`scripts/linux-cua-plugin/`（保留 `LICENSE`、`README.md`、`CHANGELOG.md` 等）。
  - 本包对其做了打包适配：`dsh.bundle.platforms=["linux"]`、默认启用 MCP（开启插件即生效）、保留原名称/版本/许可；详见 `scripts/linux-cua-plugin/package.json` 与补丁记录。

## 运行时与系统组件

安装包包含或依赖（各自遵循其许可）：

- **Electron 44 / Chromium**（MIT / BSD 风格等，见包内 `LICENSES.chromium.html` 与 Electron LICENSE）
- **Node.js 24.22.3**（MIT）、**pnpm 11.28.5**（MIT）
- **Python 3**、**LibreOfficeKit** 预编译引擎（`@deepseek-ai/libreoffice-kit-linux-x64-glibc`，MPL-2.0，随包内置）与 **Poppler**（`poppler-utils`，GPL-2.0+，系统依赖，用于 PDF 栅格渲染）；另含 `@deepseek-ai/*` 各包、`landlock-run`、`flock` 等原生模块（各自许可见包内 `LICENSE`/`NOTICE`）
- 系统包：`bubblewrap`、`poppler-utils`、AppIndicator、AT-SPI、`wl-clipboard`、`xdotool`、`ydotool`、`zenity`、`libnotify-bin`、`acl`、`gstreamer1.0-pipewire`（可选）等
- 字体：Noto Sans CJK（推荐/系统）；不包含微软雅黑/Segoe UI

## 本仓库原创部分

- `scripts/` 下的打包/更新器脚本、`scripts/parity-linux.patch`、`docs/`、`README.md`、`LICENSE` 中的原创内容：**MIT License**（见 `LICENSE`）。对上游源码的修改以补丁形式提供，仍受上游 MIT 许可约束。

## 免责声明

本软件按“现状”提供，不附带任何明示或暗示担保。软件为 developer preview / 非官方社区打包，可能存在缺陷；Computer Use 使用系统级输入注入与屏幕截图能力，自动更新器以 root 运行并会编译上游源码。使用者应自行评估风险、备份数据并遵守所在地区法律与上游许可/品牌规范。详见 README 的“安全说明”与上游 `SAFETY.md`。

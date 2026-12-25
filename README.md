<p align="center">
  <img src="assets/logo.png" width="116" height="116" alt="agentBar Logo" />
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <strong>极简 macOS 菜单栏 AI Agent 额度监控工具</strong><br/>
  菜单栏只占一个图标，点一下只看各平台的 5 小时额度、周额度与可用余额——零冗余、原生质感、开箱即用。
</p>

<p align="center">
  <strong>简体中文</strong> &nbsp;|&nbsp; <a href="README.en.md">English</a>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/macOS-14%2B-0F172A?style=flat-square" />
  <img alt="Stack" src="https://img.shields.io/badge/SwiftUI-原生%20%7C%20零第三方依赖-16A34A?style=flat-square" />
  <img alt="Release" src="https://img.shields.io/badge/Release-v0.3.3-E89A96?style=flat-square" />
  <img alt="License" src="https://img.shields.io/badge/License-MIT-2563EB?style=flat-square" />
</p>

---

## UI 展示与交互原型

> 默认采用**浅色模式**，贴近 macOS 原生毛玻璃（`NSVisualEffectView`）与苹果「系统设置」分组卡片质感，并支持在设置中切换**深色模式**或**跟随系统昼夜变化**。

![agentBar 浅色与深色双主题 UI 预览](assets/ui-preview.png)

- 仓库内置可离线打开的交互式原型：[docs/prototype.html](docs/prototype.html)（下载或克隆仓库后用浏览器直接打开，可交互体验「已同步额度态 / 首次引导态」与「显示剩余 % / 显示已用 %」）。
- 应用桌面图标采用浅色系**小猪 + 双层进度条**设计（[assets/logo.png](assets/logo.png)）；**应用界面内部克制不放 Logo**，菜单栏与面板顶栏均采用极简开口仪表盘图标。

---

## 为什么要做 agentBar？（简约设计原则）

市面上已有 `CodexBar`、`ClaudeBar`、`CCBar` 等优秀工具，但在日常使用中常见几个痛点：
- 下拉面板堆砌了**最近对话记录、复杂费用热力图、账单曲线、多标签报表**，想快速看一眼“还剩多少额度”反而信息过载；
- 顶部菜单栏把每个平台的百分比全部平铺出来，非常占刘海屏空间；
- 多平台组合（Codex、Antigravity、Claude Code、DeepSeek、Kimi、硅基流动、OpenRouter 等）缺乏统一的轻量监控与自定义排序。

**`agentBar` 的核心理念是「克制的减法」——简约体现在 6 个地方：**

1. **菜单栏只占 1 个极简图标**：只放一个开口仪表盘 Template 图标（自动适配浅/深菜单栏），不平铺数字，不占程序坞（Dock）。
2. **面板顶栏零干扰**：左边图标 + 名称，右边只保留「更新时间 + 刷新 + 设置」。
3. **点开只看额度，绝无杂项**：没有“最近对话”，没有复杂图表，每张卡片只呈现平台名、套餐标签、**6pt 绿/黄/红进度条**与**清晰重置倒计时**。
4. **默认一屏看 3 个，超 3 个自动滚动**：弹窗高度自适应并在 `520pt` 封顶——常用前 3 个平台一眼看全，第 4、5 个自然滚动查看。
5. **未用平台静默折叠**：尚未接入或未安装的平台自动收进底部一行可展开的「其他待接入平台」折叠条，不占画面。
6. **品牌克制不打扰**：浅色小猪 Logo 只用作安装包与应用图标，界面内部只呈现干净的系统原生组件。

---

## v0.3.3 反重力额度

主卡优先显示 Gemini。点击「更多模型」查看反重力套餐内其他模型组的读数和重置时间。网络中断时旧读数会变灰，恢复连接后自动重试。若显示「已暂停」，请复制卡片上的登录命令，在终端登录后点「重试」。

<details>
<summary>查看浅色与深色卡片示例（模拟数据）</summary>

| 浅色 | 深色 |
| --- | --- |
| ![浅色卡片、详情和重试](assets/antigravity-light.png) | ![深色卡片、详情和重试](assets/antigravity-dark.png) |

</details>

## 设置里的使用量

v0.3.0 新增本机统计。点击菜单栏图标，打开右上角齿轮，再点「使用量」。以下两张图来自原生设置窗口，使用演示数据。

| 近 7 天 | 近 30 天与模型明细 |
| --- | --- |
| ![浅色用量总览](assets/usage-light.png) | ![深色模型明细](assets/usage-dark.png) |

- 默认显示近 7 个本地自然日，也可以选择今天或近 30 天。点柱子查看单日，再点同一根柱子返回整个区间。点平台行展开模型，悬停模型名查看缓存明细。
- 支持 Codex 会话和归档，以及 Claude Code 项目日志。输入已含缓存，合计只加输入和输出。多账号共用本机日志时可能合并统计。本地记录缺失、在其他设备发生的用量、服务端计费规则都可能使数字与账单不同。
- 页面打开时才读取最近 30 天的相关日志。索引保存在内存中，「重新统计」增量检查文件，不请求平台额度。可在「平台管理」关闭本机统计并清空索引。订阅额度的独立采集不受影响。
- 新配置默认只开启 Codex、Antigravity、Claude Code，按已用比例显示。已有配置中的勾选项、顺序、已用或剩余选择均保留。
- 需要提醒时，在「平台管理」打开「低额度提醒」并授权。剩余不超过 20% 时通知，同一窗口每周期一次。过时、已到期、账号未经核对的本机日志、余额和缺少重置时间的窗口均跳过。

## 核心功能

- **多平台自动同步**：
  - **Codex**：自动读取 `~/.codex/auth.json` 实时拉取 5 小时/周额度，离线自动极速降级解析 `~/.codex/sessions/**/*.jsonl`。
  - **Antigravity**：通过官方 `agy usage --json` 同步。主卡优先显示 Gemini，点「更多模型」可核对 CLI 实际返回的 Claude / GPT 等分组及重置时间。
  - **Claude Code**：通过 Claude Code 2.1.80 及以上版本的状态栏字段采集额度，保留原状态栏配置，不主动发送对话。
  - **DeepSeek**：支持官方余额接口 `api.deepseek.com/user/balance`，设置页内置 **「测试」** 按钮，粘入 Key 当场验证余额与错误提示。
  - **Cursor / OpenCode**：原生支持 API Key 或自定义命令接入。
- **额度与来源**　每个平台独立刷新。点击平台徽标查看采集时间、上次检查时间、附加窗口和失败原因，也能单独重试。网络异常时保留可核对的旧读数。到期窗口显示「待同步」，不推算已恢复的额度。
- **自定义排序开关 + 拖拽排序**：在「设置 → 平台管理」中可开启/关闭「自定义平台排序」，开启后按住左侧 `≡` 手柄拖拽（或点 `↑ / ↓` 微调），自由把最关心的 3 个平台排到最前。
- **一键预设模板与无限扩展**：在「设置 → 扩展平台」内置 **硅基流动（SiliconFlow）、Kimi / Moonshot、OpenRouter、自定义 CLI / OpenCode、通用 HTTP / 中转站（OneAPI / NewAPI）** 5 套开箱模板，无需改代码即可接入任意新 Agent。
- **亮 / 暗双主题原生界面**：默认浅色模式，支持切换深色或跟随系统昼夜变化，下拉弹窗与设置窗口实时同步。
- **一键命令行诊断**：提供 `agentBar --diagnose`，快速排查每个平台的探测与同步状态（不输出任何密钥）。

---

## 使用方法

### 1. 下载与安装（macOS 14+）

#### 方式一　下载安装包

[**agentBar v0.3.3**](https://github.com/zhixiang-luo/agentBar/releases/tag/v0.3.3) 适用于 Apple Silicon（arm64）和 macOS 14 及以上系统。升级前请先退出正在运行的旧版。原有的显示方式、排序和已选平台会保留。

- [下载 DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.3.3/agentBar-v0.3.3-macos.dmg)，双击打开后将 `agentBar.app` 拖入 `Applications`。
- [下载 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.3.3/agentBar-v0.3.3-macos.zip)，解压后打开 `agentBar.app`。

此版本使用本地签名，未经 Apple 公证。可用 [SHA256SUMS.txt](https://github.com/zhixiang-luo/agentBar/releases/download/v0.3.3/SHA256SUMS.txt) 核对下载文件，或按下方说明从源码构建。

#### 方式二：从源码编译（开发者）

> 仅需 Apple **Command Line Tools**，无需安装完整版 Xcode。

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar

# 1. 运行全套单元测试
./scripts/run-tests.sh

# 2. 编译 Release 并打包独立应用（dist/agentBar.app）
./scripts/build-app.sh

# 3. 打包 DMG 与 ZIP 发布产物（可选）
./scripts/package-release.sh

# 4. 安装到「应用程序」目录并启动
cp -R dist/agentBar.app /Applications/
open /Applications/agentBar.app
```

- **开机自启（可选）**：打开 macOS「系统设置 → 通用 → 登录项与扩展」，将 `/Applications/agentBar.app` 添加进去即可。

### 2. 日常使用

1. **看额度**：点击屏幕**右上角菜单栏的开口仪表盘图标**展开面板，默认一屏看清排在前 3 位的平台，超过 3 个直接滚轮下滑查看。
2. **切「剩余 / 已用」**：点击面板左下角的「显示」胶囊，一键切换剩余百分比或已用百分比。
3. **调顺序**：点击右上角 `⚙` 打开「设置 → 平台管理」，开启「**自定义平台排序**」，拖拽左侧 `≡` 手柄或点 `↑ / ↓` 把主力平台排到前 3 位。
4. **切主题**：在「设置 → 平台管理 → 外观模式」中自由选择「浅色 / 深色 / 跟随系统」。

### 3. 各平台接入速查

如需 DeepSeek、Cursor 或 OpenCode，请先在「平台管理」勾选对应平台。测试草稿不会保存密钥。「保存并刷新相关平台」只会重新查询受改动影响且已开启的平台。

| 平台 | 接入步骤 | 耗时 |
| :--- | :--- | :--- |
| **Codex** | 只要本机登录过 Codex，打开即自动同步（若未开启系统代理，可在「设置 → 密钥与代理」填写代理地址如 `http://127.0.0.1:7897`） | 0 秒（自动） |
| **Antigravity** | 需要 `agy` 1.5.22 或更新版。安装用 `brew install --cask antigravity-cli`，升级用 `brew upgrade --cask antigravity-cli`。登录失效时点卡片「复制登录命令」，在终端完成登录后点「重试」。网络故障会自动重试 | 30 秒 |
| **Claude Code** | 在面板或「设置 → 平台管理」点「**一键开启**」安装官方 `statusLine` 钩子，下次对话即实时同步 | 5 秒 |
| **DeepSeek** | 前往 `platform.deepseek.com` 复制 API Key → 粘入「设置 → 密钥与代理」→ 点「**测试**」确认余额 → 点「**保存并刷新相关平台**」→ 在平台管理中开启 DeepSeek | 15 秒 |
| **硅基流动 / Kimi / OpenRouter / 中转站 / OpenCode** | 点面板底栏「`+ 导入平台`」→ 选一键模板粘贴 Key 或命令 → 点「**立即测试采集**」→ 保存 | 15 秒 |

> 详细接入说明与自定义 JSON 协议规范见 [docs/PROVIDER_GUIDE.md](docs/PROVIDER_GUIDE.md)。

### 4. 遇到未同步？一键诊断

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose

# 仅检查已开启的反重力，直接查询官方 CLI
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

诊断会运行已启用的采集方式，显示各平台的连接状态、额度和待同步提示。转发诊断内容前请检查自定义平台字段和账户读数。

---

## 开源说明与隐私边界

- **隐私与安全承诺**：
  - 配置与密钥以本地 JSON 文件保存在 `~/.config/agentbar/`。请求会发送到相应服务或你配置的接口，网络连接会使用当前代理设置。请勿公开配置文件。
  - 本机 Token 统计读取会话日志，不会将对话内容发给统计服务。请仅配置可信的扩展命令和接口。
- **开源协议**：本项目基于 [MIT License](LICENSE) 开源，可自由使用、修改与分发。
- **欢迎贡献**：想新增你常用的 AI Agent 平台适配器？只需新增 1 个实现 `QuotaProvider` 协议的 Swift 文件即可，详情见 [CONTRIBUTING.md](CONTRIBUTING.md)。

---

## 文档导航

- [系统架构与采集原理](docs/ARCHITECTURE.md)
- [平台接入与自定义扩展手册](docs/PROVIDER_GUIDE.md)
- [测试说明与发布验收清单](docs/TESTING.md)
- [离线 UI 交互原型](docs/prototype.html)
- [贡献指南](CONTRIBUTING.md)
- [版本更新日志](CHANGELOG.md)

---

## 路线图

- [x] **v0.1.0**：macOS 原生单图标菜单栏应用、内置 6 平台与自定义命令/HTTP 扩展引擎
- [x] **v0.2.0**：macOS 原生毛玻璃亮/暗双主题、极简开口仪表菜单栏图标、浅色小猪 App 图标、默认 3 卡片高度与自动滚动、拖拽排序与开关、Antigravity 精简 & 三平台最高档会员自适应、DeepSeek 即时测试、一键预设模板库与 DMG/ZIP 正式发布
- [x] **v0.3.0**　设置中的本机用量、分平台刷新、到期状态与可选通知。
- [x] **v0.3.1**　修复刷新箭头闪动、被裁切和查询结束后继续旋转的问题。
- [x] **v0.3.3**　更新反重力额度查询和代理支持，增加模型明细、失败重试与自定义平台删除确认。
- [ ] **后续版本**　应用内开机自启开关、更多平台与多语言界面支持。
- [ ] **v1.0.0（跨平台）**：在 macOS 版体验打磨稳定后，推进 Tauri v2 + Rust **Windows 系统托盘版本**

<p align="center">
  <a href="assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="100" height="100" alt="agentBar" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <strong>简体中文</strong> &nbsp;·&nbsp; <a href="docs/i18n/README.zh-Hant.md">繁體中文</a> &nbsp;·&nbsp; <a href="README.en.md">English</a> &nbsp;·&nbsp; <a href="docs/i18n/README.ja.md">日本語</a> &nbsp;·&nbsp; <a href="docs/i18n/README.ko.md">한국어</a><br/>
  <a href="docs/i18n/README.es.md">Español</a> &nbsp;·&nbsp; <a href="docs/i18n/README.fr.md">Français</a> &nbsp;·&nbsp; <a href="docs/i18n/README.de.md">Deutsch</a> &nbsp;·&nbsp; <a href="docs/i18n/README.pt-BR.md">Português (Brasil)</a> &nbsp;·&nbsp; <a href="docs/i18n/README.ru.md">Русский</a>
</p>

<p align="center">
  在 macOS 菜单栏或 Windows 系统托盘，一眼看清 AI 编程工具还剩多少额度、何时重置。
</p>

<p align="center">macOS 14+ · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.2">v0.4.2</a> &nbsp; · &nbsp; Windows 10/11 · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.3">v0.4.3</a> &nbsp; · &nbsp; MIT</p>

<!-- offline-link -->
<p align="center"><a href="https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-guides.zip">下载离线说明与全部截图 · ZIP</a></p>
<!-- /offline-link -->

## 下载与安装

| 系统 | 下载 | 安装 |
| --- | --- | --- |
| Windows 10 / 11 便携预览版 | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-arm64.zip) | Intel、AMD 电脑通常选 x64，ARM 电脑选 ARM64。解压到固定目录，双击 `agentBar.exe`。 |
| macOS 14 及以上，Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.zip) | 退出旧版，打开镜像或解压 ZIP，将 `agentBar.app` 拖入「应用程序」并打开。 |

核对下载文件可用 [macOS SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/SHA256SUMS.txt) · [Windows SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/SHA256SUMS.txt)。Windows 版未签名，macOS 包采用本地签名，未经 Apple 公证。升级前请先退出旧版。Windows 已接入 Claude Code 时请保持 EXE 路径不变。

### 界面语言

应用默认使用**简体中文**。本页顶部的语言链接只切换说明文档。应用内的语言选择会在下次启动时保留。

- **Windows**　点托盘图标，再点左下角的地球图标。按语言自称选择，可先[看语言选择页](assets/windows/languages-zh-Hans.png)。
- **macOS**　点菜单栏图标 → 齿轮 →「平台管理」→「界面语言」。切换语言会保留自定义名称、密钥和命令。

## Windows 托盘面板

左键或右键点托盘图标，查看三家的**剩余百分比**和重置倒计时。面板跟随系统切换浅色和深色。以下是 Windows 原生窗口截图，额度采用演示数据。

默认使用**双列卡片**，短期和每周额度并排显示。想节省屏幕空间，点右上角齿轮，在**设置 → 面板布局**选择**紧凑列表**。选择后会立即返回概览，重启仍会保留。也可以按 `F10` 打开系统菜单，在「面板布局」里切换。

<p align="center">
  <a href="assets/windows/tray-zh-Hans.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-zh-Hans.png" width="46%" alt="浅色双列卡片" /></a>
  <a href="assets/windows/compact-dark-zh-Hans.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/compact-dark-zh-Hans.png" width="46%" alt="深色紧凑列表" /></a>
</p>

[查看布局设置](assets/windows/settings-zh-Hans.png) · [深色双列卡片](assets/windows/tray-dark-zh-Hans.png) · [浅色紧凑列表](assets/windows/compact-zh-Hans.png)

[查看反重力模型明细](assets/windows/detail-zh-Hans.png) · [首次接入 Claude Code](assets/windows/setup-zh-Hans.png) · [查看 Claude Code 详情](assets/windows/claude-zh-Hans.png) · [安装、卸载与构建说明](Windows/README.md)

- 点击平台查看精确重置时间和其他模型。剩余不超过 10% 时标红。旧读数会标明来源状态，超过重置时间就等待新数据。
- 每 3 分钟自动刷新。点齿轮左侧的刷新按钮或按 `F5` 可立即重试。登录失效后请先在终端登录，再手动刷新。
- 用 `Tab` 和 `Enter` 操作，`Esc` 返回或收起。托盘不可用时会显示可最小化的独立窗口。

| 平台 | 首次使用 |
| --- | --- |
| Codex | 安装支持 `app-server` 的 Codex CLI，在终端登录订阅账号。 |
| Claude Code | 推荐 2.1.80 或更新版本，点 Claude Code →「接入 Claude Code 额度」。确认后重启 Claude Code，用有资格的订阅账号完成一次对话。已有其他 `statusLine` 命令时会保留原设置，停止接入。 |
| Antigravity（反重力） | 使用支持 `agy login --status` 的 agy 1.5.28 或更新版本，执行 `agy login`。通过 `agy usage --json` 获取 Gemini 和其他模型组。 |

请让命令行工具在 `PATH` 中可用。Windows 版目前支持上表三家。用量统计、自定义平台和系统通知仅在 macOS 版提供。

## macOS 菜单栏

<p align="center">
  <a href="assets/ui-preview.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/ui-preview.png" width="762" alt="双列卡片与紧凑列表，示例额度" /></a>
</p>

[查看布局设置](assets/macos/settings-zh-Hans.png) · [深色双列卡片](assets/macos/dual-dark-zh-Hans.png) · [浅色紧凑列表](assets/macos/compact-zh-Hans.png)

默认使用**双列卡片**，短周期和周额度并排显示。想一次多看几个平台，点右上角齿轮 → **平台管理 → 通用 → 面板布局 → 紧凑列表**。切换立即生效，重启后保留。上图左侧是浅色双列，右侧是深色列表，使用演示数据。

菜单栏只占一个图标，不占用 Dock。面板可随内容增高，超过 520 pt 的内容可以滚动查看。

- **读懂进度条**　点顶部「剩余 / 已用」切换百分比。升级保留原有选择，新配置默认显示已用。进度条按平台着色，剩余不超过 20% 时标红。余额按金额和参考满额显示，无限额度单独标明。
- **查看详情**　点平台名称可查看数据来源、采集时间、上次检查时间和额外额度，也可只刷新该平台。网络异常时旧读数变灰，到期后显示「待同步」。
- **关注附加额度**　反重力和 Codex 的附加额度若有可信读数剩余不超过 20%，面板会标出剩余比例最低的一项。点提示可查看详情，不会增加系统通知。
- **调整平台顺序**　在「设置 → 平台管理」开启自定义排序，拖动 `≡` 或用上下箭头微调。未检测到的平台可自动隐藏，待配置项可从底部展开。
- **外观与退出**　默认浅色，可在「平台管理」选择深色或跟随系统。点左上角的 agentBar 菜单可退出。需要登录时自动启动，可在 macOS「系统设置 → 通用 → 登录项与扩展」添加 `agentBar.app`。
- **系统通知**　低额度通知默认关闭。在「平台管理」开启并授权后，每个有明确重置时间的主额度窗口在剩余不超过 20% 时每周期最多提醒一次。历史、已过期或未核实的读数和余额均跳过。

### 反重力额度

使用官方 `agy usage --json` 查询，需 agy 1.5.22 或更新版本。主卡优先展示 Gemini，点「反重力」标题或额度提示，查看套餐实际返回的其他模型组和各自的重置时间。

网络错误会自动重试。若显示「已暂停」，从卡片复制登录命令，在终端完成登录，再点该卡片上的「重试」。刷新全部会跳过已暂停的平台。Gemini API Key 登录无法提供此类账号额度。

| 浅色 · [仓库原图](./assets/antigravity-light.png) | 深色 · [仓库原图](./assets/antigravity-dark.png) |
| --- | --- |
| ![反重力浅色卡片、详情和重试示例](https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/antigravity-light.png) | ![反重力深色卡片、详情和重试示例](https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/antigravity-dark.png) |

### 接入平台

macOS 新配置默认开启 Codex、Antigravity 和 Claude Code。可在「平台管理」选择其他平台。

| 平台 | 接入方式 |
| --- | --- |
| Codex | 在本机登录。优先查询账号额度，离线时可从本机会话记录读取。需要代理时，在「设置 → 密钥与代理」填写地址。 |
| Antigravity | 用 `brew install --cask antigravity-cli` 安装，或用 `brew upgrade --cask antigravity-cli` 升级，再按卡片提示登录。 |
| Claude Code | 使用 2.1.80 及以上版本，在「平台管理」点「一键开启」。macOS 版会备份已有 `statusLine` 配置并链式调用原命令。下一次订阅会话提供数据后即可查看。 |
| DeepSeek | 在「密钥与代理」填入 API Key，点「测试」查看官方余额，再点「保存并刷新相关平台」并开启该平台。测试不会保存草稿。 |
| Cursor / OpenCode | 在「密钥与代理」配置 Cursor 团队管理密钥与参考预算，或填写输出标准额度 JSON 的 OpenCode 命令。 |
| 硅基流动、Kimi、OpenRouter、自定义命令或 HTTP 接口 | 点右下角「+ 添加平台」，选择模板并填写配置，点「立即测试采集」核对结果后保存。 |

详见[平台接入与自定义扩展手册](docs/PROVIDER_GUIDE.md)。

### 本机 Token 统计

打开「设置 → 使用量」查看 Codex 会话、归档和 Claude Code 项目日志。默认显示最近 7 个本地自然日，也可切换至今天或近 30 天。点柱子查看单日，再点一次返回整个区间。点平台行展开模型，悬停模型名查看缓存明细。以下界面使用演示数据。

| 近 7 天 · [仓库原图](./assets/usage-light.png) | 近 30 天 · [仓库原图](./assets/usage-dark.png) |
| --- | --- |
| ![浅色用量总览](https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/usage-light.png) | ![深色模型明细](https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/usage-dark.png) |

输入已含缓存，合计只加输入和输出。本机多账号可能合并统计，其他设备及缺失日志无法计入，实际账单可能不同。进入此页时才扫描最近 30 天的用量记录。「重新统计」增量检查文件，不查询平台额度。关闭「平台管理 → 本机用量统计」会清空内存索引，订阅额度查询照常运行。

## macOS 诊断与源码构建

诊断会运行已启用的采集方式。分享输出前，请检查自定义字段和账户读数。

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose

# 仅对已启用的反重力执行实时检查
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

使用包含 Swift 6 的 Apple Command Line Tools 构建 macOS 版。Windows 版请参阅[单独的构建说明](Windows/README.md)。

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar
./scripts/run-tests.sh
./scripts/build-app.sh
# 可选，生成 macOS DMG、ZIP 和校验文件
./scripts/package-release.sh
```

构建完成后，可从 `dist/agentBar.app` 打开，或退出旧版后将应用拖入「应用程序」。

## 隐私与开源

macOS 设置和 API 密钥以 JSON 文件保存在 `~/.config/agentbar/`。Windows 将语言和布局偏好保存在 `%APPDATA%\agentBar`，将 Claude 额度缓存保存在 `%LOCALAPPDATA%\agentBar`。请勿公开配置文件。用量统计在本机完成，额度请求发往相应服务或你配置的接口。自定义命令会在本机执行，请仅使用可信来源。

项目采用 [MIT 许可证](LICENSE)。可查阅[系统架构](docs/ARCHITECTURE.md)、[测试与发布验收](docs/TESTING.md)、[贡献指南](CONTRIBUTING.md)和[更新日志](CHANGELOG.md)。[早期交互原型](docs/prototype.html)保留旧版设计，下载后可离线查看。

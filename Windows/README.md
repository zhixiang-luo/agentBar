# agentBar for Windows · 便携预览版

<p align="center">
  <a href="../README.md">简体中文</a> &nbsp;·&nbsp; <a href="../docs/i18n/README.zh-Hant.md">繁體中文</a> &nbsp;·&nbsp; <a href="../README.en.md">English</a> &nbsp;·&nbsp; <a href="../docs/i18n/README.ja.md">日本語</a> &nbsp;·&nbsp; <a href="../docs/i18n/README.ko.md">한국어</a><br/>
  <a href="../docs/i18n/README.es.md">Español</a> &nbsp;·&nbsp; <a href="../docs/i18n/README.fr.md">Français</a> &nbsp;·&nbsp; <a href="../docs/i18n/README.de.md">Deutsch</a> &nbsp;·&nbsp; <a href="../docs/i18n/README.pt-BR.md">Português (Brasil)</a> &nbsp;·&nbsp; <a href="../docs/i18n/README.ru.md">Русский</a>
</p>

[返回项目主页](../README.md) · [下载 Windows v0.4.3](https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.3) · [上一版 Windows v0.4.1](https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.1) · [旧版 v0.4.0](https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.0)

## 安装与使用

1. 大多数 Windows 10 / 11 电脑选 x64，搭载高通等 ARM 处理器的电脑选 ARM64。可在「设置 → 系统 → 系统信息」核对系统类型。
2. 解压到自己的固定目录，双击 `agentBar.exe`。程序会在任务栏通知区域显示小猪图标，找不到时展开隐藏图标。便携预览版未做代码签名。请核对发布页的 SHA256SUMS.txt。
3. 左键或右键点图标，查看各平台的剩余额度与重置倒计时。默认简体中文。点左下角的地球图标选择语言，右下角退出。版本升级前先退出旧版，并将新 EXE 放在原位置。

## 切换面板布局

首次安装或从旧版升级，默认使用**双列卡片**。每个平台的短期和每周额度并排显示。想节省屏幕空间，点右上角齿轮，在**设置 → 面板布局**里选择**紧凑列表**。选中后立即返回概览，重启后保留选择。两种布局都跟随系统的浅色或深色外观。

<p align="center">
  <a href="../assets/windows/tray-zh-Hans.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-zh-Hans.png" width="46%" alt="Windows 浅色双列卡片" /></a>
  <a href="../assets/windows/compact-dark-zh-Hans.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/compact-dark-zh-Hans.png" width="46%" alt="Windows 深色紧凑列表" /></a>
</p>

[查看布局设置](../assets/windows/settings-zh-Hans.png) · [深色双列卡片](../assets/windows/tray-dark-zh-Hans.png) · [浅色紧凑列表](../assets/windows/compact-zh-Hans.png)

上图是 Windows 原生界面，使用演示数据。也可按 `F10`，在标准菜单的「面板布局」中切换。两种布局共用相同的额度读数，切换布局不会额外查询平台。

## 查看额度

点平台进入详情，查看采集时间、按本机时区显示的重置时间及附加模型。余量不超过 10% 时标红，过期后等待新读数。点齿轮左侧的刷新按钮可立即查询，正常情况下每 3 分钟自动刷新。

[语言选择](../assets/windows/languages-zh-Hans.png) · [反重力详情](../assets/windows/detail-zh-Hans.png) · [首次连接 Claude](../assets/windows/setup-zh-Hans.png) · [Claude 详情](../assets/windows/claude-zh-Hans.png)

- 在面板内用 Tab、Shift+Tab 或上下方向键移动焦点，Enter 或空格选择，Esc 返回或收起，F5 刷新。模型较多时用 Page Up 和 Page Down 翻页。
- 按 F10 或菜单键可打开标准 Windows 菜单。系统无法注册托盘图标时会显示可拖动、可最小化的独立面板。托盘恢复后面板会自动收起。

## 首次接入

| 平台 | 首次使用 | 额度来源 |
| --- | --- | --- |
| Codex | 安装支持 app-server 的 Codex CLI，在终端完成订阅账号登录。 | 启动本地 `codex app-server` 并请求 `account/rateLimits/read`。只显示账号实际返回的窗口。 |
| Claude Code | 需要能输出订阅额度的版本（建议 2.1.80 及以上）。点 Claude Code 卡片，选择「接入 Claude Code 额度」，确认后重启 Claude Code 并完成一次订阅对话。 | 通过官方 statusLine 接收 5 小时和 7 天窗口。刷新只读取本机缓存，agentBar 不会自动发送提示词。 |
| Antigravity | 安装支持 `agy login --status` 的 agy（1.5.28 及以上，推荐新版），先在终端执行 `agy login`。 | 静默核对登录后查询 `agy usage --json`。分开显示 Gemini 和返回的附加模型组。 |

从开始菜单启动时，命令行工具应可从当前用户的 PATH 直接找到。程序还检查常见的 npm、WinGet 和用户安装目录。新安装命令行工具后建议退出并重新启动 agentBar。看到登录提示时，请先在终端完成登录，再按 F5 或点右上角的刷新图标。缺少数据或已过重置时间的窗口不会假定为满额。当前预览版仅覆盖上表三家，尚未提供 macOS 的用量统计、自定义平台及提醒。

## 本机数据与移除

- 语言和布局分别保存在 `%APPDATA%\agentBar\language.txt` 和 `%APPDATA%\agentBar\layout.txt`。Claude 的额度及更新时间保存在 `%LOCALAPPDATA%\agentBar\claude-code.json`，不记录会话文本。
- 接入 Claude 需要 Windows PowerShell。程序只在确认后修改 `%USERPROFILE%\.claude\settings.json` 或 `CLAUDE_CONFIG_DIR` 下的设置文件。已有文件会先在同一目录备份为 `settings.json.agentBar-*.bak`。备份可能含原配置中的敏感信息，请保留在私人目录。
- 已有其他状态栏命令时会停止接入，保留原配置。若接入后移动了 EXE，可再次点接入以更新路径。卸载前先在 Claude Code 详情中停止采集，再退出并移除 EXE。可按需删除上述语言、布局和额度文件。
- 预览版只读取 CLI 提供的数据。网络与代理取决于相应 CLI 的配置。请勿将个人配置、日志或真实额度缓存提交到仓库。

## 自行构建

在本目录使用 Go 1.23 或更新版本。应用运行时只使用标准库和 Windows API。首次运行 `go generate .` 会下载构建工具 [go-winres v0.3.3](https://github.com/tc-hib/go-winres/releases/tag/v0.3.3)，生成资源管理器图标与版本信息。PowerShell 示例会构建与本机相同架构的 GUI 程序，并用隔离目录测试 Claude 接入。

```powershell
$env:CGO_ENABLED = "0"
go generate .
go build -trimpath -buildvcs=false -ldflags="-H=windowsgui -s -w" -o agentBar.exe .
$env:AGENTBAR_TEST_EXE = (Resolve-Path .\agentBar.exe).Path
go test -v ./...
(Start-Process .\agentBar.exe -ArgumentList '--self-test' -Wait -PassThru).ExitCode
```

完整的状态栏测试还需要 Git for Windows。自检会创建窗口、托盘图标、十种语言的面板和标准菜单，随后退出。返回 0 表示通过，14 表示备用窗口失败，17 表示系统未接受托盘图标但备用面板可用，18 表示面板绘制失败。自检不查询账号。跨平台构建脚本见 [package-windows.sh](../scripts/package-windows.sh)。

# agentBar for Windows · 便携预览版

[返回项目主页](../README.md) · [English overview](../README.en.md) · [下载最新版](https://github.com/zhixiang-luo/agentBar/releases/latest)

## 安装与使用

1. 大多数 Windows 10 / 11 电脑选 x64，搭载高通等 ARM 处理器的电脑选 ARM64。可在「设置 → 系统 → 系统信息」核对系统类型。
2. 解压到自己的固定目录，双击 `agentBar.exe`。程序仅在任务栏通知区域显示图标，找不到时展开隐藏图标。便携预览版未做代码签名。请核对发布页的 SHA256SUMS.txt。
3. 左键或右键点击托盘图标。每 3 分钟自动刷新，也可手动刷新。点平台或额度行查看读数与重置时间，时间按本机时区显示。选择「语言」可切换 10 种语言，默认简体中文。选择「退出」会关闭程序。

如果系统拒绝注册托盘图标，agentBar 会显示小窗口，点击「打开菜单」可以操作相同的菜单。托盘恢复后窗口会自动隐藏。

| 平台 | 首次使用 | 额度来源 |
| --- | --- | --- |
| Codex | 安装支持 app-server 的 Codex CLI，在终端完成订阅账号登录。 | 启动本地 `codex app-server` 并请求 `account/rateLimits/read`。只显示账号实际返回的窗口。 |
| Claude Code | 需要能输出订阅额度的版本（建议 2.1.80 及以上）。在托盘选择「接入 Claude Code 额度」，确认后重启 Claude Code 并完成一次订阅对话。 | 通过官方 statusLine 接收 5 小时和 7 天窗口。刷新只读取本机缓存，agentBar 不会自动发送提示词。 |
| Antigravity | 安装支持 `agy login --status` 的 agy（1.5.28 及以上，推荐新版），先在终端执行 `agy login`。 | 静默核对登录后查询 `agy usage --json`。分开显示 Gemini 和返回的附加模型组。 |

从开始菜单启动时，命令行工具应可从当前用户的 PATH 直接找到。程序还检查常见的 npm、WinGet 和用户安装目录。新安装命令行工具后建议退出并重新启动 agentBar。看到登录提示时，请先在终端完成登录，再点「立即刷新」。缺少数据或已过重置时间的窗口不会假定为满额。当前预览版仅覆盖上表三家，尚未提供 macOS 的用量统计、自定义平台及提醒。

## 本机数据与移除

- 语言选择保存在 `%APPDATA%\agentBar\language.txt`。Claude 的额度及更新时间保存在 `%LOCALAPPDATA%\agentBar\claude-code.json`，不记录会话文本。
- 接入 Claude 需要 Windows PowerShell。程序只在确认后修改 `%USERPROFILE%\.claude\settings.json` 或 `CLAUDE_CONFIG_DIR` 下的设置文件。已有文件会先在同一目录备份为 `settings.json.agentBar-*.bak`。备份可能含原配置中的敏感信息，请保留在私人目录。
- 已有其他状态栏命令时会停止接入，保留原配置。若接入后移动了 EXE，可再次点接入以更新路径。卸载前先在托盘取消 Claude Code 接入，再退出并移除 EXE。可按需删除上述语言和额度文件。
- 预览版只读取 CLI 提供的数据。网络与代理取决于相应 CLI 的配置。请勿将个人配置、日志或真实额度缓存提交到仓库。

## 自行构建

在本目录使用 Go 1.23 或更新版本，无第三方 Go 模块。PowerShell 示例会构建与本机相同架构的 GUI 程序，并用隔离目录测试 Claude 接入。

```powershell
$env:CGO_ENABLED = "0"
go build -trimpath -buildvcs=false -ldflags="-H=windowsgui -s -w" -o agentBar.exe .
$env:AGENTBAR_TEST_EXE = (Resolve-Path .\agentBar.exe).Path
go test -v ./...
(Start-Process .\agentBar.exe -ArgumentList '--self-test' -Wait -PassThru).ExitCode
```

完整的状态栏测试还需要 Git for Windows。自检会创建隐藏窗口、图标和各语言菜单，随后退出。返回 0 表示成功，14 表示备用窗口失败，17 表示系统未接受托盘图标但备用窗口可用。自检不查询账号。跨平台构建脚本见 [package-windows.sh](../scripts/package-windows.sh)。

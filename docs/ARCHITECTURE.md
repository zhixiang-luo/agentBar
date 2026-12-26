# agentBar 架构与扩展

macOS 版使用 SwiftUI 和 AppKit。Windows 便携预览版使用 Go，代码在 [Windows](../Windows/) 目录。两个客户端独立构建，共用相同的语言选项。下文的采集、配置和界面说明适用于 macOS。Windows 的使用与构建见[托盘版说明](../Windows/README.md)。

## 1. macOS 代码结构

| 目录 | 职责 |
| --- | --- |
| [App](../Sources/agentBar/App/) | `AgentBarStore` 调度平台查询，跟踪各自的检查状态，处理配置变更。设置窗口与菜单面板共享这份状态。 |
| [Models](../Sources/agentBar/Models/) | `AgentQuotaSnapshot` 保存平台标识、来源、采集时间、额度和失败信息。`AppConfig` 保存语言、外观、平台排序和采集配置。`ProviderPreset` 提供新建扩展平台的模板。 |
| [Providers](../Sources/agentBar/Providers/) | 每个采集器实现 `QuotaProvider` 协议。内置平台在 `ProviderRegistry` 注册，用户扩展由 `CustomProvider` 处理。 |
| [Services](../Sources/agentBar/Services/) | 管理配置、网络、子进程、文件监听、额度通知、状态栏脚本及本机 Token 统计。 |
| [Views](../Sources/agentBar/Views/) | `MenuBarPopoverView` 展示额度，`QuotaDetails` 展示来源和附加窗口。`SettingsView` 包含平台管理、使用量、密钥与代理、扩展平台四个标签。 |
| [Localization](../Sources/agentBar/Localization/) | `AppLanguage` 管理语言和格式化。界面使用稳定的键选择文案，语言切换保留配置中的平台标识和用户输入。 |

### 语言和显示

- 两端默认均为简体中文，共 10 种界面语言。macOS 从「设置 → 平台管理 → 界面语言」切换。Windows 从面板左下角的地球图标切换，词条位于 [language.go](../Windows/language.go)。
- Windows 的 [dashboard.go](../Windows/dashboard.go) 处理额度分组、卡片和交互区域，[dashboard_windows.go](../Windows/dashboard_windows.go) 管理 Win32 浮窗与键盘事件。[drawing_windows.go](../Windows/drawing_windows.go) 用 GDI 渲染字体并合成透明窗口。[托盘主循环](../Windows/tray_windows.go) 保留 F10 标准菜单和无托盘时的备用路径。
- Windows 版的「设置 → 面板布局」与 F10 菜单共用同一项偏好。布局单独存放在 `%APPDATA%\agentBar\layout.txt`，缺失或无法识别时使用双列卡片。紧凑列表和双列卡片共用额度窗口、倒计时与 10% 剩余警戒线，切换不影响语言文件或刷新周期。
- macOS 的 `QuotaWindow` 可表示已用百分比或账户余额。顶部可切换剩余或已用，余额始终显示金额并按参考满额计算进度。正常进度条按平台着色，可信读数的剩余比例不超过 20% 时标红。过期窗口等待新数据，旧读数变灰，无限额度只显示权益。
- `AppConfig.panelLayout` 默认值为 `dualColumn`，旧配置缺少此项或值未知时也使用双列。`compactList` 对应紧凑列表。布局只改变展示，切换不会重新采集、改动排序或覆盖凭据草稿。
- [PanelRow](../Sources/agentBar/Models/PanelReadings.swift) 按已有顺序将同组相邻的百分比周期配对。两种布局共用 [PanelReadingsView](../Sources/agentBar/Views/PanelReadingsView.swift)。单周期、余额、带详细说明的读数和无限额度不参与配对。
- 菜单面板宽 332 pt，内容区最高 520 pt，超过后滚动。正常双窗口卡片一般可显示三个平台，附加提示、长文案和更多额度窗口会改变实际高度。

### 配置和网络

`ConfigStore` 在 `~/.config/agentbar/` 下管理 `config.json`、`providers.json` 和 `cache/`。配置可能含 API 密钥和代理信息，请勿提交或公开。

`HTTPClient` 使用 `URLSessionConfiguration.default`，支持系统代理、环境变量和手动指定代理。`ShellRunner` 直接执行 agy 时关闭标准输入，工作目录为独立临时目录。反重力采集器按手动设置、进程环境、系统静态代理的顺序选择代理，通过子进程环境传递。

## 2. macOS 额度来源

| 平台 | 采集方式 | 展示规则 |
| --- | --- | --- |
| Codex | 读取 `~/.codex/auth.json` 后查询 `wham/usage`。可从 `~/.codex/sessions/**/*.jsonl` 尾部读取 `rate_limits` 作为本地参考。 | 优先展示主额度，点徽标查看附加窗口及 Credits。未经核对的记录标为「本机记录」。 |
| Antigravity | 检查本地缓存，过期后调用官方 `agy usage --json`（1.5.22+）。登录重试跳过缓存。 | 主卡优先显示 Gemini，详情按模型组列出可用窗口。各窗口保留自己的重置时间。 |
| Claude Code | `ClaudeHookInstaller` 备份已有的 `statusLine` 配置并链式执行原命令。脚本写入 `~/.config/agentbar/cache/claude-code.json`。 | 显示状态栏实际提供的订阅额度。手动刷新只重读本地状态。 |
| DeepSeek | 调用 `GET https://api.deepseek.com/user/balance`。 | 区分零余额和字段缺失，展示可用余额及充值、赠送明细。 |
| Cursor | 调用 Admin Spend API 或读取本地缓存。 | 对照本机参考预算展示团队消费。 |
| OpenCode | 读取自定义命令的标准 JSON 输出或本地缓存。 | 按返回的窗口逐项展示。 |

## 3. 刷新和本机统计

- `AgentBarStore` 按平台合并重复查询，先返回的结果先显示。修改凭据、切换 Codex 账号或关闭平台时，相关的旧请求失效。网络错误时保留可核对的上次读数，区分采集时间和检查时间。
- `CacheWatcher` 监听缓存文件的原子替换，合并短时间内的改动。到达重置时间后窗口显示「待同步」。系统低额度通知默认关闭，只检查有明确重置时间的可信主窗口。
- `supplementalWarning` 在未铺开的附加百分比窗口中选取余量最低且剩余不超过 20% 的一项。已过期、暂停登录、历史和未核实数据不会触发面板提示。附加提示不参与系统通知和轮询调度。
- `TokenUsageScanner` 在使用量页读取 Codex 会话、归档及 Claude Code 项目日志。按本地自然日汇总最近 30 天的计数。文件身份、偏移、行尾摘要和去重信息保存在内存中。关闭统计或退出应用后释放。
- Codex 使用会话累计值的增量，Claude Code 使用消息与请求标识去重。输入包含缓存，输出包含推理，统计结果不换算成套餐百分比。

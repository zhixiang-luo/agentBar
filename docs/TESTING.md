# 测试说明与发布验收清单

以下是发布前检查项。勾选时请记录实际测试的系统、架构、应用版本及样本来源。模拟数据和真实账号结果应分开记录。

---

## 一、macOS 自动化测试

macOS 版使用 Swift 6 的 `Testing` 框架。在仓库根目录执行以下命令。

```bash
./scripts/run-tests.sh
```

### 基础解析与兼容性测试（`Tests/agentBarTests/AgentBarTests.swift`）
1. **Codex 本地 JSONL 会话日志解析**：验证 5 小时与周额度窗口百分比、套餐类型映射与健康度分级。
2. **Codex `wham/usage` 实时接口解析**：验证 `primary_window`、`secondary_window`、`reset_at` 与 `plan_type`。
3. **Codex 无 5 小时限额高级会员解析**：验证 `primary_window: null` 时自动展示 `周额度` 与 `全部额度`。
4. **Antigravity 普通会员额度 JSON 解析**。主卡优先显示 Gemini 的 5 小时和周额度，详情保留其他可用模型组。
5. **Antigravity 最高档会员额度 JSON 解析**：验证 `5h` 桶被禁用时自动展示 `周额度` 与 `全部额度`。
6. **DeepSeek 官方余额接口解析**：验证币种符号、充值/赠送明细及参考满额比例。
7. **自定义 HTTP JSON 路径数值提取**：验证嵌套点路径与数组下标提取（如 `balance_infos.0.total_balance`）。
8. **重置倒计时格式化**。验证临近重置、小时、跨日及到期等待新数据的显示。
9. **旧版配置文件向后兼容解析与自定义排序**：验证旧配置平滑升级（默认浅色、默认开启自定义排序）及 `orderIndex` 排序切换。

---

### 0.3.0 的新增回归测试

- [用量统计](../Tests/agentBarTests/UsageTests.swift)覆盖计数增量、归档和流式去重、分支、跨日与时区、超大响应行、半行写入和关闭统计。
- [额度更新](../Tests/agentBarTests/QuotaUpdateTests.swift)覆盖独立发布、在途请求、账号隔离、过期与提醒、事件排序、缓存时间、配置迁移、命令失败和临时目录里的钩子安装与恢复。

### 0.3.1 的刷新图标回归测试

- [额度更新测试](../Tests/agentBarTests/QuotaUpdateTests.swift)覆盖 200 毫秒延迟、旋转角度、并发查询、错误和取消后的计时状态。
- [ ] 分别在浅色和深色下快速读取缓存，检查右上角箭头是否保持静止、亮度稳定。
- [ ] 让两个平台先后返回。慢查询期间箭头应在按钮中央旋转，关闭再打开面板时仍完整可见。最后一个平台结束后箭头应立即停止，持续观察数秒确认没有再次闪动。
- [ ] 开启「减少动态效果」，慢查询时应显示「刷新中…」和静态箭头。

### 0.3.3 的反重力与设置回归

- [解析测试](../Tests/agentBarTests/AntigravityUsageTests.swift)覆盖嵌套字段、多个模型组、有效零值、占位时间、禁用与非法读数。
- [更新测试](../Tests/agentBarTests/QuotaUpdateTests.swift)覆盖旧版本保护、静默执行、暂停迁移、登录重试时断网、代理与错误分类、附加模型、无限额度和自定义草稿。
- [ ] 核对 `--diagnose antigravity` 和 `agy usage --json` 的有效窗口，检查「更多模型」的标签和重置时间。模拟断网后应能区分旧读数和当前状态。
- [ ] 删除自定义平台时点取消，应保留原配置。编辑未完成测试的草稿，原测试返回时应保持当前草稿无结果。

### 0.4.0 语言切换

- [ ] 首次启动及读取没有语言项的旧配置时，默认显示简体中文。原有的密钥、排序、平台开关及显示偏好保持不变。
- [ ] 在「设置 → 平台管理 → 界面语言」依次切换简体中文、繁體中文、English、日本語、한국어、Español、Français、Deutsch、Português (Brasil)、Русский。检查菜单、平台详情、四个设置标签、提醒、测试反馈和诊断输出。重启后保留选择。
- [ ] 用长文本检查德语、法语和俄语的标题、按钮和徽标。核对动态数值、占位符、零额度和重置时间。自定义名称、标签、命令、接口地址及密钥不应随语言切换而改写。
- [ ] 用模拟数据验证旧读数、登录暂停及未接入状态下的动作文案，确认切换语言不会触发额外采集。

## 二、macOS 构建与打包验证

```bash
# 1. 重新生成浅色系小猪图标（可选，build-app.sh 会自动检查）
./scripts/generate-icon.sh

# 2. 编译 Release 并打包 dist/agentBar.app + 本地 Ad-hoc 签名
./scripts/build-app.sh
./scripts/package-release.sh
codesign --verify --deep --strict dist/agentBar.app
(cd dist && shasum -a 256 -c SHA256SUMS.txt)
```

验证打包产物时检查以下项目。
- `dist/agentBar.app/Contents/MacOS/agentBar` 存在且可执行；
- `dist/agentBar.app/Contents/Resources/AppIcon.icns` 与 `logo.png` 存在；
- `Info.plist` 包含 `LSUIElement = true` 与 `CFBundleIconFile = AppIcon`。

---

## 三、macOS 本机采集诊断

```bash
./dist/agentBar.app/Contents/MacOS/agentBar --diagnose
./dist/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

诊断会实际运行已启用的采集方式，包括自定义命令。使用受控测试配置核对结果，确认输出不含密钥或 Token。转发前检查自定义字段、账号读数和错误内容。

---

## 四、macOS 手工 UI 验收清单

- [ ] **菜单栏极简**：顶部菜单栏只显示 1 个开口仪表盘图标，Dock 无图标。
- [ ] **浅色系小猪桌面图标**：在 Finder / 应用程序中显示浅色系小猪 + 双层进度条图标，面板内部不出现 Logo。
- [ ] **默认浅色 + 双主题切换**：默认浅色原生毛玻璃，设置页切换深色/跟随系统后立即生效且清晰可读。
- [ ] **卡片高度与自动滚动**。用三张双窗口示例卡检查默认高度。长文案、额外窗口或展开待接入项使内容超过 520 pt 时应能滚动，反复展开收起无顶部留白。
- [ ] **拖拽排序与开关**：在设置页开启/关闭自定义排序、拖拽或点击 `↑ / ↓`，主面板顺序实时同步。
- [ ] **DeepSeek 即时测试**：输入密钥点击「测试」后显示余额或当前语言的报错。
- [ ] 打开「使用量」，切换今天、近 7 天、近 30 天。点击同一根柱子两次，检查单日与整段数据可切换。
- [ ] 分别展开 Codex 和 Claude Code，核对输入、输出、缓存与模型合计。缺数据的平台不应显示为零。
- [ ] 在「平台管理」关闭统计并再次打开使用量页。检查页面显示已关闭。
- [ ] 确认过期窗口显示待同步，未到期窗口保持原值。检查单独刷新、断网读数和上次采集时间。
- [ ] 按需测试低额度提醒。首次需系统授权，同一个有效窗口在一个周期内最多提醒一次。

## 五、Windows 便携预览版

按 [Windows 使用与构建说明](../Windows/README.md) 准备工具链。在仓库根目录进入 `Windows`，执行 `go test ./...`。检查 [托盘语言测试](../Windows/language_test.go) 中的语言顺序、缺失词条回退和模型名保留。交叉编译只能确认构建是否成功，还需分别记录 Windows 实机测试结果。

- [ ] 在 Windows 10/11 上记录实际使用的 x64、ARM64 包和系统架构。解压到固定目录后检查启动、托盘图标、手动刷新和退出。
- [ ] 观察一次 3 分钟自动刷新。模拟缺少 CLI、登录失效和网络中断，检查提示和恢复。确认过期额度不会显示为已恢复。
- [ ] 通过托盘的「语言」菜单切换全部 10 种语言，确认模型原名不变，额度周期和状态随语言切换，重启后保留选择。
- [ ] 在隔离的 Claude Code 设置中验证接入与移除。既有钩子发生冲突时保留原配置。确认接入提示说明只保存额度数据，接入后保持 EXE 路径不变。

## 六、发布文件

- [ ] 核对 macOS DMG、macOS ZIP、Windows x64 ZIP、Windows ARM64 ZIP 的版本和包名与两份 README 一致。合并校验清单并按实际发布文件逐一核对。
- [ ] 确认发布包不包含私人配置、日志、备份、测试账号数据或本机绝对路径。检查 README 的远程图片与仓库原图链接。

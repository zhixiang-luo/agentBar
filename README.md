<p align="center">
  <a href="./assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="116" height="116" alt="agentBar 图标，点击查看仓库原图" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  在 macOS 菜单栏或 Windows 系统托盘查看 AI 编程工具的剩余额度和重置时间。
</p>

<p align="center">
  <strong>简体中文</strong> &nbsp;|&nbsp; <a href="README.en.md">English</a>
</p>

<p align="center">macOS 14+ · Windows 10/11 · SwiftUI / Go · v0.4.0 · MIT</p>

## 下载与安装

| 系统 | [v0.4.0 下载](https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.0) | 安装 |
| --- | --- | --- |
| macOS 14 及以上，Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/agentBar-v0.4.0-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/agentBar-v0.4.0-macos.zip) | 退出旧版，打开镜像或解压 ZIP，将 `agentBar.app` 拖入「应用程序」并打开。 |
| Windows 10 / 11，便携预览版 | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/agentBar-v0.4.0-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/agentBar-v0.4.0-windows-arm64.zip) | 按处理器架构下载，解压到固定目录后运行。 |

可用 [SHA256SUMS.txt](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/SHA256SUMS.txt) 核对下载文件。macOS 包采用本地签名，未经 Apple 公证。升级会保留已选平台、排序及显示偏好。

### 界面语言

默认使用**简体中文**。还可选择繁體中文、English、日本語、한국어、Español、Français、Deutsch、Português (Brasil) 和 Русский。

- **macOS**　点菜单栏图标 → 齿轮 →「平台管理」→「界面语言」。切换语言会保留已填写的自定义名称、密钥和命令。
- **Windows**　打开托盘菜单中的「语言」，按语言自称选择。

### Windows 便携预览版

托盘版提供 Codex、Antigravity 和 Claude Code 的额度查看。每 3 分钟自动刷新，也可以点「立即刷新」。如果系统不接受托盘图标，会显示备用窗口，点击「打开菜单」即可操作。

接入 Claude Code 前，请先把程序放在准备长期使用的目录。接入后请勿移动 EXE，Claude Code 的状态栏命令会使用该路径。已有其他状态栏钩子时，Windows 版会保留原设置并停止接入。详见 [Windows 使用与构建说明](Windows/README.md)。

## macOS 菜单栏

![agentBar 浅色与深色界面预览](https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/ui-preview.png)

[查看仓库原图](./assets/ui-preview.png) · [离线交互原型](docs/prototype.html)（下载后用浏览器打开）

菜单栏只占一个图标，不占用 Dock。点击图标即可看到常用平台的额度和重置倒计时。内容区最高 520 pt，通常能容纳三张双窗口卡片，超出后滚动查看。

- **读懂进度条**　新配置默认显示已用百分比。点左下角「显示」切换已用或剩余。颜色始终按剩余比例判断，剩余不超过 20% 时显示红色。余额按金额和设定的参考满额显示。
- **核对数据**　点平台徽标查看来源、采集时间、上次检查时间和附加额度，也可只刷新该平台。连接失败时旧读数变灰，已到重置时间的窗口显示「待同步」。
- **调整布局**　在「设置 → 平台管理」开启自定义排序，拖动 `≡` 或用上下箭头微调。未检测到的平台可自动隐藏，待配置项可从底部展开。
- **切换外观**　默认浅色，可在「平台管理」选择深色或跟随系统。需要登录时自动启动，可在 macOS「系统设置 → 通用 → 登录项与扩展」添加 `agentBar.app`。
- **低额度提醒**　默认关闭。在「平台管理」开启并授权后，每个有明确重置时间的窗口在剩余不超过 20% 时每周期最多提醒一次。旧读数、已到期窗口、未经核对的本机日志和余额均跳过。

### 反重力额度

使用官方 `agy usage --json` 查询，需 agy 1.5.22 或更新版本。主卡优先展示 Gemini，点「更多模型」查看套餐实际返回的其他模型组和各自的重置时间。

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
| 硅基流动、Kimi、OpenRouter、自定义命令或 HTTP 接口 | 点「+ 导入平台」，选择模板并填写配置，点「立即测试采集」核对结果后保存。 |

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

macOS 设置和 API 密钥以 JSON 文件保存在 `~/.config/agentbar/`。请勿公开配置文件。用量统计在本机完成，额度请求发往相应服务或你配置的接口。自定义命令会在本机执行，请仅使用可信来源。

项目采用 [MIT 许可证](LICENSE)。可查阅[系统架构](docs/ARCHITECTURE.md)、[测试与发布验收](docs/TESTING.md)、[贡献指南](CONTRIBUTING.md)和[更新日志](CHANGELOG.md)。

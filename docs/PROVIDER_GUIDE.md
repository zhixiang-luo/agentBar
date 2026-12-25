# 平台接入与自定义扩展手册

以下说明适用于 macOS。默认界面语言为简体中文，点菜单栏图标 → 齿轮 →「平台管理」→「界面语言」即可切换。本文使用简体中文菜单名。

Windows 便携预览版请看 [Windows 使用与构建说明](../Windows/README.md)。在托盘菜单中选择语言。接入 Claude Code 后请保持 EXE 的路径不变。遇到已有状态栏钩子时，Windows 版会保留原设置并停止接入。

## 一、macOS 内置平台

### 1. Codex

先在本机登录 Codex。agentBar 读取 `~/.codex/auth.json` 后查询账号额度。首次加载时也会检查 `~/.codex/sessions/**/*.jsonl` 尾部的同类额度记录，按事件时间挑选最新读数。无法核对归属的数据会标为「本机记录」。

主卡优先展示订阅额度。点平台名称查看附加额度与 Credits。需要指定代理时，在「设置 → 密钥与代理」填写地址，如 `http://127.0.0.1:7897`。

### 2. Antigravity（反重力）

需要 agy 1.5.22 或更新版本。使用 Homebrew 安装后，在终端运行 agy 并完成账号登录。

```bash
brew install --cask antigravity-cli
agy
```

已有 Homebrew 安装时可用 `brew upgrade --cask antigravity-cli` 升级。agentBar 使用 [Google 官方额度命令](https://antigravity.google/docs/cli/commands/usage/) `agy usage --json`，不发送提示词。Gemini API Key 登录无法查询账号额度，部分企业账户也可能不提供分模型读数。

| 看到的情况 | 如何处理 |
| --- | --- |
| 只有 Gemini | 点「反重力」标题查看其他分组。若仅有第三方读数，卡片会标明相应模型。未返回的额度不会补成 0%。 |
| 底部出现红色的模型提示 | 附加模型的剩余额度不超过 20%。点提示可核对各组数据和重置时间。它在两种布局中都可见，不会额外发系统通知。 |
| 网络异常 | 等待自动重试或检查代理。优先使用「密钥与代理」中的手动代理，其次是进程环境变量和系统静态代理。 |
| 已暂停 | 复制卡片上的登录命令，在终端完成登录后点卡片「重试」。重启和刷新全部均保留暂停。从 0.3.2 升级时会静默复查旧标记。 |
| 需要单独诊断 | 运行 `/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity`。仅检查已启用的反重力，跳过本地缓存，不改变运行中的暂停状态。 |

也可由可信脚本按下文的标准 JSON 格式写入 `~/.config/agentbar/cache/antigravity.json`。

### 3. Claude Code

使用 [Claude Code 2.1.80](https://github.com/anthropics/claude-code/releases/tag/v2.1.80) 或更新版本，在「平台管理」点「一键开启」。macOS 版会备份完整的 `statusLine` 配置并链式调用原命令。卸载时检测到外部修改会保留文件。旧版钩子只有命令备份时，会恢复原命令。

下一次 Claude Code 收到响应并提供额度字段后，数据会写入 `~/.config/agentbar/cache/claude-code.json`。手动刷新只重读本地状态，不发送新对话。可用字段取决于登录方式和套餐。

### 4. DeepSeek

前往 [DeepSeek 开放平台](https://platform.deepseek.com) 获取 API Key。在「设置 → 密钥与代理」输入后点「测试」，查看余额或错误原因。测试不会保存草稿。确认后点「保存并刷新相关平台」，再到「平台管理」开启 DeepSeek。

### 5. Cursor / OpenCode

在「平台管理」开启要使用的平台，在「密钥与代理」配置对应项目。

- Cursor 团队版或企业版需填写 Admin API Key 和月度预算。进度条以本机设定的预算为参考。
- OpenCode 可填写输出标准 JSON 的本机命令，也可直接写入 `~/.config/agentbar/cache/opencode.json`。

## 二、调整排序

在「设置 → 平台管理」开启「自定义平台排序」，按住左侧 `≡` 拖动，或用右侧上下箭头微调。常用平台可放在前三位。实际可见数量会随卡片高度变化。

## 三、导入扩展平台

点面板底栏「+ 导入平台」或进入「设置 → 扩展平台」。选用模板后，填入所需的密钥或命令，点「立即测试采集」核对结果再保存。

| 模板 | 接口或命令 | 数值路径 |
| --- | --- | --- |
| 硅基流动 | `https://api.siliconflow.cn/v1/user/info` | `data.totalBalance` |
| Kimi / Moonshot | `https://api.moonshot.cn/v1/users/me/balance` | `data.available_balance` |
| OpenRouter | `https://openrouter.ai/api/v1/credits` | `data.total_credits`（累计额度） |
| 自定义 CLI / OpenCode | 可信的本机命令或脚本 | 通过标准输出返回下方 JSON |
| 通用 HTTP 接口 / 中转站 | 返回 JSON 的 GET 接口 | 按接口填写，支持数组下标 |

新建草稿时，模板使用当前语言提供默认名称。已保存的平台名称、标签和命令会保留原文。修改测试草稿会清除旧结果。若只想暂时隐藏平台，可在「平台管理」关闭显示，无需删除配置。

## 四、命令与本地缓存的 JSON 格式

以下时间仅用于说明格式。运行时请使用实际采集时间与重置时间，过期示例会显示「待同步」。

```json
{
  "subtitle": "订阅额度",
  "updatedAt": 1763950000,
  "windows": [
    {
      "label": "5 小时额度",
      "usedPercent": 24.5,
      "resetsAt": 1763968000
    },
    {
      "label": "周额度",
      "remainingPercent": 62.0,
      "resetsAtISO": "2026-11-28T08:00:00Z"
    }
  ]
}
```

余额窗口可按下例提供金额、币种、参考满额和明细。

```json
{
  "subtitle": "API 余额",
  "windows": [
    {
      "label": "账户余额",
      "balance": 42.5,
      "currency": "CNY",
      "referenceCap": 100.0,
      "detail": "充值 ¥40.00 · 赠送 ¥2.50"
    }
  ]
}
```

macOS 自定义平台保存在 `~/.config/agentbar/providers.json`。其中可能包含密钥、私人接口和命令参数。请妥善保管备份，分享模板时先移除敏感信息。

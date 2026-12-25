<p align="center">
  <a href="./assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="116" height="116" alt="agentBar icon. Click to open the repository copy." /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  Check your AI coding quotas and reset times in the macOS menu bar or Windows system tray.
</p>

<p align="center">
  <a href="README.md">简体中文</a> &nbsp;|&nbsp; <strong>English</strong>
</p>

<p align="center">macOS 14+ · Windows 10/11 · SwiftUI / Go · v0.4.0 · MIT</p>

## Download and install

| System | [v0.4.0 downloads](https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.0) | Installation |
| --- | --- | --- |
| macOS 14 or later on Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/agentBar-v0.4.0-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/agentBar-v0.4.0-macos.zip) | Quit the old version. Open the disk image or extract the ZIP, drag `agentBar.app` into Applications and launch it. |
| Windows 10 / 11 portable preview | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/agentBar-v0.4.0-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/agentBar-v0.4.0-windows-arm64.zip) | Choose the package for your processor. Extract it to a permanent folder and run the executable. |

Check your download against [SHA256SUMS.txt](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.0/SHA256SUMS.txt). The macOS app has an ad-hoc signature and has not been notarized by Apple. Upgrading preserves your provider selection, order and display preferences.

### Choose a language

The default is **Simplified Chinese**. The language menu also offers 繁體中文, English, 日本語, 한국어, Español, Français, Deutsch, Português (Brasil) and Русский.

- **macOS** — Click the menu bar icon and the gear, then open 平台管理 (Providers) → 界面语言 (Language). Choose English or your preferred language. Changing languages preserves custom names, keys and commands.
- **Windows** — In the system tray menu, open 语言 (Language) and select the language by its native name.

### Windows portable preview

The tray app shows quotas for Codex, Antigravity and Claude Code. It refreshes every three minutes. Choose **Refresh now** to check on demand. If the system tray rejects the icon, select **Open menu** in the fallback window.

Keep the executable in a permanent folder before connecting Claude Code. Its status line command uses that path, so leave the executable in place after setup. If another status line hook exists, the Windows app stops setup and leaves that hook unchanged. See the [Windows usage and build guide](Windows/README.md).

## macOS menu bar

![agentBar in light and dark modes](https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/ui-preview.png)

[Open the repository image](./assets/ui-preview.png) · [Offline interactive prototype](docs/prototype.html) (download and open in a browser)

One icon sits in the menu bar, with no Dock icon. Click it to see quotas and reset countdowns. The content area grows up to 520 pt, typically enough for three cards with two quota periods each. Scroll for more.

- **Read the bars.** New installations show the percentage used. Click the display control at the bottom left to switch between used and remaining. Colors always reflect the remaining allowance, with red at 20% or less. Balance bars use a configurable reference amount.
- **Check a reading.** Click the provider badge for the source, time recorded, last check and additional allowances. You can refresh a single provider here. Previous readings turn gray on connection failure. Expired windows show a pending state until new data arrives.
- **Arrange providers.** In Settings → Providers, enable custom ordering and drag the handles or use the up and down arrows. You can hide undetected providers. Expand the bottom section for services awaiting setup.
- **Choose an appearance.** Light is the default. Switch to Dark or System in Providers. To launch at login, add `agentBar.app` to Login Items in macOS System Settings.
- **Get low quota alerts.** Turn on alerts in Providers and allow notifications. Each quota window can trigger one notification per period at 20% remaining or less. Stale, expired or unverified readings, balances and windows without reset times are excluded.

### Antigravity quotas

agentBar uses the official `agy usage --json` command, which requires agy 1.5.22 or later. The main card prioritizes Gemini. Open the model details to see other model groups and reset times reported for your plan.

Network errors retry automatically. If the card says **Paused**, copy the sign-in command from the card, run it in Terminal and retry on that card. Refreshing all providers skips paused checks. Signing in with a Gemini API key does not provide account quotas.

| Light · [Repository image](./assets/antigravity-light.png) | Dark · [Repository image](./assets/antigravity-dark.png) |
| --- | --- |
| ![Sample Antigravity card, details and retry in light mode](https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/antigravity-light.png) | ![Sample Antigravity card, details and retry in dark mode](https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/antigravity-dark.png) |

### Connect providers

New macOS installations enable Codex, Antigravity and Claude Code by default. Select additional services in Providers.

| Provider | Setup |
| --- | --- |
| Codex | Sign in locally. agentBar checks the account first and can fall back to local session logs when offline. If needed, set a proxy in Settings → Keys & Proxy. |
| Antigravity | Install with `brew install --cask antigravity-cli` or update with `brew upgrade --cask antigravity-cli`. Follow the sign-in instructions on the card. |
| Claude Code | With version 2.1.80 or later, click Enable in Providers. The macOS app backs up the existing `statusLine` configuration and chains the previous command. Quotas appear when the next subscription session supplies them. |
| DeepSeek | Paste an API key into Keys & Proxy. Click Test to check the balance, save the changes, then enable DeepSeek. Testing does not save the draft. |
| Cursor / OpenCode | In Keys & Proxy, enter a Cursor admin key and monthly reference budget, or an OpenCode command that outputs standard quota JSON. |
| SiliconFlow, Kimi, OpenRouter, custom commands or HTTP APIs | Click **+ Import provider**, choose a template, enter the settings, then test and save. |

See the [provider and custom integration guide](docs/PROVIDER_GUIDE.md).

### Local token usage

Open Settings → Usage to view Codex sessions and archives alongside Claude Code project logs. The default range covers the last seven local calendar days. You can also select today or the last 30 days. Click a bar to inspect one day, then click it again to return to the full range. Expand a provider for model details and hover over a model for cached tokens. The screenshots show sample data.

| Last 7 days · [Repository image](./assets/usage-light.png) | Last 30 days · [Repository image](./assets/usage-dark.png) |
| --- | --- |
| ![Local token usage overview](https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/usage-light.png) | ![Usage by model in dark mode](https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/usage-dark.png) |

Input includes cached tokens. Totals add input and output once. Local logs may combine multiple accounts and omit activity on other devices, so the totals can differ from your bill. Opening Usage scans the last 30 days. A recount checks for file changes without requesting quotas. Turning off local statistics in Providers clears the in-memory index and leaves subscription checks running.

## macOS diagnostics and source build

Diagnostics run enabled providers. Review custom fields and account readings before sharing the output.

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose

# Query the enabled Antigravity provider directly
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

Use Apple Command Line Tools with Swift 6 to build the macOS app. See the [Windows build instructions](Windows/README.md) for the tray app.

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar
./scripts/run-tests.sh
./scripts/build-app.sh
# Optional macOS DMG, ZIP and checksums
./scripts/package-release.sh
```

Launch `dist/agentBar.app` directly or quit the previous version and drag the new app into Applications.

## Privacy and open source

The macOS app stores settings and API keys in JSON files under `~/.config/agentbar/`. Keep these files private. Token counting happens locally. Quota requests go to the relevant provider or a configured endpoint. Custom commands run on your Mac, so use only trusted sources.

agentBar is available under the [MIT license](LICENSE). See the [architecture](docs/ARCHITECTURE.md), [testing and release checklist](docs/TESTING.md), [contributing guide](CONTRIBUTING.md) and [changelog](CHANGELOG.md).

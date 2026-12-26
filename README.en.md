<p align="center">
  <a href="assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="100" height="100" alt="agentBar" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <a href="README.md">简体中文</a> &nbsp;·&nbsp; <a href="docs/i18n/README.zh-Hant.md">繁體中文</a> &nbsp;·&nbsp; <strong>English</strong> &nbsp;·&nbsp; <a href="docs/i18n/README.ja.md">日本語</a> &nbsp;·&nbsp; <a href="docs/i18n/README.ko.md">한국어</a><br/>
  <a href="docs/i18n/README.es.md">Español</a> &nbsp;·&nbsp; <a href="docs/i18n/README.fr.md">Français</a> &nbsp;·&nbsp; <a href="docs/i18n/README.de.md">Deutsch</a> &nbsp;·&nbsp; <a href="docs/i18n/README.pt-BR.md">Português (Brasil)</a> &nbsp;·&nbsp; <a href="docs/i18n/README.ru.md">Русский</a>
</p>

<p align="center">
  Check how much of your AI coding allowance is left and when it resets, from the macOS menu bar or Windows system tray.
</p>

<p align="center">macOS 14+ · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.2">v0.4.2</a> &nbsp; · &nbsp; Windows 10/11 · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.3">v0.4.3</a> &nbsp; · &nbsp; MIT</p>

<!-- offline-link -->
<p align="center"><a href="https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-guides.zip">Download the offline guides and all screenshots · ZIP</a></p>
<!-- /offline-link -->

## Download and install

| System | Download | Installation |
| --- | --- | --- |
| Windows 10 / 11 portable preview | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-arm64.zip) | Choose x64 for most Intel and AMD PCs or ARM64 for an Arm PC. Extract the ZIP to a permanent folder and run `agentBar.exe`. |
| macOS 14 or later on Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.zip) | Open the disk image or extract the ZIP, drag `agentBar.app` into Applications and launch it. |

Check your download with [macOS SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/SHA256SUMS.txt) · [Windows SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/SHA256SUMS.txt). The Windows app is unsigned. The Mac app has an ad hoc signature and has not been notarized by Apple. Quit the old version before updating. Keep the same executable path on Windows if Claude Code is connected.

### Choose a language

Both apps start in **Simplified Chinese** and remember your choice. The links at the top of this page switch the documentation language only.

- **Windows** — Click the tray icon, then the globe at the bottom left. Choose **English** or another [language displayed by its own name](assets/windows/languages-en.png).
- **macOS** — Click the menu bar icon and the gear, then open 平台管理 (Providers) → 界面语言 (Language). Changing languages preserves custom names, keys and commands.

## Windows tray panel

Left-click or right-click the tray icon to see the **percentage remaining** and time until reset for each service. The panel follows the Windows appearance setting. These screenshots show the actual app with sample readings.

The default **Two-column cards** show short-term and weekly quotas side by side. To save space, click the gear at the top right and choose **Settings → Panel layout → Compact list**. The overview returns immediately and your choice persists across restarts. You can also press `F10` and select **Panel layout** from the standard menu.

<p align="center">
  <a href="assets/windows/tray-en.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-en.png" width="46%" alt="Two-column cards in light mode" /></a>
  <a href="assets/windows/compact-dark-en.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/compact-dark-en.png" width="46%" alt="Compact list in dark mode" /></a>
</p>

[Layout settings](assets/windows/settings-en.png) · [Dark cards](assets/windows/tray-dark-en.png) · [Light list](assets/windows/compact-en.png)

[Antigravity model details](assets/windows/detail-en.png) · [Claude Code setup](assets/windows/setup-en.png) · [Claude Code details](assets/windows/claude-en.png) · [Windows setup, removal and build guide](Windows/README.md)

- Click a provider for exact local reset times and additional models. Remaining quotas at or below 10% turn red. Old readings are marked, and expired readings disappear until fresh data arrives.
- The panel refreshes every three minutes. Click the refresh icon to the left of the gear or press `F5` to retry immediately. If your session expires, sign in from your terminal and refresh manually.
- Use `Tab` and `Enter` to navigate. Press `Esc` to go back or close the panel. If the tray is unavailable, a standalone window opens instead.

| Service | First use |
| --- | --- |
| Codex | Install Codex CLI with `app-server` support and sign in to your subscription account in the terminal. |
| Claude Code | Use version 2.1.80 or later. Click Claude Code and select **Connect Claude Code quotas**. Restart Claude Code and complete a conversation with an eligible subscription. If another `statusLine` command exists, setup leaves it intact and stops. |
| Antigravity | Use agy 1.5.28 or later with `agy login --status` support and run `agy login`. The app reads Gemini and additional groups from `agy usage --json`. |

Keep the CLIs on your `PATH`. The Windows preview supports the three services above. Local token statistics, custom providers and notifications are available on macOS.

## macOS menu bar

<p align="center">
  <a href="assets/macos/layouts-en.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/layouts-en.png" width="762" alt="Two-column cards and the compact list with sample quotas" /></a>
</p>

[Layout settings](assets/macos/settings-en.png) · [Dark cards](assets/macos/dual-dark-en.png) · [Light list](assets/macos/compact-en.png)

**Two-column cards** show short-term and weekly quotas side by side by default. To fit more providers, click the gear and choose **Providers → General → Panel layout → Compact list**. The change takes effect immediately and persists across restarts. The screenshots show sample data in light and dark modes.

One icon sits in the menu bar, with no Dock icon. Scroll when the content area reaches 520 pt.

- **Read the bars.** Select Left or Used at the top. An upgrade keeps your selection. New installations start with Used. Bars use each provider’s color and turn red at 20% remaining or less. Balances use a reference amount. Unlimited plans show a label.
- **Check a reading.** Click a provider name for its source, recording time, last check and additional allowances. Refresh that provider on its own. Previous readings turn gray on connection failure. Expired windows wait for new data.
- **Spot low extra quotas.** When a verified extra quota for Codex or Antigravity has 20% or less remaining, the panel highlights the lowest one. Click the hint to see details. It sends no extra system notifications.
- **Arrange providers.** In Settings → Providers, enable custom ordering and drag the handles or use the up and down arrows. Hide undetected providers or expand the bottom section for services awaiting setup.
- **Appearance and exit.** Light is the default. Switch to Dark or System in Providers. Quit from the agentBar menu at the top left. To launch at login, add `agentBar.app` to Login Items in macOS System Settings.
- **System notifications.** Low quota alerts are off by default. Turn them on in Providers and grant permission. Each primary window with a known reset time can trigger one notification per period at 20% remaining or less. Stale, expired or unverified readings and balances are excluded.

### Antigravity quotas

agentBar uses the official `agy usage --json` command, which requires agy 1.5.22 or later. The main card prioritizes Gemini. Click the provider name or a quota hint to see other model groups and reset times reported for your plan.

Network errors retry automatically. If the card says **Paused**, copy the sign-in command from the card, run it in Terminal and retry on that card. Refreshing all providers skips paused checks. Signing in with a Gemini API key does not provide account quotas.

<p align="center">
  <a href="assets/macos/antigravity-en.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/antigravity-en.png" width="670" alt="Sample Antigravity quotas, model details, sign-in and retry states" /></a>
</p>

### Connect providers

New macOS installations enable Codex, Antigravity and Claude Code by default. Select additional services in Providers.

| Provider | Setup |
| --- | --- |
| Codex | Sign in locally. agentBar checks the account first and can fall back to local session logs when offline. If needed, set a proxy in Settings → Keys & Proxy. |
| Antigravity | Install with `brew install --cask antigravity-cli` or update with `brew upgrade --cask antigravity-cli`. Follow the sign-in instructions on the card. |
| Claude Code | With version 2.1.80 or later, click Enable in Providers. The macOS app backs up the existing `statusLine` configuration and chains the previous command. Quotas appear when the next subscription session supplies them. |
| DeepSeek | Paste an API key into Keys & Proxy. Click Test to check the balance, save the changes, then enable DeepSeek. Testing does not save the draft. |
| Cursor / OpenCode | In Keys & Proxy, enter a Cursor admin key and monthly reference budget, or an OpenCode command that outputs standard quota JSON. |
| SiliconFlow, Kimi, OpenRouter, custom commands or HTTP APIs | Click **+ Add provider**, choose a template, enter the settings, then test and save. |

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

The macOS app stores settings and API keys in JSON files under `~/.config/agentbar/`. Windows stores language and layout preferences in `%APPDATA%\agentBar` and cached Claude quotas in `%LOCALAPPDATA%\agentBar`. Keep these files private. Token counting happens locally. Quota requests go to the relevant provider or a configured endpoint. Custom commands run on your Mac, so use only trusted sources.

agentBar is available under the [MIT license](LICENSE). See the [architecture](docs/ARCHITECTURE.md), [testing and release checklist](docs/TESTING.md), [contributing guide](CONTRIBUTING.md) and [changelog](CHANGELOG.md).

The [early interactive prototype](docs/prototype.html) shows the previous design. Download the file to view it offline.

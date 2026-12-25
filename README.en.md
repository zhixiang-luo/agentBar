<p align="center">
  <img src="assets/logo.png" width="116" height="116" alt="agentBar Logo" />
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <strong>A minimalist macOS menu bar utility for tracking AI Agent quotas</strong><br/>
  One clean icon in your menu bar. One click to see 5-hour limits, weekly caps, and balances across your AI coding agents—native, focused, zero bloat.
</p>

<p align="center">
  <a href="README.md">简体中文</a> &nbsp;|&nbsp; <strong>English</strong>
</p>

<p align="center">
  <img alt="Platform" src="https://img.shields.io/badge/macOS-14%2B-0F172A?style=flat-square" />
  <img alt="Stack" src="https://img.shields.io/badge/SwiftUI-Native%20%7C%20Zero%20Dependencies-16A34A?style=flat-square" />
  <img alt="Release" src="https://img.shields.io/badge/Release-v0.3.3-E89A96?style=flat-square" />
  <img alt="License" src="https://img.shields.io/badge/License-MIT-2563EB?style=flat-square" />
</p>

---

## UI Preview & Interactive Prototype

> Defaults to a crisp **Light** native macOS frosted-glass look (`NSVisualEffectView`), with instant switching to **Dark** mode or **System** appearance inside Settings.

![agentBar Light & Dark UI Preview](assets/ui-preview.png)

- Offline interactive HTML prototype included in the repository: [docs/prototype.html](docs/prototype.html) (open locally in any browser to toggle between synced quota cards, onboarding state, and remaining/used percentages).
- The app bundle uses a light-toned **piggy + dual progress bar** icon ([assets/logo.png](assets/logo.png)), while keeping the menu bar and popover chrome strictly minimal with a clean open-arc gauge template glyph.

---

## Why agentBar? (Minimalist Design Philosophy)

Existing quota monitors like `CodexBar`, `ClaudeBar`, and `CCBar` are feature-rich, yet often overcrowd the dropdown with **recent conversations, billing heatmaps, spend graphs, and multi-tab analytics**, or flood your menu bar with percentages for every tool.

**`agentBar` is built around deliberate restraint:**

1. **Single Menu Bar Icon**: Only one crisp monochrome gauge template icon in the menu bar—no numbers cluttering notch space, no Dock icon.
2. **Clutter-Free Header**: Icon + title on the left; update timestamp, refresh, and settings on the right—nothing else.
3. **Quotas Only**: No recent chat history, no noisy charts. Each card shows only the provider name, plan badge, **6pt green/amber/red progress bars**, and reset countdowns.
4. **Shows Top 3 by Default, Auto-Scrolls Beyond**: Content height adapts cleanly up to `520pt` (fitting 3 full cards at a glance), then smoothly enables scrolling for 4+ providers.
5. **Auto-Collapsed Unused Providers**: Unconfigured or uninstalled agents tuck quietly into a single collapsible drawer at the bottom.
6. **Clean Native Chrome**: The light piggy artwork lives exclusively on the desktop App Icon—inside the UI, everything stays pure native macOS.

---

## Antigravity in v0.3.3

Open the badge to see other model groups included in your Antigravity plan. If the connection drops, previous readings turn gray and the app retries automatically. If polling pauses, copy the sign-in command from the card, run it in Terminal, then retry on the card.

<details>
<summary>Preview the light and dark cards with sample data</summary>

| Light | Dark |
| --- | --- |
| ![Light cards, details and retry actions](assets/antigravity-light.png) | ![Dark cards, details and retry actions](assets/antigravity-dark.png) |

</details>

## Key Features

- **Multi-Agent Auto-Sync**:
  - **Codex**: Automatically reads `~/.codex/auth.json` for real-time 5-hour & weekly quotas, with fast tail-read fallback to `~/.codex/sessions/**/*.jsonl` when offline.
  - **Antigravity**: Reads `agy usage --json` using the official CLI. The main card prioritizes Gemini. Open the badge to inspect reported third-party allowances and reset times.
  - **Claude Code**: Read quota fields through the Claude Code status line on version 2.1.80 or later. The hook chains the prior command without sending a chat message.
  - **DeepSeek**: Queries the official `api.deepseek.com/user/balance` endpoint with an inline **Test** button right inside Settings.
  - **Cursor & OpenCode**: Built-in support via API key or custom CLI command.
- **Source details** are available from the provider badge. The app marks expired windows as pending until new data arrives.
- **[Usage](assets/usage-light.png)** in Settings shows local Codex and Claude Code tokens by day and [model](assets/usage-dark.png). Choose today, 7 days, or 30 days. Tap a bar to filter by day. Cached tokens are included in input. Local logs can cover multiple accounts and omit other devices.
- **Privacy and defaults**. Usage scanning runs when opening Usage or requesting a recount. Disabling it clears the in-memory index. New configurations show used percentage and enable Codex, Claude Code and Antigravity. Existing selections are preserved. Low-quota notifications are opt-in and fire at most once per dated window when 20% or less remains.
- **Drag-and-Drop Reordering + Toggle**: Enable or disable custom provider ordering in Settings, then drag the `≡` handle (or nudge with `↑ / ↓`) to pin your top 3 agents first.
- **Extensible Preset Templates (No Code Needed)**: Built-in one-click templates for **SiliconFlow, Kimi / Moonshot, OpenRouter, custom CLI / OpenCode scripts, and generic HTTP JSON APIs (OneAPI / NewAPI)**.
- **Native Light & Dark Themes**: Synchronizes `NSApp.appearance`, `NSVisualEffectView`, and both popover & Settings windows instantaneously.
- **Built-in CLI Diagnostics**: Run `agentBar --diagnose` to inspect detection and sync status across every provider without ever printing keys or tokens.

---

## Installation & Usage (macOS 14+)

### Option 1: Direct Download

[**agentBar v0.3.3**](https://github.com/zhixiang-luo/agentBar/releases/tag/v0.3.3) runs on Apple Silicon (arm64) with macOS 14 or later. Quit the old version before upgrading. Your provider order and display preferences are preserved.

- [Download the DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.3.3/agentBar-v0.3.3-macos.dmg), open it and drag `agentBar.app` to `Applications`.
- [Download the ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.3.3/agentBar-v0.3.3-macos.zip), extract the archive and open `agentBar.app`.

This build uses an ad-hoc signature and has not been notarized by Apple. Check your download against [SHA256SUMS.txt](https://github.com/zhixiang-luo/agentBar/releases/download/v0.3.3/SHA256SUMS.txt) or build from source.

### Option 2: Build from Source

> Only Apple **Command Line Tools** are required—no full Xcode installation needed.

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar

# 1. Run all unit tests
./scripts/run-tests.sh

# 2. Build Release & assemble dist/agentBar.app
./scripts/build-app.sh

# 3. Package DMG & ZIP release artifacts (optional)
./scripts/package-release.sh

# 4. Install & launch
cp -R dist/agentBar.app /Applications/
open /Applications/agentBar.app
```

### Quick Provider Setup

| Provider | How to Connect | Effort |
| :--- | :--- | :--- |
| **Codex** | Auto-syncs if signed in locally (inherits macOS system proxy; custom proxy supported in Settings) | Instant |
| **Antigravity** | Requires agy 1.5.22 or newer. Install with `brew install --cask antigravity-cli` or upgrade with `brew upgrade --cask antigravity-cli`. If prompted, copy the login command, sign in through Terminal and retry on the card. Network failures retry automatically | ~30s |
| **Claude Code** | Enable the status line hook for Claude Code 2.1.80 or newer | ~5s |
| **DeepSeek** | Paste API key in Settings → click **Test** → save, then enable the provider | ~15s |
| **SiliconFlow / Kimi / OpenRouter / Custom CLI / Relays** | Click `+ Import` in footer → pick a preset → Test & Save | ~15s |

### CLI Diagnostics

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose

# Query the enabled Antigravity provider directly
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

---

## Open Source & Privacy

- **Local-First Privacy**: Settings and API keys are stored as local JSON under `~/.config/agentbar/`. Network requests use the selected provider, custom endpoint and proxy settings. Keep these files private.
- **Sanctioned Channels Only**: `agentBar` relies strictly on official endpoints, official CLI flags, official hooks, or explicit user configuration—never probing undocumented local host processes or internal ports.
- **License**: Released under the [MIT License](LICENSE).
- **Contributions**: Adding a new built-in provider takes just one Swift file conforming to `QuotaProvider`. See [CONTRIBUTING.md](CONTRIBUTING.md).

---

## Documentation

- [Architecture & Sync Mechanisms](docs/ARCHITECTURE.md)
- [Provider Setup & Custom Extension Guide](docs/PROVIDER_GUIDE.md)
- [Testing & Release Checklist](docs/TESTING.md)
- [Offline Interactive UI Prototype](docs/prototype.html)
- [Contributing Guide](CONTRIBUTING.md)
- [Changelog](CHANGELOG.md)

---

## Roadmap

- [x] **v0.1.0**: Native macOS single-icon menu bar app, 6 built-in providers, custom CLI/HTTP extension engine
- [x] **v0.2.0**: Native Light/Dark vibrancy themes, minimal gauge menu bar icon, light piggy App Icon, 3-card adaptive height with auto-scroll, drag-and-drop sorting, max-tier quota rules, DeepSeek live test, preset templates, and macOS DMG/ZIP releases
- [x] **v0.3.0** adds on-device usage, independent quota updates and opt-in low quota alerts.
- [x] **v0.3.1** fixes a flickering refresh icon that could spin out of view or keep moving after a check finished.
- [x] **v0.3.3** improves Antigravity quota checks, adds proxy support, model details and retries, and asks before deleting a custom provider.
- [ ] Future work includes launch at login, additional native providers and localization.
- [ ] **v1.0.0 (Cross-Platform)**: Tauri v2 + Rust **Windows system tray edition** once macOS UX is rock-solid

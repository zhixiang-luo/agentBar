<p align="center">
  <a href="../../assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="100" height="100" alt="agentBar" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <a href="../../README.md">简体中文</a> &nbsp;·&nbsp; <strong>繁體中文</strong> &nbsp;·&nbsp; <a href="../../README.en.md">English</a> &nbsp;·&nbsp; <a href="README.ja.md">日本語</a> &nbsp;·&nbsp; <a href="README.ko.md">한국어</a><br/>
  <a href="README.es.md">Español</a> &nbsp;·&nbsp; <a href="README.fr.md">Français</a> &nbsp;·&nbsp; <a href="README.de.md">Deutsch</a> &nbsp;·&nbsp; <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp;·&nbsp; <a href="README.ru.md">Русский</a>
</p>

<p align="center">
  在 macOS 選單列或 Windows 系統匣查看 AI 程式設計工具的剩餘額度與重設時間。
</p>

<p align="center">macOS 14+ · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.2">v0.4.2</a> &nbsp; · &nbsp; Windows 10/11 · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.3">v0.4.3</a> &nbsp; · &nbsp; MIT</p>

<!-- offline-link -->
<p align="center"><a href="https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-guides.zip">下載離線說明與所有截圖 · ZIP</a></p>
<!-- /offline-link -->

## 下載與安裝

| 系統 | 下載 | 安裝方式 |
| --- | --- | --- |
| macOS 14 以上，Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.zip) | 先結束舊版。打開 DMG 或解壓縮 ZIP，將 `agentBar.app` 拖入「應用程式」並開啟。 |
| Windows 10 / 11，免安裝預覽版 | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-arm64.zip) | 一般 Intel 或 AMD 電腦選 x64，ARM 電腦選 ARM64。解壓縮到固定資料夾，再執行 `agentBar.exe`。 |

下載後可用 [macOS SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/SHA256SUMS.txt) · [Windows SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/SHA256SUMS.txt) 核對檔案。macOS 版採用本機簽章，尚未經 Apple 公證。Windows 版未簽章。

## 切換語言

應用程式預設使用簡體中文。上方的連結只會切換說明文件的語言。

- **macOS**　按一下選單列圖示與齒輪，依序選「平台管理」→「界面语言」→「繁體中文」。
- **Windows**　按一下系統匣圖示，再按左下角的地球圖示，再選「繁體中文」。下次開啟時會記住選擇。

## Windows 系統匣

用滑鼠左鍵或右鍵按一下通知區域的圖示，就能查看三個服務。每 3 分鐘自動更新，也可按右上角的重新整理圖示或 F5。面板顯示各期剩餘比例與倒數，剩餘 10% 以下時會標紅。點選服務即可查看確切重設時間與其他模型。外觀會跟隨系統。若無法加入系統匣，會改用獨立視窗。

預設使用**雙列卡片**，並排顯示短期與每週額度。想節省螢幕空間，請點右上角的齒輪，在**設定 → 面板佈局**選擇**緊湊列表**。選取後會立即回到總覽，重新啟動時仍會保留選擇。也可按 `F10` 在系統選單的「面板佈局」中切換。

<p align="center">
  <a href="../../assets/windows/tray-zh-Hant.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-zh-Hant.png" width="46%" alt="淺色雙列卡片" /></a>
  <a href="../../assets/windows/compact-dark-zh-Hant.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/compact-dark-zh-Hant.png" width="46%" alt="深色緊湊列表" /></a>
</p>

[查看佈局設定](../../assets/windows/settings-zh-Hant.png) · [深色雙列卡片](../../assets/windows/tray-dark-zh-Hant.png) · [淺色緊湊列表](../../assets/windows/compact-zh-Hant.png)

Windows 實際畫面，額度為範例資料。[模型明細](../../assets/windows/detail-zh-Hant.png) · [查看語言選單](../../assets/windows/languages-zh-Hant.png)

| 服務 | 首次設定 |
| --- | --- |
| Codex | 安裝支援 `app-server` 的 Codex CLI，並在終端機登入訂閱帳號。 |
| Claude Code | 使用 2.1.80 或更新版本，按一下 Claude Code，再選「連接 Claude Code 額度」。重新啟動 Claude Code，以符合資格的訂閱帳號完成一次對話。只有 `statusLine` 提供額度欄位後才會顯示。 |
| Antigravity | 安裝支援 `agy login --status` 的 agy 1.5.28 或更新版本，執行 `agy login` 後再重新整理。 |

請將命令列工具加入 `PATH`。連接 Claude Code 後請保留 EXE 路徑。若已設定其他狀態列命令，Windows 版會保留原設定並停止連接。移除程式前先中斷連接。

## macOS 選單列

<p align="center">
  <a href="../../assets/macos/layouts-zh-Hant.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/layouts-zh-Hant.png" width="762" alt="雙列卡片與緊湊列表，使用範例資料" /></a>
</p>

[查看版面設定](../../assets/macos/settings-zh-Hant.png) · [深色雙列卡片](../../assets/macos/dual-dark-zh-Hant.png) · [淺色緊湊列表](../../assets/macos/compact-zh-Hant.png)

預設使用**雙列卡片**，並排顯示短期與每週額度。想一次看到更多服務，請點齒輪 → **平台管理 → 通用 → 面板佈局 → 緊湊列表**。切換後立即生效，重新啟動時會保留選擇。上圖使用範例資料。

選單列只佔一個圖示，不佔用 Dock。首次安裝會啟用 Codex、Claude Code 和 Antigravity。在面板頂端切換已用或剩餘百分比。剩餘額度不超過 20% 時，進度條會變紅。點左上角的 agentBar 可結束程式。

- 點服務名稱可查看來源、資料時間、上次檢查時間及其他額度，也可單獨更新該服務。連線失敗時舊資料會變灰，過了重設時間會等候新資料。
- 若額外模型的有效讀數剩餘不超過 20%，面板會標出剩餘比例最低的一項。點提示可查看詳情，不會另外發送系統通知。
- 在「平台管理」中可隱藏未偵測到的服務、拖曳排序、切換淺色或深色模式，或跟隨系統。若想登入時啟動，請將程式加入 macOS 的登入項目。
- 低額度通知預設關閉。啟用後，有明確重設時間的額度每個週期最多通知一次。餘額、過期或未核實的資料不會觸發通知。

### 反重力與其他服務

<p align="center">
  <a href="../../assets/macos/antigravity-zh-Hant.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/antigravity-zh-Hant.png" alt="反重力的額度、模型明細與重新登入提示，使用範例資料" /></a>
</p>

使用 `brew install --cask antigravity-cli` 安裝，或用 `brew upgrade --cask antigravity-cli` 更新。macOS 版透過 `agy usage --json` 讀取額度，需 agy 1.5.22 以上。主卡優先顯示 Gemini，點「反重力」標題可查看其他模型群組。網路錯誤會自動重試。若顯示暫停，請複製登入命令，登入後在原卡片重試。全部重新整理會略過已暫停的服務。使用 Gemini API 金鑰無法取得這類訂閱額度。

| 服務 | macOS 設定 |
| --- | --- |
| Codex | 在本機登入。優先查詢帳號額度，離線時可參考本機工作階段記錄。 |
| Claude Code | 在「平台管理」啟用。macOS 會備份先前的 `statusLine`，並繼續執行原來的命令。程式不會主動傳送對話。 |
| DeepSeek | 在金鑰與代理伺服器設定輸入 API 金鑰，測試餘額後儲存並啟用。 |
| Cursor / OpenCode | 填入團隊管理金鑰和參考預算，或設定能輸出標準額度 JSON 的命令。 |
| SiliconFlow、Kimi、OpenRouter、自訂服務 | 選擇匯入平台，套用範本或填入 HTTP API 或命令，測試後儲存。 |

### 本機 Token 用量

「使用量」會統計本機 Codex 工作階段、封存記錄與 Claude Code 專案記錄。預設顯示最近 7 天，也可選今天或 30 天。點長條可查看單日，再點一次回到整個區間。展開服務可查看模型及快取。輸入已含快取，合計時不會重複計算。多帳號資料可能合併，其他裝置的活動則不會計入，結果可能與帳單不同。關閉統計會清除記憶體索引，訂閱額度仍會更新。

[用量總覽](../../assets/usage-light.png)

## 診斷與建置

以下命令會查詢已啟用的服務。分享結果前，請先移除私人資料。

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

**macOS** 需包含 Swift 6 的 Apple 命令列工具。

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar
./scripts/run-tests.sh
./scripts/build-app.sh
./scripts/package-release.sh
```

**Windows** 需 Go 1.23 以上。在 PowerShell 中執行以下命令。

```powershell
git clone https://github.com/zhixiang-luo/agentBar.git
Set-Location agentBar/Windows
go generate .
go test ./...
go build -trimpath -buildvcs=false -ldflags="-H=windowsgui -s -w" -o agentBar.exe .
```

## 隱私權與授權

macOS 會把設定與 API 金鑰儲存在 `~/.config/agentbar/` 中的 JSON 檔案。Windows 會把語言與佈局偏好存入 `%APPDATA%\agentBar`，Claude 額度則存入 `%LOCALAPPDATA%\agentBar`。請妥善保管設定與備份。用量統計在本機執行，額度請求會送往相應服務或指定的介面。請只使用可信的自訂命令。

[MIT 授權](../../LICENSE) · [Windows 說明](../../Windows/README.md) · [服務設定](../../docs/PROVIDER_GUIDE.md) · [架構](../../docs/ARCHITECTURE.md) · [測試](../../docs/TESTING.md) · [參與貢獻](../../CONTRIBUTING.md) · [更新記錄](../../CHANGELOG.md)

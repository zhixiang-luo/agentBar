<p align="center">
  <a href="../../assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="100" height="100" alt="agentBar" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <a href="../../README.md">简体中文</a> &nbsp;·&nbsp; <a href="README.zh-Hant.md">繁體中文</a> &nbsp;·&nbsp; <a href="../../README.en.md">English</a> &nbsp;·&nbsp; <strong>日本語</strong> &nbsp;·&nbsp; <a href="README.ko.md">한국어</a><br/>
  <a href="README.es.md">Español</a> &nbsp;·&nbsp; <a href="README.fr.md">Français</a> &nbsp;·&nbsp; <a href="README.de.md">Deutsch</a> &nbsp;·&nbsp; <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp;·&nbsp; <a href="README.ru.md">Русский</a>
</p>

<p align="center">
  macOS のメニューバーや Windows の通知領域から、AI コーディングツールの残りの利用枠とリセット時刻を確認できます。
</p>

<p align="center">macOS 14+ · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.2">v0.4.2</a> &nbsp; · &nbsp; Windows 10/11 · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.3">v0.4.3</a> &nbsp; · &nbsp; MIT</p>

<!-- offline-link -->
<p align="center"><a href="https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-guides.zip">オフラインガイドと全画面例をダウンロード · ZIP</a></p>
<!-- /offline-link -->

## ダウンロードとインストール

| 環境 | ダウンロード | インストール手順 |
| --- | --- | --- |
| Windows 10 / 11 ポータブルプレビュー版 | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-arm64.zip) | Intel・AMD 搭載の PC は通常 x64、Arm 搭載の PC は ARM64 を選びます。固定のフォルダーに展開し、`agentBar.exe` を実行します。 |
| macOS 14 以降、Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.zip) | DMG を開くか ZIP を展開し、`agentBar.app` を「アプリケーション」にドラッグして起動します。 |

ダウンロードの検証には [macOS SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/SHA256SUMS.txt) · [Windows SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/SHA256SUMS.txt) を使用できます。Windows 版は未署名です。Mac 版はアドホック署名で、Apple の公証は受けていません。更新前に旧版を終了してください。

## 日本語に切り替える

初回起動時の表示は簡体字中国語です。ページ上部のリンクは説明文の言語だけを切り替えます。アプリで選んだ言語は次回も維持されます。

- **Windows**　通知領域のアイコンをクリックし、左下の地球のアイコンから「日本語」を選びます。[言語選択画面](../../assets/windows/languages-ja.png)
- **macOS**　メニューバーのアイコン → 歯車 →「平台管理」→「界面语言」→「日本語」の順に選びます。

## Windows のパネル

通知領域のアイコンを左または右クリックすると、各サービスの残りの割合とリセットまでの時間が並びます。残り 10% 以下は赤で表示されます。サービス名をクリックすると、現地時刻でのリセット日時と追加のモデルを確認できます。外観は Windows の設定に従います。通知領域が使えない場合は独立したウィンドウが開きます。

初期設定の **2列カード** では、短時間の上限と週間上限を横に並べて表示します。省スペースで表示するには、右上の歯車をクリックし、**設定 → パネルのレイアウト → コンパクトリスト** を選びます。選択するとすぐに一覧に戻り、再起動後も設定は保持されます。`F10` で開く標準メニューの「パネルのレイアウト」からも切り替えられます。

<p align="center">
  <a href="../../assets/windows/tray-ja.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-ja.png" width="46%" alt="ライトモードの2列カード" /></a>
  <a href="../../assets/windows/compact-dark-ja.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/compact-dark-ja.png" width="46%" alt="ダークモードのコンパクトリスト" /></a>
</p>

[レイアウト設定](../../assets/windows/settings-ja.png) · [ダークモードの2列カード](../../assets/windows/tray-dark-ja.png) · [ライトモードのコンパクトリスト](../../assets/windows/compact-ja.png)

実際の Windows アプリにサンプルデータを表示した画面です。[モデルごとの詳細](../../assets/windows/detail-ja.png)

3 分ごとに自動更新します。右上の更新ボタンまたは `F5` ですぐに再確認できます。ログインが切れたときは、ターミナルでログインしてから手動で更新してください。`Esc` で前の画面に戻ります。

| サービス | 初回の設定 |
| --- | --- |
| Codex | `app-server` 対応の Codex CLI をインストールし、ターミナルで契約中のアカウントにログインします。 |
| Claude Code | 2.1.80 以降を推奨します。Claude Code を開いて「Claude Code の利用枠を連携」を選び、Claude Code を再起動します。対象プランで会話を 1 回行い、`statusLine` に利用枠が届くと表示されます。 |
| Antigravity | `agy login --status` 対応の agy 1.5.28 以降を用意し、`agy login` を実行します。Gemini と追加のモデルグループを表示します。 |

各 CLI を `PATH` に追加してください。既存の別のステータス行コマンドは上書きしません。Claude Code と連携した後は EXE の場所を変えず、削除する前に連携を解除してください。Windows プレビュー版の対象は上記の 3 サービスです。

## macOS のメニューバー

<p align="center">
  <a href="../../assets/macos/layouts-ja.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/layouts-ja.png" width="762" alt="サンプルデータで表示した2列カードとコンパクトリスト" /></a>
</p>

[レイアウト設定](../../assets/macos/settings-ja.png) · [ダークのカード](../../assets/macos/dual-dark-ja.png) · [ライトのリスト](../../assets/macos/compact-ja.png)

初期設定の**2列カード**では、短時間の上限と週間上限を横に並べて表示します。より多くのサービスを一覧で見るには、歯車 → **プロバイダ → 一般 → パネルのレイアウト → コンパクトリスト** を選びます。変更はすぐに反映され、再起動後も保持されます。画面の数値はサンプルです。

Dock を使わず、メニューバーのアイコン 1 つで確認できます。初期状態では Codex、Claude Code、Antigravity が有効です。上部で使用率と残りの割合を切り替えます。残りが 20% 以下になると赤く表示されます。終了するには左上の agentBar メニューを開きます。

- サービス名で取得元、取得時刻、最終確認時刻を確認し、そのサービスだけを更新できます。接続に失敗すると過去の値はグレーになり、期限が過ぎると新しいデータを待ちます。
- 追加の利用枠の残りが 20% 以下になると、有効な値のうち残りの割合が最も少ないものを表示します。クリックすると詳細が開きます。追加のシステム通知はありません。
- 設定でサービスの順序、未検出の項目の表示、ライト・ダーク・システム連動を変更できます。自動起動は macOS のログイン項目に追加します。
- 残量通知は初期状態でオフです。有効にすると、確定したリセット時刻がある利用枠ごとに 1 期間に 1 回まで通知します。残高や古いデータは除外します。

### Antigravity と追加サービス

<p align="center">
  <a href="../../assets/macos/antigravity-ja.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/antigravity-ja.png" alt="Mac 版の Antigravity の利用枠、モデル詳細と再ログインの例" /></a>
</p>

`brew install --cask antigravity-cli` でインストール、`brew upgrade --cask antigravity-cli` で更新できます。Mac 版では agy 1.5.22 以降の `agy usage --json` を使います。メインのカードは Gemini を優先し、詳細で他のグループを確認できます。通信エラーは自動で再試行します。一時停止中はカードからログインコマンドをコピーして実行し、そのカードで再試行してください。全体更新では一時停止中の項目をスキップします。Gemini API キーのみでは契約の利用枠を取得できません。

| サービス | Mac での設定 |
| --- | --- |
| Codex | ローカルでログインします。アカウントの値を優先し、オフライン時はセッションログを参照できます。 |
| Claude Code | 設定から有効化します。既存の `statusLine` をバックアップし、元のコマンドも実行します。自動でプロンプトは送信しません。 |
| DeepSeek | API キーを入力し、残高をテストしてから保存し、有効にします。 |
| Cursor / OpenCode | チーム管理キーと予算の目安、または利用枠を JSON で返すコマンドを設定します。 |
| SiliconFlow、Kimi、OpenRouter など | インポートでテンプレート、HTTP API または独自コマンドを選び、テスト後に保存します。 |

### ローカルのトークン集計

使用量画面で Codex のセッションとアーカイブ、Claude Code のプロジェクトログを集計します。初期表示は過去 7 日間です。当日や過去 30 日間にも切り替えられます。棒をクリックすると 1 日分を表示し、もう一度クリックすると元に戻ります。サービスを展開するとモデル別の内訳が表示されます。キャッシュは入力に含まれ、重複カウントしません。複数アカウントの合算や他の端末の記録の欠落により、請求と異なる場合があります。集計をオフにするとメモリ内の索引を消去し、利用枠の確認は継続します。

[使用量](../../assets/usage-light.png)

## 診断とビルド

次のコマンドは有効なサービスに問い合わせます。結果を共有する前に個人情報を除いてください。

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

**macOS** では Swift 6 を含む Apple のコマンドラインツールが必要です。

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar
./scripts/run-tests.sh
./scripts/build-app.sh
./scripts/package-release.sh
```

**Windows** では Go 1.23 以降を用意し、PowerShell で実行します。

```powershell
git clone https://github.com/zhixiang-luo/agentBar.git
Set-Location agentBar/Windows
go generate .
go test ./...
go build -trimpath -buildvcs=false -ldflags="-H=windowsgui -s -w" -o agentBar.exe .
```

## プライバシーとライセンス

macOS の設定と API キーは `~/.config/agentbar/` の JSON に保存されます。Windows の言語とレイアウトの設定は `%APPDATA%\agentBar`、Claude の利用枠は `%LOCALAPPDATA%\agentBar` に保存されます。設定とバックアップは公開しないでください。集計は端末内で行い、利用枠の照会は該当サービスまたは指定した接続先に送信します。信頼できるコマンドだけを使用してください。

[MIT ライセンス](../../LICENSE) · [Windows ガイド](../../Windows/README.md) · [設定](../../docs/PROVIDER_GUIDE.md) · [設計](../../docs/ARCHITECTURE.md) · [テスト](../../docs/TESTING.md) · [貢献方法](../../CONTRIBUTING.md) · [変更履歴](../../CHANGELOG.md)

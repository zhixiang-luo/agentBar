<p align="center">
  <a href="../../assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="100" height="100" alt="agentBar" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <a href="../../README.md">简体中文</a> &nbsp;·&nbsp; <a href="README.zh-Hant.md">繁體中文</a> &nbsp;·&nbsp; <a href="../../README.en.md">English</a> &nbsp;·&nbsp; <a href="README.ja.md">日本語</a> &nbsp;·&nbsp; <a href="README.ko.md">한국어</a><br/>
  <a href="README.es.md">Español</a> &nbsp;·&nbsp; <a href="README.fr.md">Français</a> &nbsp;·&nbsp; <strong>Deutsch</strong> &nbsp;·&nbsp; <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp;·&nbsp; <a href="README.ru.md">Русский</a>
</p>

<p align="center">
  Behalte in der macOS-Menüleiste oder im Windows-Infobereich im Blick, wie viel KI-Kontingent dir bleibt und wann es zurückgesetzt wird.
</p>

<p align="center">macOS 14+ · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.2">v0.4.2</a> &nbsp; · &nbsp; Windows 10/11 · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.3">v0.4.3</a> &nbsp; · &nbsp; MIT</p>

<!-- offline-link -->
<p align="center"><a href="https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-guides.zip">Offline-Anleitungen und alle Screenshots herunterladen · ZIP</a></p>
<!-- /offline-link -->

## Download und Installation

| System | Download | Installation |
| --- | --- | --- |
| Windows 10 / 11, portable Vorschau | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-arm64.zip) | Für die meisten Intel- und AMD-PCs passt x64, für Arm-PCs ARM64. Entpacke die ZIP-Datei in einen festen Ordner und öffne `agentBar.exe`. |
| macOS 14 oder neuer mit Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.zip) | Öffne das DMG oder entpacke die ZIP-Datei. Ziehe `agentBar.app` in den Ordner „Programme“. |

Prüfsummen für den Download findest du unter [macOS SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/SHA256SUMS.txt) · [Windows SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/SHA256SUMS.txt). Die Windows-App ist unsigniert. Die Mac-App ist lokal signiert und wurde von Apple nicht notarisiert. Beende die alte Version vor einem Update.

## Auf Deutsch umstellen

Beim ersten Start erscheint die Oberfläche auf vereinfachtem Chinesisch. Deine Auswahl bleibt anschließend gespeichert. Die Links am Seitenanfang wechseln nur die Sprache der Anleitung.

- **Windows** — Klicke auf das Symbol im Infobereich und dann unten links auf den Globus. Wähle **Deutsch**. [Sprachauswahl anzeigen](../../assets/windows/languages-de.png)
- **macOS** — Klicke auf das Symbol in der Menüleiste, dann auf das Zahnrad und wähle 平台管理 → 界面语言 → Deutsch.

## Windows-Ansicht

Ein Links- oder Rechtsklick auf das Symbol zeigt den verbleibenden Anteil und die Zeit bis zum nächsten Reset. Bei höchstens 10 % erscheint der Wert rot. Klicke auf einen Dienst, um den genauen Zeitpunkt in Ortszeit und weitere Modelle zu sehen. Das Erscheinungsbild folgt dem Windows-Design. Wenn der Infobereich nicht verfügbar ist, öffnet sich ein separates Fenster.

Die Standardansicht **Zwei Spalten** zeigt Kurzzeit- und Wochenkontingente nebeneinander. Für eine platzsparende Ansicht klicke oben rechts auf das Zahnrad und wähle **Einstellungen → Panel-Layout → Kompakte Liste**. Du kehrst sofort zur Übersicht zurück. Die Auswahl bleibt nach dem Neustart erhalten. Über `F10` erreichst du **Panel-Layout** auch im Windows-Menü.

<p align="center">
  <a href="../../assets/windows/tray-de.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-de.png" width="46%" alt="Zwei Spalten im hellen Design" /></a>
  <a href="../../assets/windows/compact-dark-de.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/compact-dark-de.png" width="46%" alt="Kompakte Liste im dunklen Design" /></a>
</p>

[Layout-Einstellungen](../../assets/windows/settings-de.png) · [Zwei Spalten im dunklen Design](../../assets/windows/tray-dark-de.png) · [Kompakte Liste im hellen Design](../../assets/windows/compact-de.png)

Aufnahmen der Windows-App mit Beispieldaten. [Einzelne Modelle ansehen](../../assets/windows/detail-de.png)

Die Anzeige aktualisiert sich alle drei Minuten. Klicke für eine sofortige Aktualisierung auf den Pfeil links neben dem Zahnrad oder drücke `F5`. Melde dich bei einer abgelaufenen Sitzung zuerst im Terminal an und aktualisiere dann manuell. Mit `Esc` gehst du zurück.

| Dienst | Erste Schritte |
| --- | --- |
| Codex | Installiere die Codex CLI mit `app-server` und melde dich im Terminal mit deinem Abo-Konto an. |
| Claude Code | Empfohlen wird Version 2.1.80 oder neuer. Klicke auf Claude Code, wähle **Claude Code-Kontingente verbinden** und starte Claude Code neu. Führe mit einem unterstützten Abo eine Unterhaltung, damit `statusLine` die Kontingente melden kann. |
| Antigravity | Installiere agy ab 1.5.28 mit Unterstützung für `agy login --status` und führe `agy login` aus. Gemini und zusätzliche Modellgruppen werden getrennt angezeigt. |

Die Programme müssen über `PATH` erreichbar sein. Ein vorhandener fremder Statuszeilenbefehl bleibt erhalten und die Einrichtung wird abgebrochen. Verschiebe die EXE nach der Verbindung mit Claude Code nicht. Trenne die Verbindung vor dem Löschen. Die Windows-Vorschau unterstützt die drei aufgeführten Dienste.

## macOS-Menüleiste

<p align="center">
  <a href="../../assets/macos/layouts-de.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/layouts-de.png" width="762" alt="Zwei Spalten und kompakte Liste mit Beispieldaten" /></a>
</p>

[Layout-Einstellungen](../../assets/macos/settings-de.png) · [Karten im Dunkelmodus](../../assets/macos/dual-dark-de.png) · [Liste im hellen Modus](../../assets/macos/compact-de.png)

Die Standardansicht **Zwei Spalten** zeigt Kurzzeit- und Wochenkontingente nebeneinander. Für mehr Dienste auf einen Blick klicke auf das Zahnrad und wähle **Dienste → Allgemein → Panel-Layout → Kompakte Liste**. Die Einstellung gilt sofort und bleibt beim Neustart erhalten. Die Bilder zeigen Beispieldaten.

Ein Symbol in der Menüleiste genügt. Das Dock bleibt frei. Codex, Claude Code und Antigravity sind anfangs aktiv. Oben wechselst du zwischen Verbrauch und Restkontingent. Bei höchstens 20 % Rest wird der Balken rot. Über das Menü agentBar oben links beendest du die App.

- Klicke auf den Dienstnamen, um Quelle, Erfassungszeit und letzte Prüfung zu sehen oder nur diesen Dienst zu aktualisieren. Bei einem Verbindungsfehler erscheint der vorherige Wert grau. Nach Ablauf wartet die App auf neue Daten.
- Bleiben bei einem zusätzlichen Kontingent höchstens 20 % übrig, zeigt das Panel den niedrigsten gültigen Restanteil an. Ein Klick öffnet die Details. Es gibt keine zusätzliche Systembenachrichtigung.
- In den Einstellungen kannst du Dienste sortieren, nicht erkannte Dienste ausblenden und das helle, dunkle oder Systemdesign wählen. Für den automatischen Start füge die App zu den macOS-Anmeldeobjekten hinzu.
- Warnungen sind anfangs ausgeschaltet. Nach der Aktivierung gibt es pro Zeitraum mit bekanntem Reset höchstens eine Warnung. Guthaben und veraltete oder ungeprüfte Daten sind ausgenommen.

### Antigravity und weitere Dienste

<p align="center">
  <a href="../../assets/macos/antigravity-de.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/antigravity-de.png" alt="Beispiel für Antigravity auf dem Mac mit Modelldetails und Anmeldehinweis" /></a>
</p>

Installiere die CLI mit `brew install --cask antigravity-cli` oder aktualisiere sie mit `brew upgrade --cask antigravity-cli`. Auf dem Mac nutzt die App `agy usage --json` ab agy 1.5.22. Die Hauptkarte zeigt bevorzugt Gemini, die Detailansicht weitere Gruppen. Nach Netzwerkfehlern folgt ein automatischer Versuch. Bei einer Pause kopierst du den Anmeldebefehl, führst ihn im Terminal aus und versuchst es auf der Karte erneut. Eine globale Aktualisierung überspringt pausierte Dienste. Mit einem Gemini-API-Schlüssel allein lassen sich Abo-Kontingente nicht abrufen.

| Dienst | Einrichtung auf dem Mac |
| --- | --- |
| Codex | Melde dich lokal an. Kontodaten haben Vorrang. Offline kann die App lokale Sitzungsprotokolle nutzen. |
| Claude Code | Aktiviere den Dienst in den Einstellungen. Die App sichert die vorhandene `statusLine` und führt den bisherigen Befehl weiterhin aus. Sie sendet keine Prompts für dich. |
| DeepSeek | Gib den API-Schlüssel ein, prüfe das Guthaben, speichere und aktiviere den Dienst. |
| Cursor / OpenCode | Hinterlege einen Administrationsschlüssel und ein Referenzbudget oder einen Befehl, der Kontingente als JSON ausgibt. |
| SiliconFlow, Kimi, OpenRouter und weitere | Importiere eine Vorlage, eine HTTP-API oder einen eigenen Befehl. Teste die Angaben vor dem Speichern. |

### Lokaler Token-Verbrauch

Die Verbrauchsansicht wertet Codex-Sitzungen und -Archive sowie Claude-Code-Projektprotokolle aus. Standardmäßig siehst du sieben Tage. Du kannst auch heute oder die letzten 30 Tage wählen. Ein Klick auf einen Balken zeigt den jeweiligen Tag. Ein weiterer Klick führt zurück. Klappe einen Dienst auf, um die Modelle zu sehen. Zwischengespeicherte Tokens sind in der Eingabe enthalten und werden nur einmal gezählt. Lokale Konten können zusammengefasst sein und andere Geräte fehlen. Deshalb kann die Rechnung abweichen. Beim Abschalten der Statistik wird der Index im Arbeitsspeicher gelöscht. Die Kontingentprüfung läuft weiter.

[Verbrauch](../../assets/usage-light.png)

## Diagnose und Build

Diese Befehle fragen die aktivierten Dienste ab. Entferne private Angaben, bevor du die Ergebnisse teilst.

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

**macOS** erfordert die Apple Command Line Tools mit Swift 6.

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar
./scripts/run-tests.sh
./scripts/build-app.sh
./scripts/package-release.sh
```

**Windows** erfordert Go 1.23 oder neuer. Verwende PowerShell.

```powershell
git clone https://github.com/zhixiang-luo/agentBar.git
Set-Location agentBar/Windows
go generate .
go test ./...
go build -trimpath -buildvcs=false -ldflags="-H=windowsgui -s -w" -o agentBar.exe .
```

## Datenschutz und Lizenz

macOS speichert Einstellungen und API-Schlüssel in JSON-Dateien unter `~/.config/agentbar/`. Windows speichert Sprache und Panel-Layout unter `%APPDATA%\agentBar` und Claude-Kontingente unter `%LOCALAPPDATA%\agentBar`. Halte Dateien und Sicherungen vertraulich. Die Statistik entsteht lokal. Anfragen gehen an den jeweiligen Dienst oder den konfigurierten Endpunkt. Verwende nur vertrauenswürdige Befehle.

[MIT-Lizenz](../../LICENSE) · [Windows-Anleitung](../../Windows/README.md) · [Dienste](../../docs/PROVIDER_GUIDE.md) · [Architektur](../../docs/ARCHITECTURE.md) · [Tests](../../docs/TESTING.md) · [Mitwirken](../../CONTRIBUTING.md) · [Änderungen](../../CHANGELOG.md)

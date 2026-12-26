<p align="center">
  <a href="../../assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="100" height="100" alt="agentBar" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <a href="../../README.md">简体中文</a> &nbsp;·&nbsp; <a href="README.zh-Hant.md">繁體中文</a> &nbsp;·&nbsp; <a href="../../README.en.md">English</a> &nbsp;·&nbsp; <a href="README.ja.md">日本語</a> &nbsp;·&nbsp; <strong>한국어</strong><br/>
  <a href="README.es.md">Español</a> &nbsp;·&nbsp; <a href="README.fr.md">Français</a> &nbsp;·&nbsp; <a href="README.de.md">Deutsch</a> &nbsp;·&nbsp; <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp;·&nbsp; <a href="README.ru.md">Русский</a>
</p>

<p align="center">
  macOS 메뉴 막대와 Windows 시스템 트레이에서 AI 코딩 도구의 남은 한도와 초기화 시각을 확인하세요.
</p>

<p align="center">macOS 14+ · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.2">v0.4.2</a> &nbsp; · &nbsp; Windows 10/11 · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.3">v0.4.3</a> &nbsp; · &nbsp; MIT</p>

<!-- offline-link -->
<p align="center"><a href="https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-guides.zip">오프라인 설명서 및 전체 화면 캡처 다운로드 · ZIP</a></p>
<!-- /offline-link -->

## 다운로드 및 설치

| 운영 체제 | 다운로드 | 설치 방법 |
| --- | --- | --- |
| Windows 10 / 11 포터블 미리 보기 | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-arm64.zip) | 대부분의 Intel·AMD PC는 x64, Arm PC는 ARM64를 선택하세요. 고정된 폴더에 압축을 풀고 `agentBar.exe`를 실행하세요. |
| macOS 14 이상, Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.zip) | DMG를 열거나 ZIP을 푼 다음 `agentBar.app`을 응용 프로그램 폴더로 옮겨 실행하세요. |

파일 확인에는 [macOS SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/SHA256SUMS.txt) · [Windows SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/SHA256SUMS.txt)를 사용하세요. Windows 버전은 서명되지 않았습니다. Mac 버전에는 로컬 서명이 적용됐으며 Apple 공증은 받지 않았습니다. 업데이트 전에 이전 버전을 종료하세요.

## 한국어 설정

기본 언어는 중국어 간체입니다. 이 페이지 상단의 링크는 설명서 언어만 변경합니다. 앱에서 선택한 언어는 다음 실행 시에도 유지됩니다.

- **Windows**　트레이 아이콘을 누르고 왼쪽 아래의 지구본에서 한국어를 선택하세요. [언어 선택 화면](../../assets/windows/languages-ko.png)
- **macOS**　메뉴 막대 아이콘 → 톱니바퀴 → 平台管理 → 界面语言 → 한국어를 선택하세요.

## Windows 패널

트레이 아이콘을 마우스 왼쪽 또는 오른쪽 버튼으로 클릭하면 서비스별 남은 비율과 초기화까지 남은 시간이 표시됩니다. 잔여량이 10% 이하면 빨간색으로 바뀝니다. 서비스를 누르면 현지 시간 기준 초기화 시각과 추가 모델을 확인할 수 있습니다. Windows의 밝은 모드와 어두운 모드를 따르며, 트레이를 쓸 수 없을 때는 독립 창으로 열립니다.

기본 **두 열 카드**는 단기 한도와 주간 한도를 나란히 보여 줍니다. 공간을 절약하려면 오른쪽 위 톱니바퀴를 누르고 **설정 → 패널 레이아웃 → 간결한 목록**을 선택하세요. 선택하면 바로 개요로 돌아가며, 앱을 다시 열어도 설정이 유지됩니다. `F10`을 눌러 기본 메뉴의 **패널 레이아웃**에서도 전환할 수 있습니다.

<p align="center">
  <a href="../../assets/windows/tray-ko.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-ko.png" width="46%" alt="밝은 모드의 두 열 카드" /></a>
  <a href="../../assets/windows/compact-dark-ko.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/compact-dark-ko.png" width="46%" alt="어두운 모드의 간결한 목록" /></a>
</p>

[레이아웃 설정](../../assets/windows/settings-ko.png) · [어두운 모드의 두 열 카드](../../assets/windows/tray-dark-ko.png) · [밝은 모드의 간결한 목록](../../assets/windows/compact-ko.png)

예시 데이터로 실행한 실제 Windows 화면입니다. [모델별 세부 정보](../../assets/windows/detail-ko.png)

3분마다 자동으로 갱신합니다. 오른쪽 위 새로 고침 버튼이나 `F5`로 즉시 확인할 수 있습니다. 로그인이 만료됐다면 터미널에서 로그인한 후 직접 새로 고침하세요. `Esc`를 누르면 이전 화면으로 돌아갑니다.

| 서비스 | 처음 사용할 때 |
| --- | --- |
| Codex | `app-server`를 지원하는 Codex CLI를 설치하고 터미널에서 구독 계정으로 로그인하세요. |
| Claude Code | 2.1.80 이상을 권장합니다. Claude Code를 선택하고 ‘Claude Code 한도 연결’을 누르고 Claude Code를 다시 시작하세요. 지원되는 구독 계정으로 한 번 대화하면 `statusLine`에서 제공한 한도가 표시됩니다. |
| Antigravity | `agy login --status`를 지원하는 agy 1.5.28 이상을 설치하고 `agy login`을 실행하세요. Gemini와 추가 모델 그룹의 한도를 따로 확인할 수 있습니다. |

명령줄 도구를 `PATH`에 추가하세요. Windows 버전은 기존 상태 표시줄 명령이 있으면 덮어쓰지 않고 연결을 중단합니다. Claude Code 연결 후에는 EXE 위치를 바꾸지 마세요. 앱을 삭제하기 전에 연결을 해제하세요. 미리 보기 버전은 위 세 서비스만 지원합니다.

## macOS 메뉴 막대

<p align="center">
  <a href="../../assets/macos/layouts-ko.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/layouts-ko.png" width="762" alt="예시 데이터로 본 두 열 카드와 간결한 목록" /></a>
</p>

[레이아웃 설정](../../assets/macos/settings-ko.png) · [어두운 모드 카드](../../assets/macos/dual-dark-ko.png) · [밝은 모드 목록](../../assets/macos/compact-ko.png)

기본 **두 열 카드**는 단기 한도와 주간 한도를 나란히 보여 줍니다. 더 많은 서비스를 한눈에 보려면 톱니바퀴를 누르고 **서비스 → 일반 → 패널 레이아웃 → 간결한 목록**을 선택하세요. 변경 사항은 즉시 적용되며 앱을 다시 열어도 유지됩니다. 화면의 수치는 예시입니다.

Dock에 아이콘을 추가하지 않고 메뉴 막대의 아이콘 하나로 동작합니다. 기본으로 Codex, Claude Code, Antigravity가 활성화됩니다. 상단에서 사용률과 잔여율을 전환하세요. 남은 한도가 20% 이하면 빨간색으로 표시됩니다. 왼쪽 위 agentBar 메뉴에서 종료할 수 있습니다.

- 서비스 이름를 누르면 출처와 수집 시각, 마지막 확인 시각이 표시되며 해당 서비스만 갱신할 수 있습니다. 연결에 실패하면 이전 값은 회색이 되고, 초기화 시각이 지나면 새 데이터를 기다립니다.
- 추가 한도 중 남은 비율이 20% 이하인 항목이 있으면 유효한 값 중 가장 낮은 값만 강조합니다. 누르면 세부 정보가 열립니다. 시스템 알림은 추가로 보내지 않습니다.
- 설정에서 서비스 순서와 숨김 여부를 바꾸고 밝게, 어둡게, 시스템 설정 중 하나를 선택할 수 있습니다. 자동 시작하려면 macOS 로그인 항목에 추가하세요.
- 잔여량 알림은 기본적으로 꺼져 있습니다. 켜면 초기화 시각을 알 수 있는 한도에 대해 주기당 한 번만 알립니다. 오래된 값과 금액 잔액은 제외합니다.

### Antigravity 및 추가 서비스

<p align="center">
  <a href="../../assets/macos/antigravity-ko.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/antigravity-ko.png" alt="Mac에서 Antigravity 한도와 모델별 정보, 로그인 안내를 표시한 예시" /></a>
</p>

`brew install --cask antigravity-cli`로 설치하거나 `brew upgrade --cask antigravity-cli`로 업데이트하세요. Mac에서는 agy 1.5.22 이상의 `agy usage --json`을 사용합니다. 기본 카드는 Gemini를 우선 표시합니다. 다른 모델은 세부 정보에 나옵니다. 네트워크 오류는 자동 재시도합니다. 일시 중지 상태에서는 카드의 로그인 명령을 복사해 터미널에서 실행하고 해당 카드에서 다시 시도하세요. 전체 새로 고침은 중지된 서비스를 건너뜁니다. Gemini API 키만으로는 구독 한도를 조회할 수 없습니다.

| 서비스 | Mac 설정 |
| --- | --- |
| Codex | 로컬에서 로그인하세요. 계정 한도를 우선 확인하며 오프라인에서는 세션 기록을 참조할 수 있습니다. |
| Claude Code | 설정에서 활성화하세요. 기존 `statusLine`을 백업하고 원래 명령도 실행합니다. 앱이 대화 메시지를 보내지는 않습니다. |
| DeepSeek | API 키를 입력해 잔액을 테스트하고 저장한 후 활성화하세요. |
| Cursor / OpenCode | 팀 관리자 키와 기준 예산 또는 한도를 JSON으로 반환하는 명령을 설정하세요. |
| SiliconFlow, Kimi, OpenRouter 등 | 가져오기에서 템플릿, HTTP API 또는 명령을 선택해 테스트한 후 저장하세요. |

### 로컬 토큰 사용량

사용량 화면은 Codex 세션과 보관 기록, Claude Code 프로젝트 로그를 집계합니다. 기본값은 최근 7일이며 오늘이나 최근 30일을 선택할 수도 있습니다. 막대를 누르면 하루만 표시되고 다시 누르면 전체 기간으로 돌아갑니다. 서비스를 펼치면 모델별 내역을 볼 수 있습니다. 캐시 토큰은 입력에 포함되어 한 번만 집계됩니다. 여러 계정이 합산되거나 다른 기기의 활동이 빠질 수 있어 실제 청구 내역과 다를 수 있습니다. 집계를 끄면 메모리 색인이 사라지고 한도 조회는 계속됩니다.

[사용량](../../assets/usage-light.png)

## 진단 및 빌드

다음 명령은 활성화된 서비스에 요청을 보냅니다. 결과를 공유하기 전에 개인 정보를 제거하세요.

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

**macOS** 에서는 Swift 6이 포함된 Apple 명령줄 도구를 사용하세요.

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar
./scripts/run-tests.sh
./scripts/build-app.sh
./scripts/package-release.sh
```

**Windows** 에서는 Go 1.23 이상을 설치하고 PowerShell에서 실행하세요.

```powershell
git clone https://github.com/zhixiang-luo/agentBar.git
Set-Location agentBar/Windows
go generate .
go test ./...
go build -trimpath -buildvcs=false -ldflags="-H=windowsgui -s -w" -o agentBar.exe .
```

## 개인정보 및 라이선스

macOS의 설정과 API 키는 `~/.config/agentbar/` 아래의 JSON에 저장됩니다. Windows의 언어와 레이아웃 설정은 `%APPDATA%\agentBar`, Claude 한도는 `%LOCALAPPDATA%\agentBar`에 저장됩니다. 설정과 백업은 비공개로 보관하세요. 사용량은 로컬에서 집계합니다. 한도 요청은 해당 서비스나 지정한 주소로 전송합니다. 신뢰할 수 있는 명령만 사용하세요.

[MIT 라이선스](../../LICENSE) · [Windows 안내](../../Windows/README.md) · [서비스 설정](../../docs/PROVIDER_GUIDE.md) · [구조](../../docs/ARCHITECTURE.md) · [테스트](../../docs/TESTING.md) · [기여](../../CONTRIBUTING.md) · [변경 내역](../../CHANGELOG.md)

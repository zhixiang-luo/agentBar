<p align="center">
  <a href="../../assets/logo.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/logo.png" width="100" height="100" alt="agentBar" /></a>
</p>

<h1 align="center">agentBar</h1>

<p align="center">
  <a href="../../README.md">简体中文</a> &nbsp;·&nbsp; <a href="README.zh-Hant.md">繁體中文</a> &nbsp;·&nbsp; <a href="../../README.en.md">English</a> &nbsp;·&nbsp; <a href="README.ja.md">日本語</a> &nbsp;·&nbsp; <a href="README.ko.md">한국어</a><br/>
  <a href="README.es.md">Español</a> &nbsp;·&nbsp; <a href="README.fr.md">Français</a> &nbsp;·&nbsp; <a href="README.de.md">Deutsch</a> &nbsp;·&nbsp; <a href="README.pt-BR.md">Português (Brasil)</a> &nbsp;·&nbsp; <strong>Русский</strong>
</p>

<p align="center">
  Проверяйте остаток лимитов ИИ-инструментов для разработки и время их обновления в строке меню macOS или в области уведомлений Windows.
</p>

<p align="center">macOS 14+ · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.2">v0.4.2</a> &nbsp; · &nbsp; Windows 10/11 · <a href="https://github.com/zhixiang-luo/agentBar/releases/tag/v0.4.3">v0.4.3</a> &nbsp; · &nbsp; MIT</p>

<!-- offline-link -->
<p align="center"><a href="https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-guides.zip">Скачать руководства и все снимки экрана для просмотра офлайн · ZIP</a></p>
<!-- /offline-link -->

## Загрузка и установка

| Система | Загрузка | Установка |
| --- | --- | --- |
| Windows 10 / 11, предварительная портативная версия | [x64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-x64.zip) · [ARM64 ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/agentBar-v0.4.3-windows-arm64.zip) | Для большинства компьютеров Intel и AMD выберите x64, для компьютеров на Arm — ARM64. Распакуйте архив в постоянную папку и запустите `agentBar.exe`. |
| macOS 14 и новее на Apple Silicon | [DMG](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.dmg) · [ZIP](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/agentBar-v0.4.2-macos.zip) | Откройте DMG или распакуйте ZIP и перетащите `agentBar.app` в папку «Программы». |

Сверьте контрольную сумму с [macOS SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.2/SHA256SUMS.txt) · [Windows SHA-256](https://github.com/zhixiang-luo/agentBar/releases/download/v0.4.3/SHA256SUMS.txt). Версия для Windows поставляется без цифровой подписи. Приложение для Mac подписано локально и не проходило нотариальную проверку Apple. Перед обновлением закройте старую версию.

## Как включить русский язык

При первом запуске интерфейс откроется на упрощённом китайском. Приложение запомнит выбранный язык. Ссылки вверху этой страницы меняют только язык документации.

- **Windows** — Нажмите значок в области уведомлений, затем глобус в левом нижнем углу. Выберите **Русский**. [Окно выбора языка](../../assets/windows/languages-ru.png)
- **macOS** — Нажмите значок в строке меню, затем шестерёнку и выберите 平台管理 → 界面语言 → Русский.

## Панель Windows

Щёлкните значок левой или правой кнопкой мыши. Для каждого сервиса видны оставшийся процент и время до сброса. Если осталось 10 % или меньше, значение выделяется красным. Нажмите на название сервиса, чтобы увидеть точное местное время сброса и лимиты других моделей. Панель использует тему Windows. Если область уведомлений недоступна, откроется отдельное окно.

По умолчанию выбран режим **Две колонки**. Краткосрочный и недельный лимиты показаны рядом. Чтобы панель занимала меньше места, нажмите шестерёнку вверху справа и выберите **Настройки → Вид панели → Компактный список**. Вы сразу вернётесь к обзору. Выбор сохранится после перезапуска. Пункт **Вид панели** также доступен в меню Windows по клавише `F10`.

<p align="center">
  <a href="../../assets/windows/tray-ru.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/tray-ru.png" width="46%" alt="Две колонки в светлой теме" /></a>
  <a href="../../assets/windows/compact-dark-ru.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/windows/compact-dark-ru.png" width="46%" alt="Компактный список в тёмной теме" /></a>
</p>

[Настройки вида](../../assets/windows/settings-ru.png) · [Две колонки в тёмной теме](../../assets/windows/tray-dark-ru.png) · [Компактный список в светлой теме](../../assets/windows/compact-ru.png)

Снимки приложения Windows с демонстрационными данными. [Подробности по моделям](../../assets/windows/detail-ru.png)

Показания обновляются каждые три минуты. Для немедленной проверки нажмите кнопку обновления слева от шестерёнки или `F5`. Если срок действия сеанса истёк, войдите в аккаунт через терминал и обновите данные вручную. Нажмите `Esc` для возврата.

| Сервис | Первые шаги |
| --- | --- |
| Codex | Установите Codex CLI с поддержкой `app-server` и войдите через терминал в аккаунт с подпиской. |
| Claude Code | Рекомендуется версия 2.1.80 или новее. Нажмите Claude Code, выберите «Подключить лимиты Claude Code» и перезапустите Claude Code. Проведите один диалог с подходящей подпиской, чтобы `statusLine` передала лимиты. |
| Antigravity | Установите agy 1.5.28 или новее с поддержкой `agy login --status` и выполните `agy login`. Лимиты Gemini и дополнительных групп моделей отображаются отдельно. |

Добавьте программы в `PATH`. Если уже задана другая команда строки состояния, настройка остановится и сохранит её. После подключения Claude оставьте EXE на прежнем месте. Перед удалением отключите интеграцию. Предварительная версия для Windows поддерживает три сервиса из таблицы.

## Строка меню macOS

<p align="center">
  <a href="../../assets/macos/layouts-ru.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/layouts-ru.png" width="762" alt="Две колонки и компактный список с демонстрационными данными" /></a>
</p>

[Настройки вида](../../assets/macos/settings-ru.png) · [Карточки в тёмной теме](../../assets/macos/dual-dark-ru.png) · [Список в светлой теме](../../assets/macos/compact-ru.png)

По умолчанию выбран режим **Две колонки**. Краткосрочный и недельный лимиты показаны рядом. Чтобы видеть больше сервисов, нажмите шестерёнку и выберите **Сервисы → Основные → Вид панели → Компактный список**. Выбор действует сразу и сохраняется при перезапуске. На снимках показаны демонстрационные данные.

Приложение занимает один значок в строке меню и не появляется в Dock. По умолчанию включены Codex, Claude Code и Antigravity. Вверху можно выбрать расход или остаток. Когда остаётся 20 % или меньше, полоса становится красной. Для выхода откройте меню agentBar в левом верхнем углу.

- Нажмите название сервиса, чтобы узнать источник, время получения данных и последней проверки или обновить только этот сервис. Если соединение прервалось, прежнее значение станет серым. После сброса приложение ждёт новых данных.
- Если от дополнительного лимита осталось 20 % или меньше, панель выделит наименьший актуальный остаток в процентах. Нажмите на него, чтобы открыть подробности. Дополнительные системные уведомления не отправляются.
- В настройках измените порядок сервисов, скройте необнаруженные и выберите светлую, тёмную или системную тему. Для автозапуска добавьте приложение в объекты входа macOS.
- Уведомления по умолчанию отключены. После включения приходит не более одного уведомления за период с известным временем сброса. Денежные балансы, устаревшие и непроверенные данные исключаются.

### Antigravity и другие сервисы

<p align="center">
  <a href="../../assets/macos/antigravity-ru.png"><img src="https://raw.githubusercontent.com/zhixiang-luo/agentBar/main/assets/macos/antigravity-ru.png" alt="Пример лимитов Antigravity, списка моделей и подсказки для входа на Mac" /></a>
</p>

Для установки выполните `brew install --cask antigravity-cli`, для обновления — `brew upgrade --cask antigravity-cli`. На Mac используется `agy usage --json` из agy 1.5.22 или новее. Основная карточка отдаёт приоритет Gemini. Другие группы доступны в подробностях. После сетевых ошибок проверка повторяется автоматически. Если опрос приостановлен, скопируйте из карточки команду входа, выполните её в терминале и повторите проверку из этой карточки. Общее обновление пропускает приостановленные сервисы. Одного ключа API Gemini недостаточно для получения лимитов подписки.

| Сервис | Настройка на Mac |
| --- | --- |
| Codex | Войдите в аккаунт локально. Сначала проверяются данные аккаунта. Без сети можно использовать журналы сеансов. |
| Claude Code | Включите сервис в настройках. Приложение сохранит копию `statusLine` и продолжит выполнять исходную команду. agentBar не отправляет сообщения от вашего имени. |
| DeepSeek | Введите ключ API, проверьте баланс, сохраните настройки и включите сервис. |
| Cursor / OpenCode | Укажите ключ администратора и плановый бюджет или команду, возвращающую лимиты в JSON. |
| SiliconFlow, Kimi, OpenRouter и другие | Импортируйте шаблон, HTTP API или собственную команду. Проверьте настройки перед сохранением. |

### Локальная статистика токенов

В разделе статистики учитываются активные и архивные сеансы Codex и журналы проектов Claude Code. По умолчанию показаны последние семь дней. Можно выбрать сегодня или последние 30 дней. Нажмите столбец для просмотра одного дня и повторно для возврата ко всему периоду. Разверните сервис для просмотра моделей. Кэшированные токены входят во входные и учитываются один раз. Данные локальных аккаунтов могут объединяться, а активность на других устройствах пропускается. Поэтому итог может отличаться от счёта. При отключении статистики индекс в памяти очищается, а проверка лимитов продолжается.

[Расход](../../assets/usage-light.png)

## Диагностика и сборка

Команды обращаются к включённым сервисам. Перед публикацией результатов удалите личные данные.

```bash
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose
/Applications/agentBar.app/Contents/MacOS/agentBar --diagnose antigravity
```

Для **macOS** нужны инструменты командной строки Apple со Swift 6.

```bash
git clone https://github.com/zhixiang-luo/agentBar.git
cd agentBar
./scripts/run-tests.sh
./scripts/build-app.sh
./scripts/package-release.sh
```

Для **Windows** нужен Go 1.23 или новее. Выполните команды в PowerShell.

```powershell
git clone https://github.com/zhixiang-luo/agentBar.git
Set-Location agentBar/Windows
go generate .
go test ./...
go build -trimpath -buildvcs=false -ldflags="-H=windowsgui -s -w" -o agentBar.exe .
```

## Конфиденциальность и лицензия

В macOS настройки и ключи API хранятся в JSON в `~/.config/agentbar/`. В Windows язык и вид панели сохраняются в `%APPDATA%\agentBar`, лимиты Claude — в `%LOCALAPPDATA%\agentBar`. Не публикуйте файлы настроек и резервные копии. Статистика рассчитывается локально. Запросы лимитов направляются сервису или на настроенный адрес. Используйте только доверенные команды.

[Лицензия MIT](../../LICENSE) · [Руководство для Windows](../../Windows/README.md) · [Сервисы](../../docs/PROVIDER_GUIDE.md) · [Архитектура](../../docs/ARCHITECTURE.md) · [Тесты](../../docs/TESTING.md) · [Участие](../../CONTRIBUTING.md) · [История версий](../../CHANGELOG.md)

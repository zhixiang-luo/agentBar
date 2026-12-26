package main

import "strings"

// Keep this order in sync with the columns below. Simplified Chinese is the default.
var languages = []string{"zh-Hans", "zh-Hant", "en", "ja", "ko", "es", "fr", "de", "pt-BR", "ru"}

var trayStrings = map[string][10]string{
	"settings":    {"设置", "設定", "Settings", "設定", "설정", "Ajustes", "Réglages", "Einstellungen", "Configurações", "Настройки"},
	"panelLayout": {"面板布局", "面板佈局", "Panel layout", "パネルのレイアウト", "패널 레이아웃", "Diseño del panel", "Disposition du panneau", "Panel-Layout", "Layout do painel", "Вид панели"},
	"dualColumn":  {"双列卡片", "雙列卡片", "Two-column cards", "2列カード", "두 열 카드", "Dos columnas", "Deux colonnes", "Zwei Spalten", "Duas colunas", "Две колонки"},
	"compactList": {"紧凑列表", "緊湊列表", "Compact list", "コンパクトリスト", "간결한 목록", "Lista compacta", "Liste compacte", "Kompakte Liste", "Lista compacta", "Компактный список"},
	"layoutError": {
		"无法保存面板布局。", "無法儲存面板佈局。", "Couldn’t save the panel layout.",
		"パネルのレイアウトを保存できませんでした。", "패널 레이아웃을 저장하지 못했습니다.",
		"No se pudo guardar el diseño del panel.", "Impossible d’enregistrer la disposition du panneau.",
		"Das Panel-Layout konnte nicht gespeichert werden.", "Não foi possível salvar o layout do painel.", "Не удалось сохранить вид панели.",
	},
	"compact5h":    {"5 小时", "5 小時", "5 hours", "5時間", "5시간", "5 horas", "5 h", "5 Std.", "5 horas", "5 ч"},
	"compactWeek":  {"周额度", "每週額度", "Weekly", "週間", "주간", "Semanal", "Hebdo", "Woche", "Semanal", "Неделя"},
	"compactMonth": {"月额度", "每月額度", "Monthly", "月間", "월간", "Mensual", "Mensuel", "Monat", "Mensal", "Месяц"},
	"shortHourMin": {"%d 小时 %d 分后重置", "%d 小時 %d 分後重設", "Resets in %dh %dm", "%d時間%d分後", "%d시간 %d분 후 초기화", "En %d h %d min", "Dans %d h %d min", "Reset in %d h %d min", "Em %dh %dmin", "Через %d ч %d мин"},
	"shortDayHour": {"%d 天 %d 小时后重置", "%d 天 %d 小時後重設", "Resets in %dd %dh", "%d日%d時間後", "%d일 %d시간 후 초기화", "En %d d %d h", "Dans %d j %d h", "Reset in %d T %d h", "Em %dd %dh", "Через %d д %d ч"},
	"shortMinute":  {"%d 分钟后重置", "%d 分鐘後重設", "Resets in %d min", "%d分後にリセット", "%d분 후 초기화", "En %d min", "Dans %d min", "Reset in %d min", "Em %d min", "Через %d мин"},
	"models":       {"更多模型", "更多模型", "More models", "他のモデル", "추가 모델", "Más modelos", "Autres modèles", "Mehr Modelle", "Mais modelos", "Другие модели"},
	"noReset":      {"未提供重置时间", "未提供重設時間", "Reset time unavailable", "リセット時刻は不明です", "초기화 시간 없음", "Sin hora de reinicio", "Heure non précisée", "Kein Reset-Zeitpunkt", "Sem horário de renovação", "Время сброса неизвестно"},
	"claudePlan": {
		"需要支持额度查询的 Claude 订阅", "需要支援額度查詢的 Claude 訂閱", "Requires an eligible Claude subscription",
		"利用枠に対応する Claude の契約が必要です", "한도를 제공하는 Claude 구독이 필요합니다", "Requiere una suscripción de Claude compatible",
		"Nécessite un abonnement Claude compatible", "Erfordert ein unterstütztes Claude-Abo", "Requer uma assinatura compatível do Claude", "Нужна подходящая подписка Claude",
	},
	"claudeConnect": {
		"确认接入后，agentBar 从 Claude Code 的 statusLine 读取额度。", "確認連接後，agentBar 會透過 Claude Code 的 statusLine 讀取額度。",
		"Allow agentBar to read quota fields from Claude Code’s statusLine.", "Claude Code の statusLine から利用枠を読み取ることを許可します。",
		"Claude Code의 statusLine에서 한도를 읽도록 허용하세요.", "Permite que agentBar lea las cuotas de statusLine de Claude Code.",
		"Autorisez agentBar à lire les quotas via statusLine dans Claude Code.", "Erlaube agentBar, die Kontingente aus der statusLine von Claude Code zu lesen.",
		"Permita que o agentBar leia as cotas da statusLine do Claude Code.", "Разрешите agentBar читать лимиты из statusLine в Claude Code.",
	},
	"claudeSession": {
		"重启 Claude Code，登录订阅账号，完成一次对话。", "重新啟動 Claude Code，登入訂閱帳號並完成一次對話。",
		"Restart Claude Code and complete one conversation with your subscription account.", "Claude Code を再起動し、契約中のアカウントで一度会話します。",
		"Claude Code를 다시 시작하고 구독 계정으로 한 번 대화하세요.", "Reinicia Claude Code y completa una conversación con tu cuenta de suscripción.",
		"Redémarrez Claude Code et échangez un message avec votre compte abonné.", "Starte Claude Code neu und führe mit deinem Abo-Konto eine Unterhaltung.",
		"Reinicie o Claude Code e conclua uma conversa com sua conta de assinante.", "Перезапустите Claude Code и проведите один диалог с аккаунтом по подписке.",
	},
	"claudeRead": {
		"收到读数后会自动显示。agentBar 不会替你发送消息。", "收到資料後會自動顯示。agentBar 不會代你傳送訊息。",
		"Readings appear when supplied. agentBar never sends prompts for you.", "利用枠が届くと自動で表示します。agentBar からメッセージは送りません。",
		"수신한 한도는 자동으로 표시됩니다. agentBar는 메시지를 보내지 않습니다.", "Las cuotas aparecen cuando están disponibles. agentBar no envía mensajes por ti.",
		"Les quotas s’affichent dès réception. agentBar n’envoie aucun message pour vous.", "Die Werte erscheinen nach dem Empfang. agentBar sendet keine Prompts für dich.",
		"As cotas aparecem assim que chegam. O agentBar não envia mensagens por você.", "Лимиты появятся после получения данных. agentBar не отправляет запросы от вашего имени.",
	},
	"balances":   {"剩余额度", "剩餘額度", "Quotas left", "残りの利用枠", "남은 한도", "Cuota restante", "Quotas restants", "Restkontingent", "Cotas restantes", "Остаток лимитов"},
	"resume":     {"返回概览", "返回總覽", "Overview", "一覧に戻る", "개요로 돌아가기", "Resumen", "Vue d’ensemble", "Übersicht", "Visão geral", "Обзор"},
	"retry":      {"重新获取", "重新取得", "Try again", "再試行", "다시 시도", "Reintentar", "Réessayer", "Erneut versuchen", "Tentar de novo", "Повторить"},
	"hourMin":    {"%d 小时 %d 分后重置", "%d 小時 %d 分後重設", "Resets in %dh %dm", "%d 時間 %d 分後にリセット", "%d시간 %d분 후 초기화", "Reinicio en %d h %d min", "Dans %d h %d min", "Reset in %d Std. %d Min.", "Renova em %d h %d min", "Сброс через %d ч %d мин"},
	"dayHour":    {"%d 天 %d 小时后重置", "%d 天 %d 小時後重設", "Resets in %dd %dh", "%d 日 %d 時間後にリセット", "%d일 %d시간 후 초기화", "Reinicio en %d d %d h", "Dans %d j %d h", "Reset in %d T. %d Std.", "Renova em %d d %d h", "Сброс через %d д %d ч"},
	"minute":     {"%d 分钟后重置", "%d 分鐘後重設", "Resets in %d min", "%d 分後にリセット", "%d분 후 초기화", "Reinicio en %d min", "Dans %d min", "Reset in %d Min.", "Renova em %d min", "Сброс через %d мин"},
	"cli":        {"请在终端中检查以下命令", "請在終端機中檢查以下指令", "Check this command in your terminal", "ターミナルで次のコマンドを確認", "터미널에서 이 명령을 확인하세요", "Comprueba el comando en la terminal", "Vérifiez cette commande dans le terminal", "Diesen Befehl im Terminal prüfen", "Confira este comando no terminal", "Проверьте команду в терминале"},
	"menu":       {"打开菜单", "開啟選單", "Open menu", "メニューを開く", "메뉴 열기", "Abrir menú", "Ouvrir le menu", "Menü öffnen", "Abrir menu", "Открыть меню"},
	"native":     {"简体中文", "繁體中文", "English", "日本語", "한국어", "Español", "Français", "Deutsch", "Português (Brasil)", "Русский"},
	"language":   {"语言", "語言", "Language", "言語", "언어", "Idioma", "Langue", "Sprache", "Idioma", "Язык"},
	"refresh":    {"立即刷新", "立即重新整理", "Refresh now", "今すぐ更新", "지금 새로 고침", "Actualizar ahora", "Actualiser maintenant", "Jetzt aktualisieren", "Atualizar agora", "Обновить сейчас"},
	"refreshing": {"正在刷新…", "正在重新整理…", "Refreshing…", "更新中…", "새로 고치는 중…", "Actualizando…", "Actualisation…", "Wird aktualisiert…", "Atualizando…", "Обновление…"},
	"quit":       {"退出", "結束", "Quit", "終了", "종료", "Salir", "Quitter", "Beenden", "Sair", "Выход"},
	"install": {
		"接入 Claude Code 额度…",
		"連接 Claude Code 額度…",
		"Connect Claude Code quotas…",
		"Claude Code の利用枠を連携…",
		"Claude Code 한도 연결…",
		"Conectar cuotas de Claude Code…",
		"Connecter les quotas Claude Code…",
		"Claude Code-Kontingente verbinden…",
		"Conectar cotas do Claude Code…",
		"Подключить лимиты Claude Code…",
	},
	"uninstall": {
		"停止采集 Claude Code 额度…",
		"停止收集 Claude Code 額度…",
		"Disconnect Claude Code quotas…",
		"Claude Code の利用枠の連携を解除…",
		"Claude Code 한도 연결 해제…",
		"Desconectar cuotas de Claude Code…",
		"Déconnecter les quotas Claude Code…",
		"Claude Code-Kontingente trennen…",
		"Desconectar cotas do Claude Code…",
		"Отключить лимиты Claude Code…",
	},
	"installConfirm": {
		"agentBar 会通过 Claude Code 的 statusLine 读取订阅额度，仅在本机保存额度数据。若已有其他钩子，将停止接入并保留原设置。是否接入？",
		"agentBar 會透過 Claude Code 的 statusLine 讀取訂閱額度，僅在本機儲存額度資料。若已有其他掛鉤，會停止連接並保留原設定。要連接嗎？",
		"agentBar reads subscription quotas via Claude Code’s statusLine. Only quota data is saved on this PC. If another hook exists, setup stops without replacing it. Connect now?",
		"agentBar は Claude Code の statusLine からサブスクリプションの利用枠を読み取り、この PC には利用枠のデータだけを保存します。他のフックがある場合は上書きせずに中止します。連携しますか？",
		"agentBar가 Claude Code의 statusLine에서 구독 한도를 읽고 이 PC에 한도 데이터만 저장합니다. 다른 훅이 있으면 덮어쓰지 않고 중단합니다. 연결할까요?",
		"agentBar lee las cuotas de la suscripción mediante statusLine de Claude Code. Solo guarda datos de cuotas en este equipo. Si ya existe otro hook, la configuración se detiene sin reemplazarlo. ¿Deseas conectar?",
		"agentBar lit les quotas d’abonnement via statusLine de Claude Code. Seules les données de quota sont enregistrées sur ce PC. Si un autre hook existe, la configuration s’arrête sans le remplacer. Activer la connexion ?",
		"agentBar liest Abo-Kontingente über die statusLine von Claude Code. Nur Kontingentdaten werden lokal gespeichert. Bei einem vorhandenen Hook wird die Einrichtung abgebrochen, ohne ihn zu ersetzen. Jetzt verbinden?",
		"O agentBar lê as cotas da assinatura via statusLine do Claude Code. Apenas os dados de cota são salvos neste PC. Se já houver outro hook, a configuração será interrompida sem substituí-lo. Conectar agora?",
		"agentBar читает лимиты подписки через statusLine в Claude Code. На этом ПК сохраняются только данные о лимитах. Если уже есть другой хук, настройка остановится без его замены. Подключить?",
	},
	"uninstallConfirm": {
		"停止通过 statusLine 读取 Claude Code 额度？仅移除 agentBar 的接入设置。",
		"要停止透過 statusLine 讀取 Claude Code 額度嗎？只會移除 agentBar 的連接設定。",
		"Stop reading Claude Code quotas via statusLine? Only the agentBar integration will be removed.",
		"statusLine からの Claude Code 利用枠の取得を停止しますか？agentBar の連携設定だけを削除します。",
		"statusLine을 통한 Claude Code 한도 수집을 중지할까요? agentBar 연결 설정만 제거합니다.",
		"¿Dejar de leer las cuotas de Claude Code mediante statusLine? Solo se eliminará la integración de agentBar.",
		"Arrêter de lire les quotas Claude Code via statusLine ? Seule l’intégration agentBar sera supprimée.",
		"Claude Code-Kontingente nicht mehr über statusLine lesen? Nur die agentBar-Integration wird entfernt.",
		"Parar de ler cotas do Claude Code via statusLine? Apenas a integração do agentBar será removida.",
		"Прекратить чтение лимитов Claude Code через statusLine? Будет удалена только интеграция agentBar.",
	},
	"hookError": {
		"已有其他 statusLine 钩子或 Claude Code 设置异常，请检查设置后重试。",
		"已有其他 statusLine 掛鉤，或 Claude Code 設定異常。請檢查設定後重試。",
		"Another statusLine hook exists or Claude Code settings are invalid. Check the settings and try again.",
		"別の statusLine フックがあるか、Claude Code の設定が無効です。設定を確認して再試行してください。",
		"다른 statusLine 훅이 있거나 Claude Code 설정이 올바르지 않습니다. 설정을 확인한 후 다시 시도하세요.",
		"Ya existe otro hook de statusLine o la configuración de Claude Code no es válida. Revísala e inténtalo de nuevo.",
		"Un autre hook statusLine existe ou les réglages de Claude Code sont incorrects. Vérifiez-les et réessayez.",
		"Es gibt bereits einen anderen statusLine-Hook oder die Claude Code-Einstellungen sind ungültig. Bitte prüfen und erneut versuchen.",
		"Já existe outro hook de statusLine ou as configurações do Claude Code são inválidas. Verifique e tente novamente.",
		"Уже есть другой хук statusLine или настройки Claude Code некорректны. Проверьте их и повторите попытку.",
	},
	"saved": {
		"设置已更新。请重启 Claude Code 并用订阅账号完成一次对话。",
		"設定已更新。請重新啟動 Claude Code，並用訂閱帳號完成一次對話。",
		"Settings updated. Restart Claude Code and complete a conversation with your subscription account.",
		"設定を更新しました。Claude Code を再起動し、契約中のアカウントで一度会話してください。",
		"설정을 업데이트했습니다. Claude Code를 다시 시작하고 구독 계정으로 대화를 한 번 완료하세요.",
		"Ajustes actualizados. Reinicia Claude Code y completa una conversación con tu cuenta de suscripción.",
		"Réglages mis à jour. Redémarrez Claude Code et terminez une conversation avec votre compte abonné.",
		"Einstellungen aktualisiert. Claude Code neu starten und eine Unterhaltung mit dem Abo-Konto abschließen.",
		"Configurações atualizadas. Reinicie o Claude Code e conclua uma conversa com sua conta de assinante.",
		"Настройки обновлены. Перезапустите Claude Code и завершите один диалог с аккаунтом по подписке.",
	},
	"saveError": {
		"设置保存失败",
		"設定儲存失敗",
		"Couldn’t save settings",
		"設定を保存できませんでした",
		"설정을 저장하지 못했습니다",
		"No se pudieron guardar los ajustes",
		"Échec de l’enregistrement des réglages",
		"Einstellungen konnten nicht gespeichert werden",
		"Não foi possível salvar as configurações",
		"Не удалось сохранить настройки",
	},
	"login": {
		"登录后请手动刷新",
		"登入後請手動重新整理",
		"Sign in, then refresh manually",
		"ログイン後に手動で更新してください",
		"로그인 후 직접 새로 고침하세요",
		"Inicia sesión y actualiza manualmente",
		"Connectez-vous, puis actualisez manuellement",
		"Anmelden und manuell aktualisieren",
		"Entre e atualize manualmente",
		"Войдите и обновите вручную",
	},
	"missing": {"未找到命令行工具", "找不到命令列工具", "CLI not found", "CLI が見つかりません", "CLI를 찾을 수 없음", "No se encontró la CLI", "CLI introuvable", "CLI nicht gefunden", "CLI não encontrada", "CLI не найдена"},
	"error": {
		"暂时无法更新",
		"暫時無法更新",
		"Can’t update right now",
		"現在更新できません",
		"지금 업데이트할 수 없음",
		"No se puede actualizar ahora",
		"Actualisation impossible pour le moment",
		"Aktualisierung derzeit nicht möglich",
		"Não é possível atualizar agora",
		"Сейчас обновить не удалось",
	},
	"pending": {
		"等待新数据",
		"等待新資料",
		"Waiting for new data",
		"新しいデータを待機中",
		"새 데이터 대기 중",
		"Esperando datos nuevos",
		"En attente de nouvelles données",
		"Warten auf neue Daten",
		"Aguardando novos dados",
		"Ожидание новых данных",
	},
	"update":      {"请升级命令行工具", "請更新命令列工具", "Update the CLI", "CLI を更新してください", "CLI를 업데이트하세요", "Actualiza la CLI", "Mettez à jour la CLI", "CLI aktualisieren", "Atualize a CLI", "Обновите CLI"},
	"setup":       {"请先接入", "請先連接", "Connect first", "先に連携してください", "먼저 연결하세요", "Conecta primero", "Connexion requise", "Zuerst verbinden", "Conecte primeiro", "Сначала подключите сервис"},
	"stale":       {"上次读数", "上次讀數", "Last reading", "前回の値", "이전 값", "Última lectura", "Dernière mesure", "Letzter Wert", "Última leitura", "Последнее значение"},
	"5h":          {"5 小时", "5 小時", "5 hours", "5 時間", "5시간", "5 horas", "5 h", "5 Stunden", "5 horas", "5 часов"},
	"week":        {"周额度", "每週額度", "Weekly", "週間", "주간", "Semanal", "Par semaine", "Wöchentlich", "Semanal", "За неделю"},
	"day":         {"日额度", "每日額度", "Daily", "1 日", "일간", "Diario", "Par jour", "Täglich", "Diário", "За день"},
	"month":       {"月额度", "每月額度", "Monthly", "月間", "월간", "Mensual", "Par mois", "Monatlich", "Mensal", "За месяц"},
	"remaining":   {"剩余", "剩餘", "Remaining", "残り", "남음", "Disponible", "Restant", "Verbleibend", "Restante", "Осталось"},
	"reset":       {"重置", "重設", "Resets", "リセット", "초기화", "Reinicio", "Réinitialisation", "Nächster Reset", "Renovação", "Сброс"},
	"updated":     {"更新于", "更新於", "Updated", "最終更新", "업데이트", "Actualizado", "Mise à jour", "Aktualisiert", "Atualizado", "Обновлено"},
	"antigravity": {"反重力", "反重力", "Antigravity", "Antigravity", "Antigravity", "Antigravity", "Antigravity", "Antigravity", "Antigravity", "Antigravity"},
}

func translate(language, key string) string {
	// A model name can contain separators or match an unrelated menu key.
	// Only the final, known quota interval belongs to the translation table.
	const separator = " · "
	if i := strings.LastIndex(key, separator); i > 0 {
		suffix := key[i+len(separator):]
		switch suffix {
		case "5h", "week", "day", "month":
			return key[:i+len(separator)] + translate(language, suffix)
		}
		return key
	}
	row, ok := trayStrings[key]
	if !ok {
		return key
	}
	for i, code := range languages {
		if code == language && row[i] != "" {
			return row[i]
		}
	}
	return row[0]
}

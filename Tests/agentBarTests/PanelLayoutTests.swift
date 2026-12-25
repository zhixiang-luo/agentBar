import Foundation
import Testing
@testable import agentBar

private let reference = Date(timeIntervalSince1970: 1_800_000_000)

private func percent(_ id: String, _ label: String, _ used: Double = 25,
                     group: String? = nil, reset: Date? = nil, detail: String? = nil) -> QuotaWindow {
    QuotaWindow(id: id, label: label, kind: .percentage(usedPercent: used),
                resetsAt: reset, detail: detail, modelGroup: group)
}

private func panel(_ windows: [QuotaWindow], id: String = "antigravity") -> AgentQuotaSnapshot {
    AgentQuotaSnapshot(id: id, name: id, badge: "官方 CLI", accentHex: "", symbolName: "",
                       status: .active, windows: windows, sourceLabel: "fixture",
                       updatedAt: reference, isInstalled: true)
}

@Test("新装和升级默认双列，未识别的布局不能重置其他偏好")
func defaultPanelLayout() throws {
    #expect(AppConfig.default.panelLayout == .dualColumn)
    for layout in ["", #","panelLayout":"future""#, #","panelLayout":null"#, #","panelLayout":false"#] {
        let raw = #"{"language":"ja","showUsedInsteadOfRemaining":false,"appearanceMode":"dark","refreshIntervalMinutes":7\#(layout)}"#
        let config = try JSONDecoder().decode(AppConfig.self, from: Data(raw.utf8))
        #expect(config.panelLayout == .dualColumn)
        #expect(config.language == .japanese && config.appearanceMode == .dark)
        #expect(!config.showUsedInsteadOfRemaining && config.refreshIntervalMinutes == 7)
    }
}

@Test("切换不重查、不动排序和待编辑凭据，保存草稿与重启后仍保持选项")
@MainActor func rememberPanelLayout() throws {
    let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let disk = ConfigStore(baseDirectory: home)
    defer { try? FileManager.default.removeItem(at: home) }
    var initial = AppConfig.default
    initial.providerOrder.reverse()
    initial.showUsedInsteadOfRemaining = false
    disk.saveConfig(initial)
    let store = AgentBarStore(store: disk, autoStart: false)
    let rows = [panel([percent("a", "周额度")]), panel([percent("codex-primary", "5 小时额度")], id: "codex")]
    store.snapshots = rows
    var draft = store.config
    draft.deepseekAPIKey = "fixture"
    store.setPanelLayout(.compactList)
    store.setPanelLayout(.compactList)
    var expected = initial
    expected.panelLayout = .compactList
    #expect(store.config == expected && disk.loadConfig() == expected)
    #expect(store.snapshots == rows && store.checkedAt.isEmpty && !store.isRefreshing)
    store.toggleDisplayMode()
    store.saveCredentials(draft)
    let reopened = AgentBarStore(store: disk, autoStart: false)
    #expect(reopened.config.panelLayout == .compactList)
    #expect(reopened.config.providerOrder == initial.providerOrder && reopened.config.showUsedInsteadOfRemaining)
    #expect(reopened.config.deepseekAPIKey == draft.deepseekAPIKey)
    reopened.setPanelLayout(.dualColumn)
    #expect(disk.loadConfig().panelLayout == .dualColumn)
}

@Test("双列只合并相邻同组的不同周期，紧凑布局保持原序且每条独立")
func panelPairs() {
    let day = percent("a", "5 小时额度", group: "A")
    let week = percent("b", "周额度", group: "A")
    let other = percent("c", "周额度", group: "B")
    let more = percent("d", "5 小时额度", group: "B")
    let balance = QuotaWindow(id: "e", label: "余额", kind: .balance(amount: 10, currency: "CNY", referenceCap: 100))
    let unlimited = percent("codex-credits-unlimited", "全部额度")
    let info = percent("f", "附加", detail: "note")
    let single = percent("g", "今日")
    let windows = [day, week, other, more, balance, unlimited, info, single]
    let paired = PanelRow.rows(windows, layout: .dualColumn)
    #expect(paired.map(\.first) == [day, other, balance, unlimited, info, single])
    #expect(paired.compactMap(\.second) == [week, more])
    let compact = PanelRow.rows(windows, layout: .compactList)
    #expect(compact.map(\.first) == windows && compact.allSatisfy { $0.second == nil })
    #expect(PanelRow.rows([], layout: .dualColumn).isEmpty)
    #expect(PanelRow.rows([day, other], layout: .dualColumn).count == 2)
    #expect(PanelRow.rows([single, percent("h", "今日")], layout: .dualColumn).count == 2)
    #expect(PanelRow.rows([percent("i", "A · 今日"), percent("j", "B · 周额度")], layout: .dualColumn).count == 2)
    #expect(PanelRow.rows([single, unlimited], layout: .dualColumn).count == 2)
    #expect(PanelRow.rows([single, balance], layout: .dualColumn).count == 2)
    #expect(balance.formattedPrimaryValue(showUsed: true) == "¥10.00")
    #expect(unlimited.percentageDigits(showUsed: false, now: reference) == nil)
}

@Test("面板和详情在极小量、舍入边界、过期和非法数值上保持一致")
func panelDigits() {
    let readings: [(Double, String, String)] = [
        (0, "0", "100"), (0.2, "<1", ">99"), (0.5, "1", ">99"), (14.5, "15", "86"),
        (99.8, ">99", "<1"), (100, "100", "0")
    ]
    for (used, usedDigits, remainingDigits) in readings {
        let item = percent("a", "周额度", used)
        #expect(item.percentageDigits(showUsed: true, now: reference) == usedDigits)
        #expect(item.percentageDigits(showUsed: false, now: reference) == remainingDigits)
        #expect(item.formattedPrimaryValue(showUsed: false, now: reference) == "剩余 \(remainingDigits)%")
        #expect(item.formattedPrimaryValue(showUsed: true, now: reference) == "已用 \(usedDigits)%")
    }
    for item in [percent("b", "周额度", reset: reference), percent("c", "周额度", .nan)] {
        #expect(item.percentageDigits(showUsed: false, now: reference) == nil)
        #expect(item.formattedPrimaryValue(showUsed: true, now: reference) == "待同步")
    }
}

@Test("反重力显示真实模型名，附加窗口仅提示最紧张的一项，不会发系统通知")
func modelReadingAndWarning() throws {
    let raw = """
    {"groups":[
      {"name":"Gemini Pro","buckets":[{"window":"5h","remaining_fraction":0.86}]},
      {"name":"Claude and GPT models","buckets":[
        {"window":"5h","remaining_fraction":0.2,"reset_time":1900000000},
        {"window":"weekly","remaining_fraction":0.08}]}
    ]}
    """
    let windows = try #require(AntigravityProvider.parseAgyUsageJSON(raw, includeSupplemental: true))
    let snapshot = panel(windows)
    #expect(snapshot.panelSummary == "Gemini Pro")
    #expect(snapshot.panelWindows.count == 1 && snapshot.panelWindows.first?.modelGroup == "Gemini Pro")
    let warning = try #require(snapshot.supplementalWarning(at: reference, interval: 3))
    #expect(warning.warningText(at: reference)?.name == "Claude / GPT")
    #expect(warning.warningText(at: reference)?.value == "周额度仅剩 8%")
    #expect(QuotaAlerts.candidates(snapshot, now: reference, interval: 3).isEmpty)
    let onlyExtras = panel(Array(windows.dropFirst()))
    #expect(onlyExtras.panelWindows.count == 2)
    #expect(onlyExtras.supplementalWarning(at: reference, interval: 3) == nil)
}

@Test("附加读数仅剩 20% 开始提示，失效、未验证、需登录和已展示的数据不重复提示")
func trustworthyWarnings() {
    let main = percent("codex-primary", "5 小时额度", 91)
    let extra = percent("review", "Review · 周额度", 80)
    let snapshot = panel([main, extra], id: "codex")
    #expect(snapshot.supplementalWarning(at: reference, interval: 3) == extra)
    #expect(snapshot.supplementalWarning(at: reference.addingTimeInterval(361), interval: 3) == nil)
    for item in [percent("review", "Review", 79.99), percent("review", "Review", 100, reset: reference),
                 percent("broken", "Review", 101), percent("invalid", "Review", .nan),
                 QuotaWindow(label: "余额", kind: .balance(amount: 0, currency: "CNY", referenceCap: 100))] {
        #expect(panel([main, item], id: "codex").supplementalWarning(at: reference, interval: 3) == nil)
    }
    var stale = snapshot
    stale.issue = "offline"
    var paused = snapshot
    paused.requiresLogin = true
    var unverified = snapshot
    unverified.unverified = true
    for test in [stale, paused, unverified, panel([main], id: "codex")] {
        #expect(test.supplementalWarning(at: reference, interval: 3) == nil)
    }
}

@Test("倒计时不显示已过期或缺失的时间，语言切换不改变自定义标签")
func localizedPanelTime() {
    func text(_ seconds: Double) -> String? {
        QuotaTimeFormatter.panelCountdown(until: reference.addingTimeInterval(seconds), now: reference)
    }
    #expect(QuotaTimeFormatter.panelCountdown(until: nil, now: reference) == nil)
    #expect(text(0) == nil && text(-1) == nil && text(.infinity) == nil)
    #expect(text(60) == "即将重置")
    #expect(text(120) == "2 分钟后重置")
    #expect(text(3600) == "1 小时后重置")
    #expect(text(9180) == "2 小时 33 分后重置")
    #expect(text(93600) == "1 天 2 小时后重置")
    let custom = percent("x", "My Team · 5 小时额度")
    #expect(custom.panelLabel(translate: false) == custom.label)
    #expect(custom.panelLabel(translate: true) == "My Team · 5 小时")
    for lang in AppLanguage.allCases.dropFirst(2) {
        for key in ["面板布局", "双列卡片", "紧凑列表", "剩余", "已用", "每周", "添加平台", "{0}后重置"] {
            #expect(lang.text(key) != key)
        }
    }
}

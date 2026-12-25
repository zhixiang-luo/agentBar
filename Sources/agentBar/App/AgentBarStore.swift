import AppKit
import Combine
import Foundation
import SwiftUI

@MainActor
final class AgentBarStore: ObservableObject {
    @Published var config: AppConfig
    @Published var customProviders: [CustomProviderConfig]
    @Published var snapshots: [AgentQuotaSnapshot] = []
    // One start time for the entire batch, even as individual providers finish.
    private(set) var refreshStartedAt: Date?
    @Published private(set) var refreshingIDs = Set<String>() {
        didSet {
            if oldValue.isEmpty != refreshingIDs.isEmpty {
                refreshStartedAt = refreshingIDs.isEmpty ? nil : Date()
            }
        }
    }
    @Published private(set) var checkedAt: [String: Date] = [:]
    @Published private(set) var alertError: String?
    @Published var bannerFailed = false
    var isRefreshing: Bool { !refreshingIDs.isEmpty }
    var lastRefreshDate: Date? {
        snapshots.filter { $0.status == .active }.map(\.updatedAt).min()
    }
    private var requestIDs: [String: UUID] = [:]
    private var tasks: [String: Task<Void, Never>] = [:]
    private var backoff: [String: Date] = [:]
    private var failures: [String: Int] = [:]
    private var resetTimer: Timer?
    private var cacheWatcher: CacheWatcher?
    private var authWatcher: CacheWatcher?
    private var wake: AnyCancellable?
    private var saved: AppConfig
    private var savedCustom: [CustomProviderConfig]
    let autoStart: Bool
    @Published var claudeHookInstalled: Bool
    @Published var statusBannerMessage: String?
    @Published var isPreviewingDemo: Bool = false
    @Published var isSetupDrawerExpanded: Bool = false
    @Published var measuredBodyHeight: CGFloat = 170

    private let store: ConfigStore
    private var antigravityPaused: Bool
    private var refreshTimer: Timer?

    init(store: ConfigStore = .shared, autoStart: Bool = true) {
        self.store = store
        self.antigravityPaused = store.antigravityLoginPaused
        self.autoStart = autoStart
        let initial = store.loadConfig()
        AppLanguage.current = initial.language
        let providers = store.loadCustomProviders()
        self.saved = initial
        self.savedCustom = providers
        self.config = initial
        self.customProviders = providers
        self.claudeHookInstalled = ClaudeHookInstaller.isInstalled
        NSApp?.appearance = self.config.appearanceMode.nsAppearance
        if autoStart {
            scheduleAutoRefresh()
            wake = NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
                .sink { [weak self] _ in Task { @MainActor in self?.refreshIfStale() } }
            cacheWatcher = CacheWatcher(directory: store.cacheDirectory) { [weak self] ids in
                Task { @MainActor in self?.refreshCache(ids) }
            }
            watchCodexAccount()
            start(enabled)
        }
    }

    var activeSnapshots: [AgentQuotaSnapshot] {
        if isPreviewingDemo {
            return Self.demoSnapshots()
        }
        return snapshots.filter {
            switch $0.status {
            case .active, .error: return true
            case .needsSetup, .unavailable: return false
            }
        }
    }

    var setupSnapshots: [AgentQuotaSnapshot] {
        guard !isPreviewingDemo else { return [] }
        return snapshots.filter {
            switch $0.status {
            case .needsSetup: return true
            case .unavailable: return !config.hideUnconfiguredProviders
            case .active, .error: return false
            }
        }
    }

    var visibleSnapshots: [AgentQuotaSnapshot] {
        if isPreviewingDemo {
            return Self.demoSnapshots()
        }
        let filtered = config.hideUnconfiguredProviders
            ? snapshots.filter { $0.status.isVisibleByDefault }
            : snapshots
        // 已同步出额度的卡片永远置顶，待配置卡片排在下方
        return filtered.sorted { lhs, rhs in
            Self.sortRank(lhs.status) < Self.sortRank(rhs.status)
        }
    }

    private static func sortRank(_ status: ProviderStatus) -> Int {
        switch status {
        case .active: return 0
        case .error: return 1
        case .needsSetup: return 2
        case .unavailable: return 3
        }
    }

    var hiddenCount: Int {
        guard !isPreviewingDemo else { return 0 }
        return max(0, snapshots.count - visibleSnapshots.count)
    }

    func snapshot(for id: String) -> AgentQuotaSnapshot? {
        snapshots.first { $0.id == id }
    }

    /// 返回用于设置页展示与拖拽排序的所有平台描述（内置 + 自定义），严格遵循当前排序规则
    var orderedAllDescriptors: [ProviderDescriptor] {
        let customDescs = customProviders.map {
            ProviderDescriptor(
                id: $0.id,
                name: $0.name,
                subtitle: $0.mode.title,
                accentHex: $0.accentHex,
                symbolName: $0.mode == .command ? "terminal" : "globe",
                isCustom: true
            )
        }
        let all = ProviderRegistry.builtInDescriptors + customDescs
        return all.sorted { lhs, rhs in
            config.orderIndex(for: lhs.id) < config.orderIndex(for: rhs.id)
        }
    }

    func ensureOrderContainsAllProviders() {
        let allIDs = (ProviderRegistry.builtInDescriptors.map(\.id) + customProviders.map(\.id))
        var order = config.providerOrder.filter { allIDs.contains($0) }
        for id in allIDs where !order.contains(id) {
            order.append(id)
        }
        if order != config.providerOrder {
            config.providerOrder = order
        }
    }

    func moveProvider(fromID: String, toID: String) {
        guard config.enableCustomOrder, fromID != toID else { return }
        ensureOrderContainsAllProviders()
        guard let fromIdx = config.providerOrder.firstIndex(of: fromID),
              let toIdx = config.providerOrder.firstIndex(of: toID) else { return }
        let item = config.providerOrder.remove(at: fromIdx)
        config.providerOrder.insert(item, at: toIdx)
        applyOrderingToSnapshots()
        store.saveConfig(config)
    }

    func nudgeProvider(id: String, direction: Int) {
        guard config.enableCustomOrder else { return }
        ensureOrderContainsAllProviders()
        guard let idx = config.providerOrder.firstIndex(of: id) else { return }
        let target = idx + direction
        guard config.providerOrder.indices.contains(target) else { return }
        config.providerOrder.swapAt(idx, target)
        applyOrderingToSnapshots()
        store.saveConfig(config)
    }

    func applyOrderingToSnapshots() {
        snapshots.sort { lhs, rhs in
            config.orderIndex(for: lhs.id) < config.orderIndex(for: rhs.id)
        }
    }

    func saveCredentials(_ draft: AppConfig) {
        config.deepseekAPIKey = draft.deepseekAPIKey
        config.deepseekReferenceCap = draft.deepseekReferenceCap
        config.cursorAPIKey = draft.cursorAPIKey
        config.cursorMonthlyBudgetUSD = draft.cursorMonthlyBudgetUSD
        config.opencodeCommand = draft.opencodeCommand
        config.proxyURL = draft.proxyURL
        saveConfig()
    }

    func saveConfig() {
        ensureOrderContainsAllProviders()
        store.saveConfig(config)
        NSApp?.appearance = config.appearanceMode.nsAppearance
        SettingsWindowController.shared.applyAppearance(config.appearanceMode)
        let old = saved
        saved = config
        var changed = Set(old.enabledBuiltInIDs).symmetricDifference(config.enabledBuiltInIDs)
        if old.cursorAPIKey != config.cursorAPIKey || old.cursorMonthlyBudgetUSD != config.cursorMonthlyBudgetUSD { changed.insert("cursor") }
        if old.deepseekAPIKey != config.deepseekAPIKey || old.deepseekReferenceCap != config.deepseekReferenceCap { changed.insert("deepseek") }
        if old.opencodeCommand != config.opencodeCommand { changed.insert("opencode") }
        if old.proxyURL != config.proxyURL {
            changed.formUnion(["codex", "cursor", "deepseek", "antigravity"])
            changed.formUnion(customProviders.filter { $0.mode == .httpJSON }.map(\.id))
        }
        if autoStart, old.refreshIntervalMinutes != config.refreshIntervalMinutes { scheduleAutoRefresh() }
        if changed.contains("codex") { watchCodexAccount() }
        invalidate(changed)
        applyOrderingToSnapshots()
    }

    func saveCustomProviders() {
        store.saveCustomProviders(customProviders)
        let ids = Set((savedCustom + customProviders).map(\.id))
        let changed = ids.filter { id in
            savedCustom.first { $0.id == id } != customProviders.first { $0.id == id }
        }
        savedCustom = customProviders
        invalidate(changed)
    }

    func setLanguage(_ language: AppLanguage) {
        guard config.language != language else { return }
        AppLanguage.current = language
        config.language = language
        saved.language = language
        store.saveConfig(config)
        SettingsWindowController.shared.updateTitle()
    }

    func setAlerts(_ on: Bool) {
        alertError = nil
        if !on {
            config.lowQuotaAlerts = false
            saveConfig()
            return
        }
        Task {
            if await QuotaAlerts.authorize() {
                config.lowQuotaAlerts = true
                saveConfig()
            } else {
                alertError = "未取得通知权限，请在系统设置中允许 agentBar 发送通知。"
            }
        }
    }

    func setPanelLayout(_ layout: PanelLayout) {
        guard layout != config.panelLayout else { return }
        config.panelLayout = layout
        saved.panelLayout = layout
        store.saveConfig(config)
    }

    func toggleDisplayMode() {
        config.showUsedInsteadOfRemaining.toggle()
        saved.showUsedInsteadOfRemaining = config.showUsedInsteadOfRemaining
        store.saveConfig(config)
    }

    func installClaudeHook() {
        bannerFailed = false
        switch ClaudeHookInstaller.install() {
        case .success(let message):
            claudeHookInstalled = ClaudeHookInstaller.isInstalled
            statusBannerMessage = message
        case .failure(let error):
            bannerFailed = true
            statusBannerMessage = "安装钩子失败：\(error.localizedDescription)"
        }
        refreshCache(["claude-code"])
    }

    func uninstallClaudeHook() {
        bannerFailed = false
        switch ClaudeHookInstaller.uninstall() {
        case .success(let message):
            claudeHookInstalled = ClaudeHookInstaller.isInstalled
            statusBannerMessage = message
        case .failure(let error):
            bannerFailed = true
            statusBannerMessage = "卸载钩子失败：\(error.localizedDescription)"
        }
        refreshCache(["claude-code"])
    }

    private var enabled: [any QuotaProvider] {
        ProviderRegistry.activeProviders(config: config, customConfigs: customProviders)
    }

    var allHidden: Bool { enabled.isEmpty }

    func header(at now: Date) -> String {
        if isPreviewingDemo { return tr("示例") }
        if isRefreshing { return activeSnapshots.isEmpty ? tr("正在检查…") : tr("刷新中…") }
        if allHidden { return tr("全部隐藏") }
        if activeSnapshots.isEmpty { return tr("尚未接入") }
        if activeSnapshots.allSatisfy({ $0.status != .active }) { return tr("暂时无法更新") }
        let pending = activeSnapshots.filter {
            $0.status != .active || $0.stale(at: now, interval: config.refreshIntervalMinutes) || $0.hasExpiredWindow(at: now)
        }
        if !pending.isEmpty { return pending.count == activeSnapshots.count ? tr("待同步") : tr("部分未更新") }
        return QuotaTimeFormatter.relativeUpdateText(from: lastRefreshDate, now: now)
    }

    var menuHint: String {
        let now = Date()
        let choices = snapshots.filter { $0.status == .active && !$0.stale(at: now, interval: config.refreshIntervalMinutes) }
            .flatMap { snap in snap.panelWindows.map { (snap.panelName, snap.usesBuiltInLabels ? tr($0.label) : $0.label, $0) } }
            .filter { _, _, win in
                if case .percentage = win.kind { return !win.isUnlimited && !win.expired(at: now) }
                return false
            }
        guard let (name, label, win) = choices.min(by: { $0.2.remainingRatio < $1.2.remainingRatio }) else { return "agentBar · " + header(at: now) }
        return "\(name) · \(label) · \(win.formattedPrimaryValue(showUsed: config.showUsedInsteadOfRemaining))"
    }

    private func watchCodexAccount() {
        let directory = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(".codex")
        guard autoStart, config.isBuiltInEnabled("codex") else { authWatcher = nil; return }
        authWatcher = CacheWatcher(directory: directory, names: ["codex": "auth.json"]) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.config.isBuiltInEnabled("codex") else { return }
                self.invalidate(["codex"])
            }
        }
    }

    private func invalidate(_ ids: Set<String>) {
        guard !ids.isEmpty else { return }
        for id in ids {
            requestIDs[id] = nil
            tasks.removeValue(forKey: id)?.cancel()
            refreshingIDs.remove(id)
            checkedAt[id] = nil
            backoff[id] = nil
            failures[id] = nil
        }
        snapshots.removeAll { ids.contains($0.id) }
        scheduleReset()
        start(enabled.filter { ids.contains($0.descriptor.id) })
    }

    private func refreshCache(_ ids: Set<String>) {
        for provider in enabled where ids.contains(provider.descriptor.id) {
            let id = provider.descriptor.id
            // An atomic replacement can arrive after a reader opened the old file.
            if let running = tasks[id] {
                Task {
                    await running.value
                    await refresh(enabled.filter { $0.descriptor.id == id })
                }
            } else { start([provider]) }
        }
    }

    func refreshIfStale(maxAgeSeconds: TimeInterval = 20) {
        let now = Date()
        start(enabled.filter { provider in
            let id = provider.descriptor.id
            let command = id == "antigravity" || id == "opencode" || customProviders.contains { $0.id == id && $0.mode == .command }
            let age = command ? max(60, maxAgeSeconds) : maxAgeSeconds
            return now.timeIntervalSince(checkedAt[id] ?? .distantPast) >= age ||
                snapshot(for: id)?.panelWindows.contains { win in
                    guard let reset = win.resetsAt else { return false }
                    return (checkedAt[id] ?? .distantPast) < reset && reset <= now
                } == true
        })
    }

    func refreshAll() async { await refresh(enabled) }

    func refreshOne(_ id: String) async {
        await refresh(enabled.filter { $0.descriptor.id == id }, retryLogin: true)
    }

    func refresh(_ providers: [any QuotaProvider], retryLogin: Bool = false) async {
        let pending = start(providers, manual: true, retryLogin: retryLogin)
        for task in pending { await task.value }
    }

    @discardableResult
    private func start(_ providers: [any QuotaProvider], manual: Bool = false, retryLogin: Bool = false) -> [Task<Void, Never>] {
        var pending: [Task<Void, Never>] = []
        for provider in providers {
            let id = provider.descriptor.id
            if let running = tasks[id] { pending.append(running); continue }
            let paused = id == "antigravity" && antigravityPaused
            if paused && !retryLogin {
                if snapshot(for: id) == nil { insert(AntigravityProvider().loginRequired()) }
                continue
            }
            if let until = snapshot(for: id)?.retryAfter, until > Date() { continue }
            if !manual, let until = backoff[id], until > Date() { continue }
            if id == "codex" && authWatcher == nil { watchCodexAccount() }
            if id == "claude-code" { claudeHookInstalled = ClaudeHookInstaller.isInstalled }
            refreshingIDs.insert(id)
            let request = UUID()
            requestIDs[id] = request
            let checkLogin = paused || (id == "antigravity" && store.hasLegacyLoginPause)
            let context = ProviderContext(config: config, store: store, previous: snapshot(for: id), bypassCache: checkLogin) { [weak self] cached in
                guard let self, self.requestIDs[id] == request, !Task.isCancelled, self.snapshot(for: id)?.status != .active else { return }
                self.insert(cached)
            }
            let task = Task { [weak self] in
                let result = await provider.fetch(context: context)
                // Invalidated tasks may finish after an account or configuration change.
                guard !Task.isCancelled, let self, self.requestIDs[id] == request else { return }
                self.requestIDs[id] = nil
                self.publish(result)
                self.tasks[id] = nil
                self.refreshingIDs.remove(id)
            }
            tasks[id] = task
            pending.append(task)
        }
        return pending
    }

    private func publish(_ result: AgentQuotaSnapshot) {
        let now = Date()
        let id = result.id
        checkedAt[id] = now
        var next = result
        let prior = snapshot(for: id)
        if id == "antigravity" {
            // Authentication pauses polling. Transport errors use ordinary backoff, even during a retry.
            if result.requiresLogin != antigravityPaused || store.hasLegacyLoginPause {
                antigravityPaused = result.requiresLogin
                store.antigravityLoginPaused = result.requiresLogin
            }
        }
        if let prior, prior.status == .active, prior.accountKey == result.accountKey {
            if case .error(let reason) = result.status {
                next = prior
                next.issue = reason
                next.requiresLogin = result.requiresLogin
                next.recoveryAction = result.recoveryAction
                next.retryAfter = result.retryAfter
            } else if result.status == .active, !prior.requiresLogin,
                       (result.updatedAt < prior.updatedAt && result.unverified == prior.unverified) || (result.unverified && !prior.unverified) {
                next = prior
                next.issue = result.issue ?? "没有取得更新的可信读数，保留上次记录。"
                next.requiresLogin = result.requiresLogin
                next.recoveryAction = result.recoveryAction
                next.retryAfter = result.retryAfter
            }
        }
        if case .error = result.status { recordFailure(id, now) }
        else if result.issue != nil { recordFailure(id, now) }
        else { failures[id] = nil; backoff[id] = nil }

        insert(next)
        if config.lowQuotaAlerts && autoStart { QuotaAlerts.notify(next, now: now, interval: config.refreshIntervalMinutes) }
        scheduleReset()
    }

    private func insert(_ next: AgentQuotaSnapshot) {
        let id = next.id
        if let index = snapshots.firstIndex(where: { $0.id == id }) { snapshots[index] = next }
        else {
            let position = snapshots.firstIndex { config.orderIndex(for: $0.id) > config.orderIndex(for: id) }
            snapshots.insert(next, at: position ?? snapshots.count)
        }
    }

    private func recordFailure(_ id: String, _ now: Date) {
        let n = min(5, (failures[id] ?? 0) + 1)
        failures[id] = n
        backoff[id] = now.addingTimeInterval(Double(15 << n))
    }

    private func scheduleReset() {
        guard autoStart else { return }
        resetTimer?.invalidate()
        let now = Date()
        let windows = snapshots.flatMap { snap in snap.panelWindows.compactMap { win in
            win.resetsAt.map { (snap.id, $0) }
        } }.filter { $0.1 > now }
        guard let first = windows.map({ $0.1 }).min() else { return }
        let ids = Set(windows.filter { $0.1 == first }.map { $0.0 })
        let timer = Timer(fire: first, interval: 0, repeats: false) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                self.objectWillChange.send()
                self.scheduleReset()
                self.start(self.enabled.filter { ids.contains($0.descriptor.id) })
            }
        }
        resetTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    func testCustomProvider(_ custom: CustomProviderConfig) async -> AgentQuotaSnapshot {
        let context = ProviderContext(config: config, store: store)
        return await CustomProvider(config: custom).fetch(context: context)
    }

    func testDeepSeek(_ draft: AppConfig) async -> AgentQuotaSnapshot {
        let context = ProviderContext(config: draft, store: store, bypassCache: true)
        return await DeepSeekProvider().fetch(context: context)
    }

    private func scheduleAutoRefresh() {
        refreshTimer?.invalidate()
        let seconds = TimeInterval(max(1, min(60, config.refreshIntervalMinutes)) * 60)
        refreshTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.start(self.enabled.filter { Date().timeIntervalSince(self.checkedAt[$0.descriptor.id] ?? .distantPast) >= 20 })
            }
        }
    }

    /// 示例效果卡片（方便首次打开尚未配置平台的用户预览实际额度条效果）
    static func demoSnapshots(now: Date = Date()) -> [AgentQuotaSnapshot] {
        [
            AgentQuotaSnapshot(
                id: "demo-codex",
                name: "Codex",
                badge: "示例 · Plus",
                accentHex: "#10A37F",
                symbolName: "terminal.fill",
                status: .active,
                windows: [
                    QuotaWindow(
                        id: "demo-codex-5h",
                        label: "5 小时额度",
                        kind: .percentage(usedPercent: 18),
                        resetsAt: now.addingTimeInterval(3 * 3600 + 42 * 60)
                    ),
                    QuotaWindow(
                        id: "demo-codex-week",
                        label: "周额度",
                        kind: .percentage(usedPercent: 64),
                        resetsAt: now.addingTimeInterval(3 * 86400 + 5 * 3600)
                    )
                ],
                sourceLabel: "示例数据",
                updatedAt: now,
                isInstalled: true
            ),
            AgentQuotaSnapshot(
                id: "demo-antigravity",
                name: "Antigravity（反重力）",
                badge: "示例 · CLI",
                accentHex: "#4285F4",
                symbolName: "atom",
                status: .active,
                windows: [
                    QuotaWindow(
                        id: "demo-agy-5h",
                        label: "5 小时额度",
                        kind: .percentage(usedPercent: 86),
                        resetsAt: now.addingTimeInterval(52 * 60)
                    ),
                    QuotaWindow(
                        id: "demo-agy-week",
                        label: "周额度",
                        kind: .percentage(usedPercent: 32),
                        resetsAt: now.addingTimeInterval(5 * 86400)
                    )
                ],
                sourceLabel: "示例数据",
                updatedAt: now,
                isInstalled: true
            ),
            AgentQuotaSnapshot(
                id: "demo-deepseek",
                name: "DeepSeek",
                badge: "示例 · 余额",
                accentHex: "#4D6BFE",
                symbolName: "waveform.path.ecg",
                status: .active,
                windows: [
                    QuotaWindow(
                        id: "demo-ds-bal",
                        label: "账户可用余额（CNY）",
                        kind: .balance(amount: 36.80, currency: "CNY", referenceCap: 50.0),
                        resetsAt: nil,
                        detail: "充值 ¥35.00 · 赠送 ¥1.80"
                    )
                ],
                sourceLabel: "示例数据",
                updatedAt: now,
                isInstalled: true
            )
        ]
    }
}

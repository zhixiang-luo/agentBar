import Foundation
import Testing
@testable import agentBar

private func temporaryStore() -> ConfigStore {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    return ConfigStore(baseDirectory: directory)
}

private func reading(_ id: String, now: Date = Date(), status: ProviderStatus = .active) -> AgentQuotaSnapshot {
    let window = QuotaWindow(id: "w", label: "周额度", kind: .percentage(usedPercent: 80), resetsAt: now.addingTimeInterval(3600))
    return AgentQuotaSnapshot(id: id, name: id, badge: "测试", accentHex: "#ffffff", symbolName: "star",
                              status: status, windows: status == .active ? [window] : [],
                              sourceLabel: "fixture", updatedAt: now, isInstalled: true)
}

private actor Gate {
    private var continuations: [CheckedContinuation<Void, Never>] = []
    var count: Int { continuations.count }
    func wait() async { await withCheckedContinuation { continuations.append($0) } }
    func finish() { continuations.forEach { $0.resume() }; continuations.removeAll() }
}

private struct StubProvider: QuotaProvider {
    let result: AgentQuotaSnapshot
    var gate: Gate? = nil
    var descriptor: ProviderDescriptor {
        ProviderDescriptor(id: result.id, name: result.name, subtitle: "", accentHex: "", symbolName: "", isCustom: false)
    }
    func fetch(context: ProviderContext) async -> AgentQuotaSnapshot {
        await gate?.wait()
        return result
    }
}

@Test("慢平台不阻塞先到的结果，重复请求合并，关闭后旧结果不能回写")
@MainActor func independentPublishAndCancellation() async throws {
    let config = temporaryStore()
    defer { try? FileManager.default.removeItem(at: config.baseDirectory) }
    let store = AgentBarStore(store: config, autoStart: false)
    let gate = Gate()
    let slow = StubProvider(result: reading("codex"), gate: gate)
    let first = Task { await store.refresh([slow, StubProvider(result: reading("antigravity"))]) }
    for _ in 0..<100 {
        if let _ = store.snapshot(for: "antigravity"), await gate.count == 1 { break }
        try await Task.sleep(for: .milliseconds(5))
    }
    #expect(store.snapshot(for: "antigravity") != nil)
    #expect(store.refreshingIDs == ["codex"])
    let startedAt = try #require(store.refreshStartedAt)
    let second = Task { await store.refresh([slow]) }
    try await Task.sleep(for: .milliseconds(15))
    #expect(await gate.count == 1)
    #expect(store.refreshStartedAt == startedAt)
    store.config.setBuiltIn("codex", enabled: false)
    store.saveConfig()
    await gate.finish()
    await first.value
    await second.value
    #expect(store.snapshot(for: "codex") == nil)
    #expect(store.refreshStartedAt == nil)
    #expect(!store.isRefreshing)
    store.config.appearanceMode = .dark
    store.saveConfig()
    #expect(!store.isRefreshing)
}

@Test("失败不更新采集时间，未核实的日志不覆盖同账号的在线快照")
@MainActor func staleAndRecovered() async {
    let config = temporaryStore()
    defer { try? FileManager.default.removeItem(at: config.baseDirectory) }
    let store = AgentBarStore(store: config, autoStart: false)
    let now = Date()
    var original = reading("codex", now: now.addingTimeInterval(-120))
    original.accountKey = "1"
    await store.refresh([StubProvider(result: original)])
    var local = reading("codex")
    local.accountKey = "1"
    local.unverified = true
    await store.refresh([StubProvider(result: local)])
    #expect(store.snapshot(for: "codex")?.updatedAt == original.updatedAt)
    var failure = reading("codex", status: .error(message: "断网"))
    failure.accountKey = "1"
    await store.refresh([StubProvider(result: failure)])
    #expect(store.snapshot(for: "codex")?.issue == "断网")
    #expect(store.lastRefreshDate == original.updatedAt)
    #expect(store.header(at: now) == "待同步")
    failure.accountKey = "2"
    await store.refresh([StubProvider(result: failure)])
    #expect(store.snapshot(for: "codex")?.windows.isEmpty == true)
    await store.refresh([StubProvider(result: reading("codex"))])
    #expect(store.header(at: Date()) == "刚刚更新")
}

@Test("过期只影响到期窗口，低额度提醒忽略旧读数和未确认来源")
func expiryAndAlert() throws {
    let now = Date()
    var snap = reading("codex", now: now)
    let current = try #require(QuotaAlerts.candidates(snap, now: now, interval: 3).first)
    #expect(current.0 == QuotaAlerts.candidates(snap, now: now.addingTimeInterval(30), interval: 3).first?.0)
    #expect(QuotaAlerts.candidates(snap, now: now.addingTimeInterval(400), interval: 3).isEmpty)
    snap.unverified = true
    #expect(QuotaAlerts.candidates(snap, now: now, interval: 3).isEmpty)
    let raw = #"{"payload":{"rate_limits":{"primary":{"used_percent":80,"resets_at":1},"secondary":{"used_percent":45}}}}"#
    let parsed = try #require(CodexProvider.parseRateLimits(fromJSONL: raw, now: now))
    #expect(parsed.windows[0].formattedPrimaryValue(showUsed: false) == "待同步")
    #expect(parsed.windows[0].usedPercent == 80)
    #expect(parsed.windows[1].formattedPrimaryValue(showUsed: true) == "已用 45%")
}

@Test("多会话选择同账号的最新事件，过滤其他类别，忽略不完整尾行")
func eventTimestampsAndLimits() throws {
    let store = temporaryStore()
    defer { try? FileManager.default.removeItem(at: store.baseDirectory) }
    func line(_ hour: Int, _ value: Int, account: String = "1", limit: String = "codex") -> String {
        """
        {"timestamp":"2026-12-16T\(hour):00:00Z","payload":{"rate_limits":{"account_id":"\(account)","limit_id":"\(limit)","primary":{"used_percent":\(value)}}}}

        """
    }
    let a = store.baseDirectory.appendingPathComponent("a.jsonl")
    let b = store.baseDirectory.appendingPathComponent("b.jsonl")
    try Data((line(11,76) + line(10,11) + line(12,34,account:"2") + line(13,94,limit:"review") + "{\"payload\":").utf8).write(to: a)
    try Data(line(10,28).utf8).write(to: b)
    try FileManager.default.setAttributes([.modificationDate: Date().addingTimeInterval(60)], ofItemAtPath: b.path)
    let latest = try #require(CodexProvider.scanLatestRateLimits(in: store.baseDirectory, accountID: "1"))
    #expect(latest.windows.first?.usedPercent.rounded() == 76)
}

@Test("缓存缺采集时间时沿用文件时间，不把打开面板的时间当成数据时间")
func cacheDate() async throws {
    let store = temporaryStore()
    defer { try? FileManager.default.removeItem(at: store.baseDirectory) }
    let url = store.cacheFileURL(for: "claude-code")
    try Data(#"{"windows":[{"label":"周额度","usedPercent":49}]}"#.utf8).write(to: url)
    let past = Date(timeIntervalSince1970: 1_700_000_000)
    try FileManager.default.setAttributes([.modificationDate: past], ofItemAtPath: url.path)
    let snap = await ClaudeCodeProvider().fetch(context: ProviderContext(config: .default, store: store))
    #expect(snap.updatedAt == past)
    #expect(snap.stale(at: Date(), interval: 3))
}

@Test("旧版 CLI、第三方专属额度、空余额及限流响应均有明确处理")
func invalidProviders() throws {
    #expect(CLIVersions.parse("2.1.62 (Claude Code)") == "2.1.62")
    #expect(!ClaudeCodeProvider.supportsLimits("2.1.62"))
    #expect(ClaudeCodeProvider.supportsLimits("2.1.80"))
    #expect(ClaudeCodeProvider.supportsLimits("2.1.103"))
    let raw = #"{"groups":[{"name":"Claude and GPT","buckets":[{"window":"weekly","remaining_fraction":0.5}]}]}"#
    #expect(AntigravityProvider.parseAgyUsageJSON(raw) == nil)
    #expect(throws: (any Error).self) { try DeepSeekProvider.parseBalanceJSON(data: Data("{}".utf8), referenceCap: 50) }
    let now = Date()
    let response = HTTPURLResponse(url: URL(string: "https://example.invalid")!, statusCode: 429, httpVersion: nil, headerFields: ["Retry-After": "90"])!
    do {
        try RetryDelay.check(response, now: now)
        Issue.record("未识别限流")
    } catch let delay as RetryDelay {
        #expect(delay.until == now.addingTimeInterval(90))
    }
}

@Test("只保存草稿里的密钥相关字段，保留先前更改的显示选项")
@MainActor func saveDraft() throws {
    let config = temporaryStore()
    defer { try? FileManager.default.removeItem(at: config.baseDirectory) }
    let store = AgentBarStore(store: config, autoStart: false)
    var draft = store.config
    draft.deepseekAPIKey = "test"
    store.toggleDisplayMode()
    #expect(config.loadConfig().deepseekAPIKey.isEmpty)
    store.saveCredentials(draft)
    #expect(config.loadConfig().deepseekAPIKey == "test")
    #expect(config.loadConfig().showUsedInsteadOfRemaining != draft.showUsedInsteadOfRemaining)
    #expect(!store.isRefreshing)
}

@Test("钩子完整恢复旧状态栏，外部编辑和无效配置都拒绝覆盖")
func hookRoundTrip() throws {
    let store = temporaryStore()
    defer { try? FileManager.default.removeItem(at: store.baseDirectory) }
    let url = store.baseDirectory.appendingPathComponent("settings.json")
    let initial = Data(#"{"statusLine":{"type":"command","command":"true","padding":3},"extra":123}"#.utf8)
    try initial.write(to: url)
    _ = try ClaudeHookInstaller.configure(install: true, url: url, store: store)
    let installed = try Data(contentsOf: url)
    try initial.write(to: url)
    #expect(throws: (any Error).self) { try ClaudeHookInstaller.configure(install: false, url: url, store: store) }
    #expect(try Data(contentsOf: url) == initial)
    try installed.write(to: url)
    _ = try ClaudeHookInstaller.configure(install: false, url: url, store: store)
    let result = try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? NSDictionary
    #expect(result == (try JSONSerialization.jsonObject(with: initial) as? NSDictionary))
    try Data("{".utf8).write(to: url)
    #expect(throws: (any Error).self) { try ClaudeHookInstaller.configure(install: true, url: url, store: store) }
    #expect(try Data(contentsOf: url) == Data("{".utf8))
}

@Test("同时排空两个命令输出管道并按超时结束等待")
func shellHandling() async {
    let result = await ShellRunner.runShell("/usr/bin/yes x | /usr/bin/head -c 131072 >&2; printf done", timeout: 4)
    #expect(result.stdout == "done")
    #expect(result.stderr.count >= 131072)
    let slow = await ShellRunner.runShell("/bin/sleep 1", timeout: 0.1)
    #expect(slow.exitCode == 124)
}

@Test("配置迁移沿用原来的剩余显示和勾选项，提醒默认关闭")
func migratePreferences() throws {
    let legacy = Data(#"{"showUsedInsteadOfRemaining":false,"enabledBuiltInIDs":["deepseek"]}"#.utf8)
    let c = try JSONDecoder().decode(AppConfig.self, from: legacy)
    #expect(c.enabledBuiltInIDs == ["deepseek"])
    #expect(!c.showUsedInsteadOfRemaining && !c.lowQuotaAlerts && c.tokenUsageEnabled)
    #expect(AppConfig.default.showUsedInsteadOfRemaining)
    #expect(SettingsTab.allCases.contains(.usage))
}

@Test("附加额度保留原始类别，两种窗口都能在详情里核对")
func extraLimits() throws {
    let data = Data(#"{"rate_limit":{"primary_window":{"used_percent":18}},"additional_rate_limits":[{"limit_name":"Review","rate_limit":{"primary_window":{"used_percent":10},"secondary_window":{"used_percent":41}}}]}"#.utf8)
    let parsed = try #require(CodexProvider.parseWhamUsageJSON(data: data))
    #expect(parsed.windows.count == 3)
    #expect(parsed.windows[1].label.hasPrefix("Review"))
    #expect(parsed.windows[2].label.contains("周"))
    let snap = AgentQuotaSnapshot(id: "codex", name: "Codex", badge: "", accentHex: "", symbolName: "", status: .active,
                                  windows: parsed.windows, sourceLabel: "", updatedAt: Date(), isInstalled: true)
    #expect(snap.panelWindows.count == 1)
}

@Test("非零退出不向用户显示命令、令牌或标准错误")
func commandErrorsStayPrivate() async throws {
    let store = temporaryStore()
    defer { try? FileManager.default.removeItem(at: store.baseDirectory) }
    var custom = CustomProviderConfig.commandTemplate()
    custom.command = "echo 'sensitive-diagnostic' >&2; exit 9"
    let result = await CustomProvider(config: custom).fetch(context: ProviderContext(config: .default, store: store))
    let reason = try #require(result.explanation)
    #expect(!reason.contains("sensitive-diagnostic"))
    #expect(reason.contains("9"))
}

@Test("采集脚本只保留额度字段，两个窗口均能离线解析")
func hookPayload() async throws {
    let store = temporaryStore()
    defer { try? FileManager.default.removeItem(at: store.baseDirectory) }
    let url = store.baseDirectory.appendingPathComponent("settings.json")
    _ = try ClaudeHookInstaller.configure(install: true, url: url, store: store)
    let script = store.scriptsDirectory.appendingPathComponent("claude-statusline-hook.sh")
    let raw = #"{"transcript_path":"do-not-store","rate_limits":{"five_hour":{"used_percentage":9},"seven_day":{"used_percentage":42}}}"#
    let result = await ShellRunner.runShell("printf '%s' '\(raw)' | /bin/zsh '\(script.path)'")
    #expect(result.exitCode == 0)
    let cache = try #require(store.readStandardCache(for: "claude-code"))
    #expect(cache.windows.map(\.usedPercent) == [9, 42])
    let file = try String(contentsOf: store.cacheFileURL(for: "claude-code"), encoding: .utf8)
    #expect(!file.contains("do-not-store"))
}

@Test("原子替换缓存时只通知受影响的平台，并合并连续写入")
@MainActor func atomicCacheUpdates() async throws {
    let store = temporaryStore()
    defer { try? FileManager.default.removeItem(at: store.baseDirectory) }
    var changes: [Set<String>] = []
    let observer = try #require(CacheWatcher(directory: store.cacheDirectory) { ids in changes.append(ids) })
    let url = store.cacheFileURL(for: "claude-code")
    try Data("{}".utf8).write(to: url, options: .atomic)
    try Data(#"{"windows":[]}"#.utf8).write(to: url, options: .atomic)
    for _ in 0..<100 where changes.isEmpty { try await Task.sleep(for: .milliseconds(20)) }
    withExtendedLifetime(observer) {
        #expect(changes == [Set(["claude-code"])])
    }
}

@Test("刷新指示器忽略短请求，匀速旋转且在同一周期内回到起点")
func refreshRotation() {
    #expect(RefreshGlyph.degrees(elapsed: -1) == 0)
    #expect(RefreshGlyph.degrees(elapsed: 0.05) == 0)
    #expect(RefreshGlyph.degrees(elapsed: 0.2) == 0)
    #expect(abs(RefreshGlyph.degrees(elapsed: 0.75) - 180) < 0.001)
    #expect(abs(RefreshGlyph.degrees(elapsed: 1.85) - 180) < 0.001)
    #expect((0..<360).contains(RefreshGlyph.degrees(elapsed: 22.4)))
}

@Test("多平台查询共用计时起点，最后一个请求结束后立即清除")
@MainActor func refreshIndicatorLifetime() async throws {
    let config = temporaryStore()
    defer { try? FileManager.default.removeItem(at: config.baseDirectory) }
    let store = AgentBarStore(store: config, autoStart: false)
    let gate = Gate()
    #expect(store.refreshStartedAt == nil)
    let slow = Task { await store.refresh([StubProvider(result: reading("codex"), gate: gate)]) }
    for _ in 0..<100 {
        if await gate.count == 1 { break }
        try await Task.sleep(for: .milliseconds(5))
    }
    let initial = try #require(store.refreshStartedAt)
    await store.refresh([StubProvider(result: reading("antigravity"))])
    #expect(store.refreshStartedAt == initial)
    await gate.finish()
    await slow.value
    #expect(store.refreshStartedAt == nil)
    #expect(!store.isRefreshing)
    await store.refresh([StubProvider(result: reading("codex", status: .error(message: "超时")))])
    #expect(store.refreshStartedAt == nil)
}

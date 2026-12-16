import Foundation

struct ClaudeCodeProvider: QuotaProvider {
    let descriptor = ProviderRegistry.builtInDescriptors[0]

    static func supportsLimits(_ version: String) -> Bool {
        version.compare("2.1.80", options: .numeric) != .orderedAscending
    }

    func fetch(context: ProviderContext) async -> AgentQuotaSnapshot {
        let fm = FileManager.default
        let executable = ShellRunner.findExecutable(named: "claude")
        let installed = executable != nil || fm.fileExists(atPath: fm.homeDirectoryForCurrentUser.appendingPathComponent(".claude").path)
        let source = "Claude Code 状态栏"
        let cache = cachedSnapshot(context, badge: "订阅额度", source: source)
        if let cache, cache.usable(context) { return cache }
        if let cache { await context.interim?(cache) }

        func status(_ badge: String, _ state: ProviderStatus) -> AgentQuotaSnapshot {
            AgentQuotaSnapshot(id: descriptor.id, name: descriptor.name, badge: badge, accentHex: descriptor.accentHex,
                               symbolName: descriptor.symbolName, status: state, windows: [], sourceLabel: source,
                               updatedAt: Date(), isInstalled: installed)
        }
        guard installed else { return cache ?? status("未安装", .unavailable(reason: "未检测到本机 Claude Code")) }
        if let executable, let version = await CLIVersions.shared.version(executable), !Self.supportsLimits(version) {
            let hint = "检测到 Claude Code \(version)。请更新到 2.1.80 或更高版本后再同步订阅额度。"
            if var cache {
                cache.issue = hint
                return cache
            }
            return status("需更新", .needsSetup(hint: hint, action: nil))
        }
        if let cache { return cache }
        guard ClaudeHookInstaller.isInstalled else {
            return status("待开启同步", .needsSetup(hint: "开启 statusLine 后读取额度，不自动发送对话。需要 Claude Code 2.1.80 或更高版本。", action: .installClaudeHook))
        }
        if let payload = context.store.readStandardCache(for: descriptor.id), payload.windows.isEmpty {
            return status("暂无字段", .needsSetup(hint: "已收到状态栏数据，暂未提供额度字段。请核对订阅登录方式及 Claude Code 版本。", action: nil))
        }
        return status("等待同步", .needsSetup(hint: "已开启采集。下次 Claude Code 收到响应后自动同步，手动刷新只会重读本地记录。", action: nil))
    }
}

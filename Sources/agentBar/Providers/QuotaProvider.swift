import Foundation

struct ProviderDescriptor: Identifiable, Equatable {
    let id: String
    let name: String
    let subtitle: String
    let accentHex: String
    let symbolName: String
    let isCustom: Bool
}

struct ProviderContext {
    let config: AppConfig
    let store: ConfigStore
    var previous: AgentQuotaSnapshot? = nil
    var bypassCache = false
    var interim: (@MainActor (AgentQuotaSnapshot) -> Void)? = nil
}

protocol QuotaProvider {
    var descriptor: ProviderDescriptor { get }
    func fetch(context: ProviderContext) async -> AgentQuotaSnapshot
}

enum ProviderRegistry {
    static let builtInDescriptors: [ProviderDescriptor] = [
        ProviderDescriptor(
            id: "claude-code",
            name: "Claude Code",
            subtitle: "5 小时 / 周滚动额度",
            accentHex: "#D97757",
            symbolName: "sparkles",
            isCustom: false
        ),
        ProviderDescriptor(
            id: "codex",
            name: "Codex",
            subtitle: "5 小时 / 周滚动额度",
            accentHex: "#10A37F",
            symbolName: "terminal.fill",
            isCustom: false
        ),
        ProviderDescriptor(
            id: "antigravity",
            name: "Antigravity（反重力）",
            subtitle: "5 小时 / 周模型额度",
            accentHex: "#4285F4",
            symbolName: "atom",
            isCustom: false
        ),
        ProviderDescriptor(
            id: "cursor",
            name: "Cursor",
            subtitle: "团队消费 / 参考预算",
            accentHex: "#38BDF8",
            symbolName: "cursorarrow.rays",
            isCustom: false
        ),
        ProviderDescriptor(
            id: "deepseek",
            name: "DeepSeek",
            subtitle: "官方 API 账户余额",
            accentHex: "#4D6BFE",
            symbolName: "waveform.path.ecg",
            isCustom: false
        ),
        ProviderDescriptor(
            id: "opencode",
            name: "OpenCode",
            subtitle: "本地 CLI / 扩展额度",
            accentHex: "#F472B6",
            symbolName: "chevron.left.forwardslash.chevron.right",
            isCustom: false
        )
    ]

    static func activeProviders(
        config: AppConfig,
        customConfigs: [CustomProviderConfig]
    ) -> [any QuotaProvider] {
        let allBuiltIns: [any QuotaProvider] = [
            ClaudeCodeProvider(),
            CodexProvider(),
            AntigravityProvider(),
            CursorProvider(),
            DeepSeekProvider(),
            OpenCodeProvider()
        ]

        var result: [any QuotaProvider] = allBuiltIns.filter {
            config.isBuiltInEnabled($0.descriptor.id)
        }

        let enabledCustom = customConfigs
            .filter { $0.enabled }
            .map { CustomProvider(config: $0) }
        result.append(contentsOf: enabledCustom)

        if config.enableCustomOrder {
            result.sort { lhs, rhs in
                config.orderIndex(for: lhs.descriptor.id) < config.orderIndex(for: rhs.descriptor.id)
            }
        }

        return result
    }
}

extension QuotaProvider {
    func cachedSnapshot(_ context: ProviderContext, badge: String, source: String = "本地缓存") -> AgentQuotaSnapshot? {
        guard !context.bypassCache, let payload = context.store.readStandardCache(for: descriptor.id) else { return nil }
        let windows = payload.windows.enumerated().compactMap { $0.element.toQuotaWindow(index: $0.offset) }
        guard !windows.isEmpty else { return nil }
        return AgentQuotaSnapshot(id: descriptor.id, name: descriptor.name, badge: payload.subtitle ?? badge,
                                  accentHex: descriptor.accentHex, symbolName: descriptor.symbolName, status: .active,
                                  windows: windows, sourceLabel: source,
                                  updatedAt: payload.updatedAt.map(Date.init(timeIntervalSince1970:)) ?? .distantPast,
                                  isInstalled: true)
    }
}

extension AgentQuotaSnapshot {
    func usable(_ context: ProviderContext) -> Bool {
        let now = Date()
        return !stale(at: now, interval: context.config.refreshIntervalMinutes) && !hasExpiredWindow(at: now)
    }
}

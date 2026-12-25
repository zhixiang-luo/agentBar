import SwiftUI

struct QuotaDetails: View {
    @Environment(\.colorScheme) private var colorScheme
    let snapshot: AgentQuotaSnapshot
    let checkedAt: Date?
    let showUsed: Bool
    let busy: Bool
    var interval = 3
    let refresh: () -> Void

    var body: some View {
        let now = Date()
        let muted = snapshot.requiresLogin || snapshot.stale(at: now, interval: interval)
        let theme = ThemePalette(colorScheme: colorScheme)
        VStack(alignment: .leading, spacing: 9) {
            Text(snapshot.panelName + " · " + snapshot.panelBadge).font(.headline)
            Text(tr(snapshot.sourceLabel)).foregroundStyle(.secondary)
            if snapshot.status == .active {
                Text(tr("采集于 {0}", QuotaTimeFormatter.absolute(snapshot.updatedAt)))
                if snapshot.unverified {
                    Text(tr("本机记录无法核对当前账号，可能包含其他登录账号的数据。")).foregroundStyle(.secondary)
                }
            }
            if let checkedAt { Text(tr("上次检查 {0}", QuotaTimeFormatter.absolute(checkedAt))).foregroundStyle(.secondary) }
            if let reason = snapshot.explanation { Text(tr(reason)).fixedSize(horizontal: false, vertical: true) }
            if !snapshot.windows.isEmpty {
                Divider()
                ForEach(snapshot.windows) { win in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(detailLabel(win)).fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            let isLow = win.health == .critical && !win.isUnlimited
                            Text(win.formattedPrimaryValue(showUsed: showUsed, now: now)).monospacedDigit()
                                .foregroundStyle(muted || win.expired(at: now) ? theme.panelMuted :
                                                 (isLow ? theme.panelWarning : Color.primary))
                                .lineLimit(1).minimumScaleFactor(0.8).layoutPriority(1)
                        }
                        if let end = win.resetsAt {
                            Text(win.expired(at: now) ? tr("已到重置时间，等待新读数") : tr("{0} 重置", QuotaTimeFormatter.absolute(end)))
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            if let until = snapshot.retryAfter, until > Date() {
                Text(tr("{0} 后可再次检查", QuotaTimeFormatter.absolute(until))).foregroundStyle(.secondary)
            } else {
                Button(busy ? tr("正在检查…") : (snapshot.requiresLogin ? tr("重试并恢复自动查询") : tr("仅刷新此平台")), action: refresh)
                    .disabled(busy)
            }
        }
        .font(.system(size: 12)).padding(16).frame(width: 314, alignment: .leading)
    }

    private func detailLabel(_ win: QuotaWindow) -> String {
        guard snapshot.usesBuiltInLabels else { return win.label }
        if let group = win.modelGroup, !win.label.contains(" · ") {
            return tr(group) + " · " + tr(win.label)
        }
        return tr(win.label)
    }
}

extension AgentQuotaSnapshot {
    var usesBuiltInLabels: Bool {
        id.hasPrefix("demo-") || ProviderRegistry.builtInDescriptors.contains { $0.id == id }
    }

    var panelName: String { usesBuiltInLabels ? tr(name) : name }
    var panelBadge: String { usesBuiltInLabels || status != .active ? tr(badge) : badge }

    var explanation: String? {
        switch status {
        case .active: return issue
        case .error(let message): return message
        case .needsSetup(let hint, _): return hint
        case .unavailable(let reason): return reason
        }
    }
}

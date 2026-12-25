import SwiftUI

struct QuotaDetails: View {
    let snapshot: AgentQuotaSnapshot
    let checkedAt: Date?
    let showUsed: Bool
    let busy: Bool
    let refresh: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            Text(snapshot.name + " · " + snapshot.badge).font(.headline)
            Text(snapshot.sourceLabel).foregroundStyle(.secondary)
            if snapshot.status == .active {
                Text("采集于 " + QuotaTimeFormatter.absolute(snapshot.updatedAt))
                if snapshot.unverified {
                    Text("本机记录无法核对当前账号，可能包含其他登录账号的数据。").foregroundStyle(.secondary)
                }
            }
            if let checkedAt { Text("上次检查 " + QuotaTimeFormatter.absolute(checkedAt)).foregroundStyle(.secondary) }
            if let reason = snapshot.explanation { Text(reason).fixedSize(horizontal: false, vertical: true) }
            if !snapshot.windows.isEmpty {
                Divider()
                ForEach(snapshot.windows) { win in
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(detailLabel(win))
                            Spacer()
                            Text(win.formattedPrimaryValue(showUsed: showUsed)).monospacedDigit()
                        }
                        if let end = win.resetsAt {
                            Text(win.expired() ? "已到重置时间，等待新读数" : QuotaTimeFormatter.absolute(end) + " 重置")
                                .font(.caption).foregroundStyle(.secondary)
                        }
                    }
                }
            }
            if let until = snapshot.retryAfter, until > Date() {
                Text(QuotaTimeFormatter.absolute(until) + " 后可再次检查").foregroundStyle(.secondary)
            } else {
                Button(busy ? "正在检查…" : (snapshot.requiresLogin ? "重试并恢复自动查询" : "仅刷新此平台"), action: refresh).disabled(busy)
            }
        }
        .font(.system(size: 12)).padding(16).frame(width: 314, alignment: .leading)
    }

    private func detailLabel(_ win: QuotaWindow) -> String {
        if win.id.hasPrefix("agy-main-"), !win.label.contains(" · "), snapshot.windows.count > snapshot.panelWindows.count {
            return "Gemini · " + win.label
        }
        return win.label
    }
}

extension AgentQuotaSnapshot {
    var explanation: String? {
        switch status {
        case .active: return issue
        case .error(let message): return message
        case .needsSetup(let hint, _): return hint
        case .unavailable(let reason): return reason
        }
    }
}

import Foundation

/// Pair adjacent periods only. A single window, a balance, or an unrelated model gets its own line.
struct PanelRow: Identifiable {
    let first: QuotaWindow
    let second: QuotaWindow?
    var id: String { first.id }

    static func rows(_ windows: [QuotaWindow], layout: PanelLayout) -> [PanelRow] {
        var rows: [PanelRow] = []
        var index = 0
        while index < windows.count {
            let first = windows[index]
            index += 1
            var second: QuotaWindow?
            if layout == .dualColumn, index < windows.count, canPair(first, windows[index]) {
                second = windows[index]
                index += 1
            }
            rows.append(PanelRow(first: first, second: second))
        }
        return rows
    }

    private static func canPair(_ lhs: QuotaWindow, _ rhs: QuotaWindow) -> Bool {
        guard case .percentage = lhs.kind, case .percentage = rhs.kind,
              !lhs.isUnlimited, !rhs.isUnlimited, lhs.modelGroup == rhs.modelGroup,
              lhs.detail?.isEmpty != false, rhs.detail?.isEmpty != false else { return false }
        let a = lhs.label.components(separatedBy: " · ")
        let b = rhs.label.components(separatedBy: " · ")
        return a.dropLast() == b.dropLast() && a.last != b.last
    }
}

extension AgentQuotaSnapshot {
    var panelProviderID: String {
        id.hasPrefix("demo-") ? String(id.dropFirst(5)) : id
    }

    var shortPanelName: String {
        panelProviderID == "antigravity" ? tr("反重力") : panelName
    }

    var panelSummary: String {
        if id == "antigravity" {
            let main = panelWindows
            if let group = main.first?.modelGroup, main.allSatisfy({ $0.modelGroup == group }) {
                return tr(group)
            }
            if windows.count > main.count { return tr("更多模型") }
        }
        if usesBuiltInLabels, badge == "订阅额度" { return tr("订阅") }
        return panelBadge
    }

    // This is an in-panel hint only. Notification candidates and refresh scheduling
    // remain based on the main windows, even for a third-party group with a reset time.
    func supplementalWarning(at now: Date, interval: Int) -> QuotaWindow? {
        guard status == .active, !requiresLogin, !stale(at: now, interval: interval) else { return nil }
        let visible = panelWindows
        guard visible.count < windows.count else { return nil }
        let shown = Set(visible.map(\.id))
        return windows.filter { window in
            guard !shown.contains(window.id), !window.expired(at: now), !window.isUnlimited,
                  case .percentage(let used) = window.kind else { return false }
            return (80...100).contains(used)
        }.min { $0.remainingRatio < $1.remainingRatio }
    }
}

extension QuotaWindow {
    func panelLabel(translate: Bool) -> String {
        guard translate else { return label }
        let parts = label.components(separatedBy: " · ")
        let prefix = parts.dropLast().map { tr($0) }
        let suffix: String
        switch parts.last {
        case "5 小时额度":
            suffix = tr("5 小时")
        case "周额度":
            switch AppLanguage.current {
            case .simplifiedChinese, .traditionalChinese: suffix = tr("周额度")
            default: suffix = tr("每周")
            }
        default:
            suffix = tr(parts.last ?? label)
        }
        return (prefix + [suffix]).joined(separator: " · ")
    }

    func warningText(at now: Date) -> (name: String, value: String)? {
        guard let number = percentageDigits(showUsed: false, now: now) else { return nil }
        let parts = panelLabel(translate: true).components(separatedBy: " · ")
        guard parts.count > 1, let period = parts.last else {
            return (tr(label), tr("剩余 {0}%", number))
        }
        return (parts.dropLast().joined(separator: " · "), tr("{0}仅剩 {1}%", period, number))
    }
}

extension QuotaTimeFormatter {
    static func panelCountdown(until end: Date?, now: Date) -> String? {
        guard let end, end > now else { return nil }
        let seconds = end.timeIntervalSince(now)
        guard seconds.isFinite, seconds < Double(Int.max) else { return nil }
        guard seconds > 60 else { return tr("即将重置") }
        let minutes = Int(seconds / 60)
        let hours = minutes / 60
        let days = hours / 24
        let duration: String
        if days > 0 {
            duration = hours % 24 == 0 ? tr("{0} 天", days) : tr("{0} 天 {1} 小时", days, hours % 24)
        } else if hours > 0 {
            duration = minutes % 60 == 0 ? tr("{0} 小时", hours) : tr("{0} 小时 {1} 分", hours, minutes % 60)
        } else {
            duration = tr("{0} 分钟", minutes)
        }
        return tr("{0}后重置", duration)
    }
}

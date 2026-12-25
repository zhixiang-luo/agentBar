import SwiftUI

struct PanelReadingsView: View {
    let snapshot: AgentQuotaSnapshot
    let layout: PanelLayout
    let theme: ThemePalette
    let showUsed: Bool
    let muted: Bool
    let now: Date

    var body: some View {
        VStack(spacing: layout == .compactList ? 0 : 11) {
            ForEach(PanelRow.rows(snapshot.panelWindows, layout: layout)) { row in
                if let second = row.second {
                    let parts = row.first.panelLabel(translate: snapshot.usesBuiltInLabels).components(separatedBy: " · ")
                    VStack(alignment: .leading, spacing: 4) {
                        if parts.count > 1 {
                            Text(parts.dropLast().joined(separator: " · "))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        // A shared model name stays above the two periods. Very long
                        // period labels get full-width rows instead of narrow columns.
                        ViewThatFits(in: .horizontal) {
                            HStack(alignment: .top, spacing: 22) {
                                reading(row.first, paired: true, singleLine: true)
                                reading(second, paired: true, singleLine: true)
                            }
                            VStack(spacing: 11) {
                                reading(row.first, paired: true)
                                reading(second, paired: true)
                            }
                        }
                    }
                } else {
                    reading(row.first)
                }
            }
        }
    }

    private func reading(_ window: QuotaWindow, paired: Bool = false, singleLine: Bool = false) -> some View {
        PanelReading(window: window, theme: theme, tint: theme.panelAccent(for: snapshot),
                     compact: layout == .compactList, showUsed: showUsed, muted: muted,
                     translate: snapshot.usesBuiltInLabels, now: now, paired: paired, singleLine: singleLine)
    }
}

private struct PanelReading: View {
    let window: QuotaWindow
    let theme: ThemePalette
    let tint: Color
    let compact: Bool
    let showUsed: Bool
    let muted: Bool
    let translate: Bool
    let now: Date
    let paired: Bool
    let singleLine: Bool

    private var expired: Bool { window.expired(at: now) }
    private var isLow: Bool { window.health == .critical && !window.isUnlimited }
    private var accent: Color {
        if muted || expired { return theme.panelMuted }
        return isLow ? theme.panelWarning : tint
    }
    private var label: String { window.panelLabel(translate: translate) }
    private var fullValue: String { window.formattedPrimaryValue(showUsed: showUsed, now: now) }
    private var countdown: String? {
        guard !window.isUnlimited else { return nil }
        return QuotaTimeFormatter.panelCountdown(until: window.resetsAt, now: now)
    }
    private var additionalInfo: String? {
        guard let detail = window.detail, !detail.isEmpty else { return nil }
        return translate ? tr(detail) : detail
    }
    private var resetHelp: String {
        if expired { return tr("已到重置时间，等待新数据") }
        guard let end = window.resetsAt else { return "" }
        return tr("{0} 重置", QuotaTimeFormatter.absolute(end))
    }

    var body: some View {
        Group {
            if compact {
                // Long model names, balances and verbose translations can use a second line.
                ViewThatFits(in: .horizontal) {
                    compactLine
                    stacked.padding(.vertical, 4)
                }
            } else {
                stacked
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel([label, fullValue, countdown, additionalInfo].compactMap { $0 }.joined(separator: ", "))
        .help([label, fullValue, resetHelp].filter { !$0.isEmpty }.joined(separator: " · "))
    }

    private var period: some View {
        let title = paired ? label.components(separatedBy: " · ").last ?? label : label
        return Text(title).font(.system(size: 11.5, weight: .medium)).foregroundStyle(theme.textSecondary)
    }

    private var compactLine: some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                period.frame(minWidth: 42, alignment: .leading).fixedSize()
                if !window.isUnlimited { bar.frame(minWidth: 48, idealWidth: 48) }
                else { Spacer(minLength: 4) }
                value.frame(minWidth: 43, alignment: .trailing).fixedSize()
                if let countdown {
                    note(countdown).frame(minWidth: 97, alignment: .trailing).fixedSize()
                }
            }
            .frame(minHeight: 25)
            if let additionalInfo {
                note(additionalInfo).fixedSize(horizontal: false, vertical: true).padding(.bottom, 4)
            }
        }
    }

    private var stacked: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 3) {
                value.layoutPriority(1)
                Spacer(minLength: 1)
                period.multilineTextAlignment(.trailing).fixedSize(horizontal: singleLine, vertical: true)
            }
            .frame(minHeight: singleLine ? 30 : nil, alignment: .bottom)
            if !window.isUnlimited {
                bar.padding(.top, 5)
            }
            let meta = [countdown, additionalInfo].compactMap { $0 }.joined(separator: " · ")
            if !meta.isEmpty {
                note(meta).minimumScaleFactor(0.87)
                    .fixedSize(horizontal: false, vertical: true).padding(.top, 7)
            }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.system(size: compact ? 10.5 : 11)).monospacedDigit().foregroundStyle(theme.panelMuted)
    }

    private var value: some View {
        Group {
            if let digits = window.percentageDigits(showUsed: showUsed, now: now) {
                HStack(alignment: .firstTextBaseline, spacing: 0.5) {
                    Text(digits).font(.system(size: compact ? 15.5 : 26, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text("%").font(.system(size: compact ? 12 : 18, weight: .medium, design: .rounded))
                }
            } else {
                Text(fullValue).font(.system(size: compact || expired ? 12 : 16, weight: .semibold)).monospacedDigit()
            }
        }
        .foregroundStyle(muted || expired || isLow ? accent : theme.textPrimary)
        .lineLimit(1).minimumScaleFactor(0.78)
    }

    private var bar: some View {
        GeometryReader { geometry in
            let progress = expired ? 0 : window.barProgress(showUsed: showUsed)
            let fill = progress.isFinite ? min(max(progress, 0), 1) : 0
            ZStack(alignment: .leading) {
                Capsule().fill(accent.opacity(theme.isDark ? 0.16 : 0.13))
                if fill > 0 {
                    Capsule().fill(accent)
                        .frame(width: min(geometry.size.width, max(2, geometry.size.width * fill)))
                }
            }
        }
        .frame(height: 5)
    }
}

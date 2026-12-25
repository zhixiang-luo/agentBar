import AppKit
import SwiftUI

private final class PanelClock: ObservableObject {
    @Published var now = Date()
}

private final class DetailPresentation: ObservableObject {
    @Published var visible = false
}

// The plain style dims a disabled button for even the briefest cache read.
private struct RefreshButtonStyle: ButtonStyle {
    let allHidden: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label.opacity(allHidden ? 0.5 : (configuration.isPressed ? 0.65 : 1))
    }
}

struct RefreshGlyph: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let startedAt: Date?

    static func degrees(elapsed: TimeInterval) -> Double {
        // Ignore quick cache checks and avoid a reverse animation when the last task ends.
        let turns = max(0, elapsed - 0.2) / 1.1
        return turns.truncatingRemainder(dividingBy: 1) * 360
    }

    private var arrow: some View {
        Image(systemName: "arrow.clockwise")
            .font(.system(size: 13, weight: .medium))
            .frame(width: 28, height: 28)
            .contentShape(Rectangle())
    }

    var body: some View {
        Group {
            if let startedAt, !reduceMotion {
                TimelineView(.animation(minimumInterval: 1.0 / 30)) { frame in
                    let elapsed = frame.date.timeIntervalSince(startedAt)
                    arrow.rotationEffect(.degrees(Self.degrees(elapsed: elapsed)), anchor: .center)
                }
            } else {
                arrow
            }
        }
        .transaction { $0.animation = nil }
    }
}

struct MenuBarPopoverView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var store: AgentBarStore
    @StateObject private var clock = PanelClock()

    private var theme: ThemePalette {
        ThemePalette(colorScheme: colorScheme, appearanceMode: store.config.appearanceMode)
    }

    // Limit height, not platform count. The compact layout fits more readings.
    private let maxBodyHeight: CGFloat = 520
    private let headerHeight: CGFloat = 49
    private let footerHeight: CGFloat = 38
    private var chromeHeight: CGFloat { headerHeight + footerHeight }

    private var clampedBodyHeight: CGFloat {
        let raw = max(store.measuredBodyHeight, 60)
        return min(raw, maxBodyHeight)
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar

            // 始终保持单一 ScrollView 视图树 + 实时测量真实内容高度，
            // 配合顶部锚定的窗口尺寸更新，展开与收起绝不出现上方透明空白
            ScrollView(.vertical, showsIndicators: store.measuredBodyHeight > maxBodyHeight) {
                popoverContent
                    .background(
                        GeometryReader { proxy in
                            Color.clear.preference(
                                key: ContentHeightPreferenceKey.self,
                                value: proxy.size.height
                            )
                        }
                    )
            }
            .frame(height: clampedBodyHeight)
            .onPreferenceChange(ContentHeightPreferenceKey.self) { height in
                if height > 20, abs(height - store.measuredBodyHeight) > 1 {
                    store.measuredBodyHeight = height
                }
            }

            footerBar
        }
        .frame(width: 332, height: clampedBodyHeight + chromeHeight, alignment: .top)
        .background(
            ZStack {
                VisualEffectBackground(
                    material: .popover,
                    blendingMode: .behindWindow,
                    appearanceMode: store.config.appearanceMode,
                    targetWindowHeight: clampedBodyHeight + chromeHeight
                )
                theme.canvasTint
            }
            .ignoresSafeArea()
        )
        .onReceive(Timer.publish(every: 30, on: .main, in: .common).autoconnect()) { clock.now = $0 }
        .onAppear {
            clock.now = Date()
            if store.autoStart { store.refreshIfStale(maxAgeSeconds: 20) }
        }
    }

    private var popoverContent: some View {
        VStack(spacing: 9) {
            if let banner = store.statusBannerMessage {
                statusBanner(banner)
            }

            if store.isPreviewingDemo {
                demoPreviewBanner
            }

            if store.activeSnapshots.isEmpty {
                if store.isRefreshing {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text(tr("正在检查已启用的平台…")).font(.callout)
                    }.frame(maxWidth: .infinity, minHeight: 90)
                } else if store.allHidden {
                    VStack(spacing: 10) {
                        Text(tr("已隐藏所有平台")).font(.headline)
                        Button(tr("选择显示的平台")) { handleSetupAction(.openSettings(.providers)) }
                    }.frame(maxWidth: .infinity, minHeight: 90)
                } else if store.setupSnapshots.isEmpty {
                    quickOnboardingCard
                } else {
                    cards(store.setupSnapshots)
                }
            } else {
                cards(store.activeSnapshots)
                if !store.setupSnapshots.isEmpty {
                    setupDrawerToggle
                    if store.isSetupDrawerExpanded {
                        cards(store.setupSnapshots)
                    }
                }
            }
        }
        .padding(.horizontal, 10)
    }

    @ViewBuilder
    private func cards(_ snapshots: [AgentQuotaSnapshot]) -> some View {
        switch store.config.panelLayout {
        case .dualColumn:
            ForEach(snapshots) { card($0) }
        case .compactList:
            VStack(spacing: 0) {
                ForEach(snapshots) { snapshot in
                    if snapshot.id != snapshots.first?.id {
                        HairlineDivider(color: theme.divider).padding(.horizontal, 14)
                    }
                    card(snapshot)
                }
            }
            .background(PanelSurface(theme: theme))
        }
    }

    private func card(_ snapshot: AgentQuotaSnapshot) -> some View {
        AgentQuotaCardView(snapshot: snapshot, showUsed: store.config.showUsedInsteadOfRemaining,
                           theme: theme, onAction: handleSetupAction, layout: store.config.panelLayout,
                           now: max(clock.now, Date()), interval: store.config.refreshIntervalMinutes,
                           busy: store.refreshingIDs.contains(snapshot.id), checkedAt: store.checkedAt[snapshot.id],
                           refresh: { Task { await store.refreshOne(snapshot.id) } })
    }

    private var setupDrawerToggle: some View {
        Button {
            store.isSetupDrawerExpanded.toggle()
        } label: {
            HStack(spacing: 6) {
                Image(systemName: store.isSetupDrawerExpanded ? "chevron.down" : "chevron.right")
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(theme.textMuted)
                Text(tr("其他待接入平台（{0}）", store.setupSnapshots.count))
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(theme.textMuted)
                Spacer()
                Text(store.isSetupDrawerExpanded ? tr("收起") : tr("展开")).fixedSize()
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(theme.actionBlue)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(theme.card)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(theme.border, lineWidth: 0.5)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .shadow(color: theme.cardShadowColor, radius: 2, x: 0, y: 1)
        }
        .buttonStyle(.plain)
    }

    // MARK: - 面板操作

    private var headerBar: some View {
        HStack(spacing: 0) {
            MinimalGaugeIcon(size: 18, lineWidth: 2.05)
                .foregroundStyle(theme.textPrimary)
                .accessibilityHidden(true)
            Menu("agentBar") {
                Button(tr("打开设置")) { openSettings() }
                Divider()
                Button(tr("退出")) { NSApp.terminate(nil) }
                    .keyboardShortcut("q", modifiers: .command)
            }
            .font(.system(size: 14.5, weight: .semibold))
            .foregroundStyle(theme.textPrimary)
            .menuStyle(.borderlessButton)
            .fixedSize()
            .padding(.leading, 4)
            .help("agentBar · " + tr("打开设置") + " / " + tr("退出"))

            Spacer(minLength: 5)
            displayModeSelector
            HStack(spacing: 2) {
                Button {
                    Task { await store.refreshAll() }
                } label: {
                    RefreshGlyph(startedAt: store.refreshStartedAt)
                }
                .buttonStyle(RefreshButtonStyle(allHidden: store.allHidden))
                .disabled(store.isRefreshing || store.allHidden)
                .accessibilityLabel(refreshHelp)
                .keyboardShortcut("r", modifiers: .command)
                .help(refreshHelp)

                Button(action: openSettings) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 14, weight: .medium))
                        .frame(width: 28, height: 28)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("打开设置"))
                .keyboardShortcut(",", modifiers: .command)
                .help(tr("打开设置"))
            }
            .foregroundStyle(theme.textSecondary)
            .padding(.leading, 9)
        }
        .padding(.leading, 15)
        .padding(.trailing, 12)
        .frame(height: headerHeight)
    }

    private func openSettings() {
        SettingsWindowController.shared.open(store: store, initialTab: .providers)
    }

    private var displayModeSelector: some View {
        HStack(spacing: 0) {
            ForEach([false, true], id: \.self) { used in
                let selected = store.config.showUsedInsteadOfRemaining == used
                Button {
                    if store.config.showUsedInsteadOfRemaining != used { store.toggleDisplayMode() }
                } label: {
                    Text(used ? tr("已用") : tr("剩余"))
                        .lineLimit(1).minimumScaleFactor(0.84)
                        .font(.system(size: 11.5, weight: selected ? .medium : .regular))
                        .foregroundStyle(selected ? theme.textPrimary : theme.textSecondary)
                        .padding(.horizontal, 7)
                        .frame(minWidth: 41, minHeight: 21)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: 6, style: .continuous)
                                    .fill(theme.panelSelection)
                                    .shadow(color: .black.opacity(0.11), radius: 1.5, y: 0.5)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? .isSelected : [])
            }
        }
        .padding(2)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(theme.panelSegment))
        .help(tr("点击切换「剩余百分比」或「已用百分比」"))
    }

    private var refreshHelp: String {
        store.snapshots.contains(where: \.requiresLogin) ? tr("刷新未暂停的平台，登录后请在反重力卡片重试") : tr("刷新全部额度")
    }

    // MARK: - 提示条与示例预览条

    private func statusBanner(_ message: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: store.bannerFailed ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
                .font(.system(size: 12))
                .foregroundStyle(store.bannerFailed ? theme.errorText : theme.healthText(for: .good))
                .padding(.top, 1)
            Text(tr(message))
                .font(.system(size: 11.5))
                .foregroundStyle(theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 4)
            Button {
                store.statusBannerMessage = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(theme.textMuted)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(tr("关闭提示"))
        }
        .padding(10)
        .background(store.bannerFailed ? theme.errorText.opacity(0.08) : theme.bannerBackground)
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(store.bannerFailed ? theme.errorText.opacity(0.25) : theme.bannerBorder, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    private var demoPreviewBanner: some View {
        HStack(spacing: 6) {
            Image(systemName: "eye")
                .font(.system(size: 11))
                .foregroundStyle(theme.actionBlue)
            Text(tr("示例效果预览（非真实账户额度）")).fixedSize(horizontal: false, vertical: true)
                .font(.system(size: 11))
                .foregroundStyle(theme.textSecondary)
            Spacer()
            Button(tr("退出预览")) {
                store.isPreviewingDemo = false
            }
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(theme.actionBlue)
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7.5)
        .background(theme.card)
        .overlay(
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .stroke(theme.actionBlue.opacity(0.28), lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
    }

    // MARK: - 零懵逼新手快速接入卡片

    private var quickOnboardingCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            VStack(alignment: .leading, spacing: 2.5) {
                Text(tr("快速接入你的 AI 平台"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                Text(tr("尚未检测到额度，选择一个平台开始接入"))
                    .font(.system(size: 11))
                    .foregroundStyle(theme.textMuted)
            }

            HairlineDivider(color: theme.divider)

            VStack(spacing: 9) {
                onboardingRow(
                    title: "Codex / Claude Code",
                    subtitle: "自动读取本机登录态或一键开启钩子",
                    buttonTitle: "去开启",
                    accent: Color(hex: "#10A37F")
                ) {
                    SettingsWindowController.shared.open(store: store, initialTab: .providers)
                }

                onboardingRow(
                    title: "Antigravity（反重力）",
                    subtitle: "安装官方 agy CLI 自动同步",
                    buttonTitle: "复制命令",
                    accent: Color(hex: "#3B82F6")
                ) {
                    handleSetupAction(.copyCommand(title: "复制命令", command: "brew install --cask antigravity-cli"))
                }

                onboardingRow(
                    title: "DeepSeek / Cursor",
                    subtitle: "填入 API Key 即看实时余额与预算",
                    buttonTitle: "填密钥",
                    accent: Color(hex: "#4D6BFE")
                ) {
                    SettingsWindowController.shared.open(store: store, initialTab: .credentials)
                }

                onboardingRow(
                    title: "硅基流动 / Kimi / OpenCode / 其他",
                    subtitle: "支持一键模板与命令/接口扩展",
                    buttonTitle: "+ 导入",
                    accent: Color(hex: "#EC4899")
                ) {
                    SettingsWindowController.shared.open(store: store, initialTab: .extensions)
                }
            }

            HStack {
                Button(tr("先看一眼额度卡片效果")) {
                    store.isPreviewingDemo = true
                }
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(theme.actionBlue)
                .buttonStyle(.plain)
                Spacer()
            }
            .padding(.top, 1)
        }
        .padding(13)
        .background(theme.card)
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .stroke(theme.border, lineWidth: 0.5)
        )
        .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        .shadow(color: theme.cardShadowColor, radius: 4, x: 0, y: 1.5)
    }

    private func onboardingRow(
        title: String,
        subtitle: String,
        buttonTitle: String,
        accent: Color,
        action: @escaping () -> Void
    ) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1.5) {
                Text(tr(title))
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                Text(tr(subtitle)).fixedSize(horizontal: false, vertical: true)
                    .font(.system(size: 10.5))
                    .foregroundStyle(theme.textMuted)
            }
            Spacer()
            Button(tr(buttonTitle), action: action).fixedSize()
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(accent)
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(accent.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .buttonStyle(.plain)
        }
    }

    // MARK: - 极简底栏

    private var footerBar: some View {
        let status = store.header(at: max(clock.now, Date()))
        return HStack(spacing: 5) {
            Image(systemName: "clock").font(.system(size: 10.5)).accessibilityHidden(true)
            Text(status).font(.system(size: 11.5)).lineLimit(1).minimumScaleFactor(0.84).help(status)
            Spacer(minLength: 3)
            Button {
                SettingsWindowController.shared.open(store: store, initialTab: .extensions)
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "plus").font(.system(size: 10, weight: .semibold))
                    Text(tr("添加平台")).font(.system(size: 11.5, weight: .medium))
                }
                .frame(minHeight: 26)
                .contentShape(Rectangle())
            }
            .fixedSize()
            .buttonStyle(.plain)
        }
        .foregroundStyle(theme.textSecondary)
        .padding(.horizontal, 18)
        .frame(height: footerHeight)
    }

    private func handleSetupAction(_ action: SetupAction) {
        switch action {
        case .installClaudeHook:
            store.installClaudeHook()
        case .copyCommand(_, let command):
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(command, forType: .string)
            store.bannerFailed = false
            store.statusBannerMessage = "命令已复制。在终端运行后，回到平台卡片重试。"
        case .openSettings(let tab):
            SettingsWindowController.shared.open(store: store, initialTab: tab)
        }
    }
}

// MARK: - macOS 原生简约额度卡片

struct AgentQuotaCardView: View {
    let snapshot: AgentQuotaSnapshot
    let showUsed: Bool
    let theme: ThemePalette
    let onAction: (SetupAction) -> Void
    var layout: PanelLayout = .dualColumn
    var now = Date()
    var interval = 3
    var busy = false
    var checkedAt: Date?
    var refresh: () -> Void = {}
    @StateObject private var detail = DetailPresentation()

    private var badge: String {
        if snapshot.requiresLogin { return busy ? tr("正在检查…") : tr("已暂停") }
        if busy && snapshot.status != .active { return tr("正在检查…") }
        guard snapshot.status == .active else { return snapshot.panelBadge }
        let age = QuotaTimeFormatter.age(snapshot.updatedAt, now: now)
        if busy { return tr("刷新中 · {0}", age) }
        if snapshot.unverified { return tr("本机记录 · {0}", age) }
        if snapshot.stale(at: now, interval: interval) { return tr("上次 · {0}", age) }
        return snapshot.panelSummary
    }

    private var title: some View {
        Button { detail.visible.toggle() } label: {
            HStack(spacing: 7) {
                ProviderMark(snapshot: snapshot, theme: theme)
                Text(snapshot.shortPanelName)
                    .font(.system(size: 14, weight: .semibold))
                    .tracking(-0.15)
                    .foregroundStyle(theme.textPrimary)
                    .lineLimit(1).minimumScaleFactor(0.85)
                Spacer(minLength: 3)
                Text(badge)
                    .lineLimit(1).minimumScaleFactor(0.84)
                    .font(.system(size: 11.5))
                    .foregroundStyle(theme.panelMuted)
                    .frame(maxWidth: 150, alignment: .trailing)
                    .help(badge)
                chevron
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(tr("查看额度来源与同步状态"))
        .help([snapshot.panelName, tr(snapshot.sourceLabel), QuotaTimeFormatter.absolute(snapshot.updatedAt),
               snapshot.explanation.map { tr($0) }].compactMap { $0 }.joined(separator: " · "))
        .popover(isPresented: $detail.visible) {
            QuotaDetails(snapshot: snapshot, checkedAt: checkedAt, showUsed: showUsed, busy: busy,
                         interval: interval, refresh: refresh)
        }
    }

    private var chevron: some View {
        Image(systemName: "chevron.right")
            .font(.system(size: 9.5, weight: .semibold))
            .foregroundStyle(theme.panelChevron)
            .accessibilityHidden(true)
    }

    @ViewBuilder private var supplementalHint: some View {
        if let low = snapshot.supplementalWarning(at: now, interval: interval),
           let warning = low.warningText(at: now) {
            if layout == .dualColumn { HairlineDivider(color: theme.divider).padding(.top, 12) }
            Button { detail.visible = true } label: {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.system(size: 12)).foregroundStyle(theme.panelWarning)
                        .accessibilityHidden(true)
                    Text(warning.name).font(.system(size: 12, weight: .medium))
                        .foregroundStyle(theme.textSecondary)
                        .lineLimit(1).minimumScaleFactor(0.85)
                    Spacer(minLength: 1)
                    Text(warning.value).font(.system(size: 11.5, weight: .medium))
                        .monospacedDigit().foregroundStyle(theme.panelWarning)
                        .fixedSize(horizontal: false, vertical: true).multilineTextAlignment(.trailing)
                        .layoutPriority(1)
                    chevron
                }
                .padding(.top, 9)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(tr("查看额度来源与同步状态"))
            .help(warning.name + " · " + warning.value)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            title
            switch snapshot.status {
            case .active:
                VStack(spacing: 0) {
                    PanelReadingsView(snapshot: snapshot, layout: layout, theme: theme,
                                      showUsed: showUsed, muted: snapshot.requiresLogin || snapshot.stale(at: now, interval: interval), now: now)
                    supplementalHint
                }
                if let issue = snapshot.issue {
                    if snapshot.requiresLogin {
                        Text(tr("上次读数 · {0}", QuotaTimeFormatter.age(snapshot.updatedAt, now: now)))
                            .font(.system(size: 11)).foregroundStyle(theme.textMuted)
                    }
                    recovery(issue, hasReading: true)
                }

            case .needsSetup(let hint, let action):
                VStack(alignment: .leading, spacing: 8) {
                    Text(tr(hint))
                        .font(.system(size: 11.5))
                        .foregroundStyle(theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    if let action {
                        Button {
                            onAction(action)
                        } label: {
                            Text(actionTitle(for: action))
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(snapshot.accentColor)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4.5)
                                .background(snapshot.accentColor.opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

            case .unavailable(let reason):
                Text(tr(reason))
                    .font(.system(size: 11.5))
                    .foregroundStyle(theme.textMuted)

            case .error(let message):
                recovery(message, hasReading: false)
            }
        }
        .padding(.vertical, 13)
        .padding(.horizontal, layout == .compactList ? 14 : 15)
        .background {
            if layout == .dualColumn {
                PanelSurface(theme: theme, hasError: hasError)
            }
        }
    }

    private func recovery(_ message: String, hasReading: Bool) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(tr(message))
                .font(.system(size: 11.5))
                .foregroundStyle(hasReading || snapshot.requiresLogin ? theme.textSecondary : theme.errorText)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 12) {
                if let action = snapshot.recoveryAction {
                    Button(actionTitle(for: action)) { onAction(action) }
                }
                if let until = snapshot.retryAfter, until > now {
                    Text(tr("{0} 分钟后可重试", Int(ceil(until.timeIntervalSince(now) / 60)))).foregroundStyle(theme.textMuted)
                } else {
                    Button(busy ? tr("正在检查…") : tr("重试"), action: refresh).fixedSize()
                        .disabled(busy)
                        .accessibilityLabel(tr("重试查询{0}", snapshot.panelName))
                }
            }
            .buttonStyle(.link)
            .font(.system(size: 11.5, weight: .medium))
        }
    }

    private var hasError: Bool {
        if case .error = snapshot.status { return true }
        return false
    }

    private func actionTitle(for action: SetupAction) -> String {
        switch action {
        case .installClaudeHook:
            return tr("一键开启实时额度同步")
        case .copyCommand(let title, _):
            return tr(title)
        case .openSettings(.credentials):
            return tr("密钥与代理")
        case .openSettings:
            return tr("前往设置配置")
        }
    }
}

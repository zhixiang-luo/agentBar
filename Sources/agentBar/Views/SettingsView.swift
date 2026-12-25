import AppKit
import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class SettingsViewModel: ObservableObject {
    let usage: TokenUsageViewModel
    @Published var credentialDraft = AppConfig.default
    @Published var detailID: String?
    @Published var deletionTarget: (id: String, name: String)?
    @Published var selectedTab: SettingsTab
    @Published var editorViewModel: CustomEditorViewModel?
    @Published var isPresentingEditor: Bool = false
    @Published var deepseekTestMessage: String?
    @Published var deepseekTestIsSuccess: Bool = false
    @Published var isTestingDeepSeek: Bool = false
    @Published var draggingProviderID: String?

    init(selectedTab: SettingsTab = .providers, scanner: TokenUsageScanner = TokenUsageScanner()) {
        self.usage = TokenUsageViewModel(scanner: scanner)
        self.selectedTab = selectedTab
    }

    func startEditing(_ config: CustomProviderConfig, docHint: String? = nil) {
        editorViewModel = CustomEditorViewModel(draft: config, docHint: docHint)
        isPresentingEditor = true
    }

    func closeEditor() {
        isPresentingEditor = false
        editorViewModel = nil
    }
}

@MainActor
final class CustomEditorViewModel: ObservableObject {
    private(set) var draftRevision = 0
    @Published var draft: CustomProviderConfig {
        didSet {
            guard draft != oldValue else { return }
            draftRevision += 1
            testStatus = nil
        }
    }
    @Published var docHint: String?
    @Published var testStatus: String?
    @Published var testSucceeded = false
    @Published var isTesting: Bool = false

    init(draft: CustomProviderConfig, docHint: String? = nil) {
        self.draft = draft
        self.docHint = docHint
    }
}

struct SettingsView: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var store: AgentBarStore
    @ObservedObject var viewModel: SettingsViewModel

    private var theme: ThemePalette {
        ThemePalette(colorScheme: colorScheme, appearanceMode: store.config.appearanceMode)
    }

    var body: some View {
        VStack(spacing: 0) {
            // 原生苹果风顶部居中分段导航栏
            HStack {
                Spacer()
                HStack(spacing: 3) {
                    ForEach(SettingsTab.allCases) { tab in
                        let isSelected = (viewModel.selectedTab == tab)
                        Button {
                            viewModel.selectedTab = tab
                        } label: {
                            Text(tab.title)
                                .lineLimit(1)
                                .minimumScaleFactor(0.85)
                                .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                                .foregroundStyle(isSelected ? theme.textPrimary : theme.textSecondary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5.5)
                                .background(
                                    RoundedRectangle(cornerRadius: 6.5, style: .continuous)
                                        .fill(isSelected ? theme.card : Color.clear)
                                        .shadow(color: isSelected ? theme.cardShadowColor : .clear, radius: 2, x: 0, y: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(isSelected ? .isSelected : [])
                    }
                }
                .padding(3)
                .background(theme.cardElevated)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 12)

            HairlineDivider(color: theme.divider)

            ScrollView(.vertical, showsIndicators: true) {
                VStack(alignment: .leading, spacing: 18) {
                    switch viewModel.selectedTab {
                    case .providers:
                        providersTab
                    case .usage:
                        TokenUsageView(model: viewModel.usage, theme: theme, enabled: store.config.tokenUsageEnabled) {
                            store.config.tokenUsageEnabled = true
                            store.saveConfig()
                        }
                    case .credentials:
                        credentialsTab
                    case .extensions:
                        extensionsTab
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, viewModel.selectedTab == .credentials ? 12 : 20)
            }

            .id(viewModel.selectedTab)
            .onChange(of: viewModel.credentialDraft) { _, _ in viewModel.deepseekTestMessage = nil }
            if viewModel.selectedTab == .credentials {
                HairlineDivider(color: theme.divider)
                HStack {
                    Text(tr("仅保存到本机，显示哪些平台可在「平台管理」勾选"))
                        .font(.system(size: 11))
                        .foregroundStyle(theme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button(tr("保存并刷新相关平台")) {
                        store.saveCredentials(viewModel.credentialDraft)
                    }
                    .buttonStyle(.borderedProminent)
                    .fixedSize(horizontal: true, vertical: false)
                    .keyboardShortcut("s", modifiers: .command)
                    .controlSize(.regular)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
            }
        }
        .frame(width: 560, height: 520)
        .background(theme.settingsCanvas)
        .preferredColorScheme(store.config.appearanceMode.preferredColorScheme)
        .environment(\.locale, store.config.language.locale)
        .id(store.config.language)
        .sheet(isPresented: $viewModel.isPresentingEditor) {
            if let editorVM = viewModel.editorViewModel {
                CustomProviderEditorSheet(
                    editorVM: editorVM,
                    store: store,
                    onSave: { updated in
                        if let idx = store.customProviders.firstIndex(where: { $0.id == updated.id }) {
                            store.customProviders[idx] = updated
                        } else {
                            store.customProviders.append(updated)
                        }
                        store.saveCustomProviders()
                        viewModel.closeEditor()
                    },
                    onCancel: {
                        viewModel.closeEditor()
                    }
                )
                .preferredColorScheme(store.config.appearanceMode.preferredColorScheme)
                .environment(\.locale, store.config.language.locale)
            }
        }
    }

    // MARK: - 标签一：平台管理

    private var providersTab: some View {
        VStack(alignment: .leading, spacing: 18) {
            nativeGroup(title: tr("通用")) {
                VStack(spacing: 0) {
                    nativeRow {
                        VStack(alignment: .leading, spacing: 1.5) {
                            Text(tr("外观模式"))
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(theme.textPrimary)
                            Text(tr("默认浅色，可切换深色或跟随系统昼夜变化"))
                                .font(.system(size: 11))
                                .foregroundStyle(theme.textMuted)
                        }
                        Spacer()
                        Picker(tr("外观模式"), selection: Binding(
                            get: { store.config.appearanceMode },
                            set: {
                                store.config.appearanceMode = $0
                                store.saveConfig()
                            }
                        )) {
                            ForEach(AppAppearanceMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .frame(width: 230, alignment: .trailing)
                    }

                    HairlineDivider(color: theme.divider).padding(.leading, 14)
                    nativeRow {
                        Text(tr("面板布局"))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Picker(tr("面板布局"), selection: Binding(
                            get: { store.config.panelLayout },
                            set: store.setPanelLayout
                        )) {
                            ForEach(PanelLayout.allCases, id: \.self) { layout in
                                Text(layout.title).tag(layout)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                        .accessibilityLabel(tr("面板布局"))
                        .accessibilityIdentifier("panel-layout")
                        .frame(width: 280, alignment: .trailing)
                    }

                    HairlineDivider(color: theme.divider).padding(.leading, 14)
                    nativeRow {
                        Text(tr("界面语言"))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Picker(tr("界面语言"), selection: Binding(
                            get: { store.config.language },
                            set: { store.setLanguage($0) }
                        )) {
                            ForEach(AppLanguage.allCases, id: \.self) { language in
                                Text(verbatim: language.nativeName).tag(language)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 196, alignment: .trailing)
                    }

                    HairlineDivider(color: theme.divider).padding(.leading, 14)

                    nativeRow {
                        VStack(alignment: .leading, spacing: 1.5) {
                            Text(tr("自动隐藏未检测到的平台"))
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(theme.textPrimary)
                            Text(tr("未检测到的平台不展示，待接入项仍可展开"))
                                .font(.system(size: 11))
                                .foregroundStyle(theme.textMuted)
                        }
                        Spacer()
                        Toggle(tr("自动隐藏未检测到的平台"), isOn: Binding(
                            get: { store.config.hideUnconfiguredProviders },
                            set: {
                                store.config.hideUnconfiguredProviders = $0
                                store.saveConfig()
                            }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    }

                    HairlineDivider(color: theme.divider).padding(.leading, 14)

                    nativeRow {
                        VStack(alignment: .leading, spacing: 1.5) {
                            Text(tr("自定义平台排序"))
                                .font(.system(size: 12.5, weight: .medium))
                                .foregroundStyle(theme.textPrimary)
                            Text(tr("开启后可拖拽下方平台调整顺序，将最常用的排到前 3 位"))
                                .font(.system(size: 11))
                                .foregroundStyle(theme.textMuted)
                        }
                        Spacer()
                        Toggle(tr("自定义平台排序"), isOn: Binding(
                            get: { store.config.enableCustomOrder },
                            set: {
                                store.config.enableCustomOrder = $0
                                store.saveConfig()
                            }
                        ))
                        .labelsHidden()
                        .toggleStyle(.switch)
                        .controlSize(.small)
                    }

                    HairlineDivider(color: theme.divider).padding(.leading, 14)

                    nativeRow {
                        Text(tr("自动刷新间隔"))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(theme.textPrimary)
                        Spacer()
                        Picker(tr("自动刷新间隔"), selection: Binding(
                            get: { store.config.refreshIntervalMinutes },
                            set: {
                                store.config.refreshIntervalMinutes = $0
                                store.saveConfig()
                            }
                        )) {
                            ForEach([1, 3, 5, 10], id: \.self) { minutes in
                                Text(tr("每 {0} 分钟", minutes)).tag(minutes)
                            }
                        }
                        .labelsHidden()
                        .frame(width: 160)
                    }
                    HairlineDivider(color: theme.divider).padding(.leading, 14)
                    nativeRow {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("本机用量统计")).font(.system(size: 12.5, weight: .medium))
                            Text(tr("进入使用量页时读取最近 30 天的本机记录，关闭后清空统计缓存"))
                                .font(.system(size: 11)).foregroundStyle(theme.textMuted)
                        }
                        Spacer()
                        Toggle(tr("本机用量统计"), isOn: Binding(
                            get: { store.config.tokenUsageEnabled },
                            set: { enabled in
                                if !enabled { viewModel.usage.reset() }
                                store.config.tokenUsageEnabled = enabled
                                store.saveConfig()
                            }
                        )).labelsHidden().toggleStyle(.switch).controlSize(.small)
                    }
                    HairlineDivider(color: theme.divider).padding(.leading, 14)
                    nativeRow {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(tr("低额度提醒")).font(.system(size: 12.5, weight: .medium))
                            Text(tr(store.alertError ?? "剩余不超过 20% 时提醒，每个有明确重置时间的窗口每周期一次"))
                                .font(.system(size: 11)).foregroundStyle(store.alertError == nil ? theme.textMuted : theme.errorText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer()
                        Toggle(tr("低额度提醒"), isOn: Binding(get: { store.config.lowQuotaAlerts }, set: store.setAlerts))
                            .labelsHidden().toggleStyle(.switch).controlSize(.small)
                    }
                }
            }

            nativeGroup(title: tr(store.config.enableCustomOrder ? "平台列表（可拖拽排序，点击状态查看明细）" : "平台列表")) {
                let items = store.orderedAllDescriptors
                VStack(spacing: 0) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { idx, desc in
                        let displayName = desc.isCustom ? desc.name : tr(desc.name)
                        let rowView = nativeRow {
                            HStack(spacing: 9) {
                                if store.config.enableCustomOrder {
                                    Image(systemName: "line.3.horizontal")
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(theme.textMuted.opacity(0.75))
                                        .frame(width: 14)
                                }

                                Circle()
                                    .fill(Color(hex: desc.accentHex))
                                    .frame(width: 8, height: 8)

                                VStack(alignment: .leading, spacing: 1.5) {
                                    HStack(spacing: 6) {
                                        Text(verbatim: displayName)
                                            .lineLimit(1)
                                            .truncationMode(.middle)
                                            .help(displayName)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundStyle(theme.textPrimary)
                                        statusPill(for: desc.id)
                                        if desc.isCustom {
                                            pillTag("自定义", color: theme.actionBlue)
                                        }
                                    }
                                    Text(desc.isCustom ? desc.subtitle : tr(desc.subtitle))
                                        .font(.system(size: 11))
                                        .foregroundStyle(theme.textMuted)
                                }
                            }
                            Spacer()

                            if store.config.enableCustomOrder {
                                HStack(spacing: 2) {
                                    Button {
                                        store.nudgeProvider(id: desc.id, direction: -1)
                                    } label: {
                                        Image(systemName: "chevron.up")
                                            .font(.system(size: 9.5, weight: .semibold))
                                            .foregroundStyle(idx == 0 ? theme.textMuted.opacity(0.3) : theme.textSecondary)
                                            .frame(width: 24, height: 24)
                                            .background(theme.cardElevated)
                                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(tr("上移{0}", displayName))
                                    .disabled(idx == 0)

                                    Button {
                                        store.nudgeProvider(id: desc.id, direction: 1)
                                    } label: {
                                        Image(systemName: "chevron.down")
                                            .font(.system(size: 9.5, weight: .semibold))
                                            .foregroundStyle(idx == items.count - 1 ? theme.textMuted.opacity(0.3) : theme.textSecondary)
                                            .frame(width: 24, height: 24)
                                            .background(theme.cardElevated)
                                            .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel(tr("下移{0}", displayName))
                                    .disabled(idx == items.count - 1)
                                }
                                .padding(.trailing, 4)
                            }

                            Toggle(tr("显示{0}", displayName), isOn: Binding(
                                get: {
                                    if desc.isCustom {
                                        return store.customProviders.first(where: { $0.id == desc.id })?.enabled ?? true
                                    }
                                    return store.config.isBuiltInEnabled(desc.id)
                                },
                                set: { enabled in
                                    if desc.isCustom {
                                        if let cIdx = store.customProviders.firstIndex(where: { $0.id == desc.id }) {
                                            store.customProviders[cIdx].enabled = enabled
                                            store.saveCustomProviders()
                                        }
                                    } else {
                                        store.config.setBuiltIn(desc.id, enabled: enabled)
                                        store.saveConfig()
                                    }
                                }
                            ))
                            .labelsHidden()
                            .toggleStyle(.switch)
                            .controlSize(.small)
                        }
                        .background(viewModel.draggingProviderID == desc.id ? theme.actionBlue.opacity(0.08) : Color.clear)

                        if store.config.enableCustomOrder {
                            rowView
                                .onDrag {
                                    viewModel.draggingProviderID = desc.id
                                    return NSItemProvider(object: desc.id as NSString)
                                }
                                .onDrop(
                                    of: [UTType.plainText],
                                    delegate: ProviderReorderDropDelegate(
                                        targetID: desc.id,
                                        viewModel: viewModel,
                                        store: store
                                    )
                                )
                        } else {
                            rowView
                        }

                        if idx < items.count - 1 {
                            HairlineDivider(color: theme.divider).padding(.leading, 32)
                        }
                    }
                }
            }

            nativeGroup(title: tr("Claude Code 实时采集钩子")) {
                nativeRow {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tr(store.claudeHookInstalled ? "已开启官方 statusLine 同步" : "尚未开启实时采集钩子"))
                            .font(.system(size: 12.5, weight: .medium))
                            .foregroundStyle(store.claudeHookInstalled ? theme.healthText(for: .good) : theme.textPrimary)
                        Text(claudeHint)
                            .font(.system(size: 11))
                            .foregroundStyle(theme.textMuted)
                    }
                    Spacer()
                    if store.claudeHookInstalled {
                        Button(tr("卸载")) {
                            store.uninstallClaudeHook()
                        }
                        .controlSize(.small)
                    } else {
                        Button(tr("一键开启")) {
                            store.installClaudeHook()
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.small)
                        .disabled(store.snapshot(for: "claude-code")?.badge == "需更新")
                    }
                }
            }
            if let message = store.statusBannerMessage {
                Text(tr(message)).font(.caption).foregroundStyle(store.bannerFailed ? theme.errorText : theme.textSecondary)
            }
        }
    }

    private var claudeHint: String {
        if let hint = store.snapshot(for: "claude-code")?.explanation { return tr(hint) }
        return tr("从 statusLine 读取订阅额度，不主动发送对话。需要 2.1.80 或更新版本。")
    }

    @ViewBuilder
    private func statusPill(for id: String) -> some View {
        if let snap = store.snapshot(for: id) {
            Button {
                viewModel.detailID = id
            } label: {
                switch snap.status {
                case _ where snap.requiresLogin:
                    pillTag("已暂停", color: theme.healthText(for: .warning))
                case .active:
                    let stale = snap.stale(at: Date(), interval: store.config.refreshIntervalMinutes) || snap.hasExpiredWindow(at: Date())
                    pillTag(stale ? "待同步" : "已同步", color: theme.healthText(for: stale ? .warning : .good))
                case .needsSetup:
                    pillTag(snap.badge == "需更新" ? "需更新" : "待接入", color: theme.healthText(for: .warning))
                case .error:
                    pillTag("异常", color: theme.healthText(for: .critical))
                case .unavailable:
                    pillTag("未检测到", color: theme.textMuted)
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint(tr("显示来源与检查时间"))
            .help(tr("查看数据来源、额度明细和同步状态"))
            .popover(isPresented: Binding(get: { viewModel.detailID == id }, set: { if !$0 { viewModel.detailID = nil } })) {
                QuotaDetails(snapshot: snap, checkedAt: store.checkedAt[id], showUsed: store.config.showUsedInsteadOfRemaining,
                             busy: store.refreshingIDs.contains(id), interval: store.config.refreshIntervalMinutes) {
                    Task { await store.refreshOne(id) }
                }
            }
        } else if store.refreshingIDs.contains(id) {
            pillTag("检查中", color: theme.textMuted)
        }
    }

    private func pillTag(_ text: String, color: Color) -> some View {
        Text(tr(text))
            .lineLimit(1)
            .fixedSize(horizontal: true, vertical: false)
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(color)
            .padding(.horizontal, 6)
            .padding(.vertical, 1.5)
            .background(color.opacity(0.12))
            .clipShape(Capsule())
    }

    // MARK: - 密钥与代理

    private var credentialsTab: some View {
        VStack(alignment: .leading, spacing: 12) {
            nativeGroup(title: tr("DeepSeek 官方余额")) {
                VStack(spacing: 0) {
                    nativeFieldRow(label: tr("API Key"), hint: tr("前往 platform.deepseek.com 创建")) {
                        HStack(spacing: 6) {
                            SecureField("sk-...", text: $viewModel.credentialDraft.deepseekAPIKey)
                                .textFieldStyle(.roundedBorder)
                                .frame(maxWidth: .infinity)
                            Button(tr(viewModel.isTestingDeepSeek ? "测试中…" : "测试")) {
                                viewModel.isTestingDeepSeek = true
                                viewModel.deepseekTestMessage = nil
                                let draft = viewModel.credentialDraft
                                Task {
                                    let snap = await store.testDeepSeek(draft)
                                    viewModel.isTestingDeepSeek = false
                                    guard draft == viewModel.credentialDraft else { return }
                                    switch snap.status {
                                    case .active:
                                        let val = snap.windows.map { $0.formattedPrimaryValue(showUsed: false) }.joined(separator: " / ")
                                        viewModel.deepseekTestIsSuccess = true
                                        viewModel.deepseekTestMessage = val
                                    case .error(let msg):
                                        viewModel.deepseekTestIsSuccess = false
                                        viewModel.deepseekTestMessage = msg
                                    case .unavailable(let reason):
                                        viewModel.deepseekTestIsSuccess = false
                                        viewModel.deepseekTestMessage = reason
                                    case .needsSetup(let hint, _):
                                        viewModel.deepseekTestIsSuccess = false
                                        viewModel.deepseekTestMessage = hint
                                    }
                                }
                            }
                            .controlSize(.small)
                            .fixedSize(horizontal: true, vertical: false)
                            .disabled(viewModel.isTestingDeepSeek || viewModel.credentialDraft.deepseekAPIKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                        .frame(width: 240)
                    }

                    if let msg = viewModel.deepseekTestMessage {
                        HairlineDivider(color: theme.divider).padding(.leading, 14)
                        HStack(spacing: 6) {
                            Image(systemName: viewModel.deepseekTestIsSuccess ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .font(.system(size: 11))
                                .foregroundStyle(viewModel.deepseekTestIsSuccess ? theme.healthText(for: .good) : theme.healthText(for: .critical))
                            Text(viewModel.deepseekTestIsSuccess ? tr("连接成功，当前余额为 {0}", msg) : tr(msg))
                                .font(.system(size: 11))
                                .foregroundStyle(viewModel.deepseekTestIsSuccess ? theme.healthText(for: .good) : theme.errorText)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                    }

                    HairlineDivider(color: theme.divider).padding(.leading, 14)
                    nativeFieldRow(label: tr("进度条参考满额"), hint: tr("用于绿/黄/红比例折算")) {
                        TextField("50", value: $viewModel.credentialDraft.deepseekReferenceCap, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 90)
                    }
                }
            }

            nativeGroup(title: tr("Cursor 与 OpenCode")) {
                VStack(spacing: 0) {
                    nativeFieldRow(label: tr("Cursor API Key"), hint: tr("团队/企业版 Admin Key")) {
                        SecureField("key_...", text: $viewModel.credentialDraft.cursorAPIKey)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 240)
                    }
                    HairlineDivider(color: theme.divider).padding(.leading, 14)
                    nativeFieldRow(label: tr("Cursor 月度预算"), hint: tr("单位：美元（USD）")) {
                        TextField("20", value: $viewModel.credentialDraft.cursorMonthlyBudgetUSD, format: .number)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 90)
                    }
                    HairlineDivider(color: theme.divider).padding(.leading, 14)
                    nativeFieldRow(label: tr("OpenCode 命令"), hint: tr("输出标准额度 JSON")) {
                        TextField(tr("可选命令"), text: $viewModel.credentialDraft.opencodeCommand)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 240)
                    }
                }
            }

            nativeGroup(title: tr("网络代理")) {
                nativeFieldRow(label: tr("代理地址"), hint: tr("也适用于反重力，留空跟随系统代理")) {
                    TextField("http://127.0.0.1:7897", text: $viewModel.credentialDraft.proxyURL)
                        .textFieldStyle(.roundedBorder)
                        .frame(width: 240)
                }
            }
        }
    }

    // MARK: - 扩展平台与快速导入模板

    private var extensionsTab: some View {
        VStack(alignment: .leading, spacing: 18) {
            nativeGroup(title: tr("一键快速导入模板")) {
                VStack(spacing: 0) {
                    ForEach(Array(ProviderPreset.all.enumerated()), id: \.element.id) { idx, preset in
                        nativeRow {
                            HStack(spacing: 10) {
                                Circle()
                                    .fill(Color(hex: preset.accentHex))
                                    .frame(width: 7.5, height: 7.5)
                                VStack(alignment: .leading, spacing: 1.5) {
                                    Text(tr(preset.name))
                                        .font(.system(size: 12.5, weight: .medium))
                                        .foregroundStyle(theme.textPrimary)
                                    Text(tr(preset.subtitle))
                                        .font(.system(size: 11))
                                        .foregroundStyle(theme.textMuted)
                                }
                            }
                            Spacer()
                            Button(tr("添加")) {
                                viewModel.startEditing(preset.makeDraft(), docHint: preset.docHint)
                            }
                            .controlSize(.small)
                        }

                        if idx < ProviderPreset.all.count - 1 {
                            HairlineDivider(color: theme.divider).padding(.leading, 32)
                        }
                    }
                }
            }

            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Text(tr("已导入的自定义平台"))
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundStyle(theme.textMuted)
                        .padding(.leading, 4)
                    Spacer()
                    Button(tr("打开配置目录")) {
                        ConfigStore.shared.ensureDirectories()
                        NSWorkspace.shared.open(ConfigStore.shared.baseDirectory)
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(theme.actionBlue)
                    .buttonStyle(.plain)
                }

                VStack(spacing: 0) {
                    if store.customProviders.isEmpty {
                        Text(tr("暂未导入自定义平台，点击上方任意模板即可快速接入。"))
                            .font(.system(size: 12))
                            .foregroundStyle(theme.textMuted)
                            .frame(maxWidth: .infinity, alignment: .center)
                            .padding(.vertical, 18)
                    } else {
                        ForEach(Array(store.customProviders.enumerated()), id: \.element.id) { idx, item in
                            nativeRow {
                                HStack(spacing: 10) {
                                    Circle()
                                        .fill(Color(hex: item.accentHex))
                                        .frame(width: 8, height: 8)
                                    VStack(alignment: .leading, spacing: 1.5) {
                                        Text(verbatim: item.name)
                                            .lineLimit(2)
                                            .help(item.name)
                                            .font(.system(size: 12.5, weight: .medium))
                                            .foregroundStyle(theme.textPrimary)
                                        Text(item.mode.title)
                                            .font(.system(size: 11))
                                            .foregroundStyle(theme.textMuted)
                                    }
                                }
                                Spacer()
                                HStack(spacing: 6) {
                                    Button(tr("编辑")) {
                                        viewModel.startEditing(item)
                                    }
                                    .controlSize(.small)

                                    Button(tr("删除"), role: .destructive) {
                                        viewModel.deletionTarget = (item.id, item.name)
                                    }
                                    .controlSize(.small)
                                }
                            }

                            if idx < store.customProviders.count - 1 {
                                HairlineDivider(color: theme.divider).padding(.leading, 32)
                            }
                        }
                    }
                }
                .background(theme.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .stroke(theme.border, lineWidth: 0.5)
                )
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                .shadow(color: theme.cardShadowColor, radius: 2.5, x: 0, y: 1)
            }
        }
        .alert(tr("删除自定义平台？"), isPresented: Binding(
            get: { viewModel.deletionTarget != nil },
            set: { if !$0 { viewModel.deletionTarget = nil } }
        ), presenting: viewModel.deletionTarget) { target in
            Button(tr("删除"), role: .destructive) {
                guard let index = store.customProviders.firstIndex(where: { $0.id == target.id }) else { return }
                store.customProviders.remove(at: index)
                store.saveCustomProviders()
            }
            Button(tr("取消"), role: .cancel) {}
        } message: { target in
            Text(tr("将删除「{0}」的本机配置。若只想暂时隐藏，可在「平台管理」中关闭显示。", target.name))
        }
    }

    // MARK: - 原生分组卡片容器组件

    private func nativeGroup<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(theme.textMuted)
                .padding(.leading, 4)

            content()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(theme.card)
                .overlay(
                    RoundedRectangle(cornerRadius: 13, style: .continuous)
                        .stroke(theme.border, lineWidth: 0.5)
                )
                .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
                .shadow(color: theme.cardShadowColor, radius: 2.5, x: 0, y: 1)
        }
    }

    private func nativeRow<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        HStack(spacing: 12) {
            content()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    private func nativeFieldRow<Control: View>(
        label: String,
        hint: String,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 1.5) {
                Text(label)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(theme.textPrimary)
                Text(hint)
                    .font(.system(size: 10.5))
                    .foregroundStyle(theme.textMuted)
            }
            Spacer()
            control()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 7)
    }
}

struct CustomProviderEditorSheet: View {
    @Environment(\.colorScheme) private var colorScheme
    @ObservedObject var editorVM: CustomEditorViewModel
    let store: AgentBarStore
    let onSave: (CustomProviderConfig) -> Void
    let onCancel: () -> Void

    private var theme: ThemePalette {
        ThemePalette(colorScheme: colorScheme, appearanceMode: store.config.appearanceMode)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                Text(tr("导入扩展平台"))
                    .font(.system(size: 14.5, weight: .semibold))
                    .foregroundStyle(theme.textPrimary)
                if let hint = editorVM.docHint {
                    Text(tr(hint))
                        .font(.system(size: 11.5))
                        .foregroundStyle(theme.textMuted)
                }
            }

            ScrollView {
                VStack(alignment: .leading, spacing: 11) {
                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tr("平台名称"))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(theme.textSecondary)
                            TextField(tr("例如：硅基流动"), text: $editorVM.draft.name)
                                .textFieldStyle(.roundedBorder)
                        }
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tr("标签文字"))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(theme.textSecondary)
                            TextField(tr("例如：官方余额"), text: $editorVM.draft.badge)
                                .textFieldStyle(.roundedBorder)
                        }
                    }

                    HStack(spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tr("采集模式"))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(theme.textSecondary)
                            Picker(tr("采集模式"), selection: $editorVM.draft.mode) {
                                ForEach(CustomProviderMode.allCases) { mode in
                                    Text(mode.title).tag(mode)
                                }
                            }
                            .labelsHidden()
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(tr("主题色"))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(theme.textSecondary)
                            TextField("#38BDF8", text: $editorVM.draft.accentHex)
                                .textFieldStyle(.roundedBorder)
                                .frame(width: 100)
                        }
                    }

                    if editorVM.draft.mode == .command {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(tr("本地执行命令（标准输出返回额度 JSON）"))
                                .font(.system(size: 11.5, weight: .medium))
                                .foregroundStyle(theme.textSecondary)
                            TextField(tr("例如：my-agent usage --json"), text: $editorVM.draft.command)
                                .textFieldStyle(.roundedBorder)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tr("HTTP GET 接口地址"))
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(theme.textSecondary)
                                TextField("https://api.example.com/v1/balance", text: $editorVM.draft.httpURL)
                                    .textFieldStyle(.roundedBorder)
                            }

                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(tr("鉴权请求头"))
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(theme.textSecondary)
                                    TextField("Authorization", text: $editorVM.draft.authHeaderName)
                                        .textFieldStyle(.roundedBorder)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(tr("前缀"))
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(theme.textSecondary)
                                    TextField("Bearer ", text: $editorVM.draft.authHeaderPrefix)
                                        .textFieldStyle(.roundedBorder)
                                        .frame(width: 88)
                                }
                            }

                            VStack(alignment: .leading, spacing: 4) {
                                Text(tr("密钥 / API Key"))
                                    .font(.system(size: 11.5, weight: .medium))
                                    .foregroundStyle(theme.textSecondary)
                                SecureField(tr("粘贴你的 API Key"), text: $editorVM.draft.authToken)
                                    .textFieldStyle(.roundedBorder)
                            }

                            HStack(spacing: 8) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(tr("JSON 提取路径"))
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(theme.textSecondary)
                                    TextField(tr("例如：data.totalBalance"), text: $editorVM.draft.jsonPath)
                                        .textFieldStyle(.roundedBorder)
                                }
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(tr("显示名称"))
                                        .font(.system(size: 11.5, weight: .medium))
                                        .foregroundStyle(theme.textSecondary)
                                    TextField(tr("例如：账户余额"), text: $editorVM.draft.windowLabel)
                                        .textFieldStyle(.roundedBorder)
                                }
                            }

                            VStack(alignment: .leading, spacing: 8) {
                                Picker(tr("数值类型"), selection: $editorVM.draft.valueKind) {
                                    ForEach(CustomHTTPValueKind.allCases) { kind in
                                        Text(kind.title).tag(kind)
                                    }
                                }
                                if editorVM.draft.valueKind == .balance {
                                    HStack(spacing: 8) {
                                        Text(tr("币种"))
                                        TextField(tr("币种"), text: $editorVM.draft.currency)
                                            .textFieldStyle(.roundedBorder)
                                            .frame(width: 68)
                                        Spacer()
                                        Text(tr("满额参考"))
                                        TextField(tr("满额参考"), value: $editorVM.draft.balanceCap, format: .number)
                                            .textFieldStyle(.roundedBorder)
                                            .frame(width: 96)
                                    }
                                    .font(.system(size: 11.5))
                                    .foregroundStyle(theme.textSecondary)
                                }
                            }
                        }
                    }

                    if let testStatus = editorVM.testStatus {
                        Text(testStatus)
                            .font(.system(size: 11.5))
                            .foregroundStyle(editorVM.testSucceeded ? theme.healthText(for: .good) : theme.errorText)
                            .padding(9)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(theme.card)
                            .overlay(
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .stroke(theme.border, lineWidth: 0.5)
                            )
                            .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                    }
                }
            }

            HairlineDivider(color: theme.divider)

            HStack {
                Button(tr(editorVM.isTesting ? "测试中…" : "立即测试采集")) {
                    editorVM.isTesting = true
                    editorVM.testStatus = nil
                    let snapshotDraft = editorVM.draft
                    let revision = editorVM.draftRevision
                    Task {
                        let snap = await store.testCustomProvider(snapshotDraft)
                        editorVM.isTesting = false
                        guard revision == editorVM.draftRevision else { return }
                        editorVM.testSucceeded = snap.status == .active
                        switch snap.status {
                        case .active:
                            let summary = snap.windows
                                .map { "\($0.label) \($0.formattedPrimaryValue(showUsed: false))" }
                                .joined(separator: " · ")
                            editorVM.testStatus = tr("测试成功（{0}）", summary)
                        case .error(let msg):
                            editorVM.testStatus = tr("测试失败（{0}）", tr(msg))
                        case .needsSetup(let hint, _):
                            editorVM.testStatus = tr("需要配置（{0}）", tr(hint))
                        case .unavailable(let reason):
                            editorVM.testStatus = tr("不可用（{0}）", tr(reason))
                        }
                    }
                }
                .disabled(editorVM.isTesting)

                Spacer()

                Button(tr("取消"), action: onCancel)
                Button(tr("保存")) {
                    onSave(editorVM.draft)
                }
                .buttonStyle(.borderedProminent)
                .disabled(editorVM.draft.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
            }
        }
        .padding(18)
        .frame(width: 460, height: editorVM.draft.mode == .httpJSON ? 520 : 470)
        .background(theme.settingsCanvas)
    }
}

private struct ProviderReorderDropDelegate: DropDelegate {
    let targetID: String
    let viewModel: SettingsViewModel
    let store: AgentBarStore

    func dropEntered(info: DropInfo) {
        guard let draggedID = viewModel.draggingProviderID, draggedID != targetID else { return }
        store.moveProvider(fromID: draggedID, toID: targetID)
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        viewModel.draggingProviderID = nil
        return true
    }
}

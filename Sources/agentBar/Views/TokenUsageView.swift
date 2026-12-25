import SwiftUI

@MainActor
final class TokenUsageViewModel: ObservableObject {
    @Published var period = 7
    @Published var selectedDay: Date?
    @Published var expanded: UsageProvider?
    @Published var showInfo = false
    @Published var showUnsupported = false
    @Published var report: UsageReport?
    @Published var loading = false
    @Published var revision = 0
    @Published var failure: String?
    private var scanner: TokenUsageScanner

    init(scanner: TokenUsageScanner = TokenUsageScanner()) {
        self.scanner = scanner
    }

    func reset() {
        revision += 1
        report = nil
        scanner = TokenUsageScanner()
        selectedDay = nil
        expanded = nil
        loading = false
        failure = nil
    }

    func load() async {
        let current = revision
        loading = true
        failure = nil
        defer { if current == revision { loading = false } }
        do {
            let next = try await scanner.scan()
            guard !Task.isCancelled, current == revision else { return }
            if let old = report, !Calendar.current.isDate(old.asOf, inSameDayAs: next.asOf) { selectedDay = nil }
            report = next
        } catch is CancellationError {
        } catch {
            failure = "无法完成统计，请检查日志目录的读取权限。"
        }
    }
}

struct TokenUsageView: View {
    @ObservedObject var model: TokenUsageViewModel
    let theme: ThemePalette
    let enabled: Bool
    let enable: () -> Void

    private func color(_ provider: UsageProvider) -> Color {
        provider == .codex ? Color(hex: theme.isDark ? "#47C5A2" : "#109877") :
            Color(hex: theme.isDark ? "#F19B7F" : "#D77857")
    }

    private func name(_ provider: UsageProvider) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color(provider)).frame(width: 7, height: 7)
            Text(provider.name).lineLimit(1)
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 7) {
                Text(tr("本机 Token 用量")).font(.system(size: 14, weight: .semibold))
                    .lineLimit(1).minimumScaleFactor(0.85)
                Button { model.showInfo.toggle() } label: {
                    Image(systemName: "info.circle").foregroundStyle(theme.textMuted)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(tr("统计范围与口径"))
                .popover(isPresented: $model.showInfo) {
                    Text(tr("只读取本机 Codex 的会话与归档、Claude Code 的项目日志。按本地自然日汇总，可能包含多个账号。输入已含缓存，输出已含推理明细。缺失或无法归属的记录不补零。关闭统计会释放内存索引。"))
                        .font(.system(size: 12)).lineSpacing(3).padding(15).frame(width: 298)
                }
                Spacer()
                Picker(tr("统计区间"), selection: $model.period) {
                    Text(tr("今天")).tag(1)
                    Text(tr("近 7 天")).tag(7)
                    Text(tr("近 30 天")).tag(30)
                }
                .labelsHidden().pickerStyle(.segmented).frame(width: 226)
                .disabled(!enabled)
                .onChange(of: model.period) { _, _ in model.selectedDay = nil }
            }
            if !enabled {
                VStack(spacing: 10) {
                    Text(tr("本机用量统计已关闭")).font(.headline)
                    Text(tr("开启后，进入此页才会读取本机 Codex 和 Claude Code 的用量记录。"))
                        .foregroundStyle(theme.textMuted)
                    Button(tr("开启本机统计"), action: enable).buttonStyle(.borderedProminent)
                }.multilineTextAlignment(.center).padding(.horizontal, 12)
                    .frame(maxWidth: .infinity).padding(.vertical, 38).background(theme.card, in: RoundedRectangle(cornerRadius: 12))
            } else {
                if let report = model.report {
                    content(report)
                } else if model.failure == nil {
                    HStack(spacing: 9) {
                        ProgressView().controlSize(.small)
                        Text(tr("正在读取本机最近 30 天的 Codex 与 Claude Code 用量…"))
                    }.padding(.horizontal, 12).frame(maxWidth: .infinity).padding(.vertical, 42)
                }
                if let error = model.failure { Text(tr(error)).foregroundStyle(theme.errorText) }
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(tr("仅统计本机记录，无法换算为订阅额度。"))
                        if let report = model.report {
                            let time = report.asOf.formatted(.dateTime.hour().minute().locale(AppLanguage.current.locale))
                            Text(tr("上次统计 {0} · 在平台管理中可关闭", time))
                        }
                    }.font(.system(size: 11)).foregroundStyle(theme.textMuted)
                    Spacer()
                    Button { model.revision += 1 } label: {
                        Label(model.loading ? tr("统计中…") : tr("重新统计"), systemImage: "arrow.clockwise")
                            .foregroundStyle(theme.actionBlue)
                    }
                    .buttonStyle(.plain).fixedSize().disabled(model.loading)
                }.padding(.top, 2)
            }
        }
        .foregroundStyle(theme.textPrimary).font(.system(size: 12))
        .task(id: "\(model.revision)-\(enabled)") {
            if enabled { await model.load() }
        }
    }

    private func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.month(.defaultDigits).day(.defaultDigits).locale(AppLanguage.current.locale))
    }

    private func count(_ value: Int64) -> String {
        value.formatted(.number.locale(AppLanguage.current.locale))
    }

    private func content(_ report: UsageReport) -> some View {
        let cal = Calendar.current
        let today = cal.startOfDay(for: report.asOf)
        let dates = (1-model.period...0).compactMap { cal.date(byAdding: .day, value: $0, to: today) }
        let selected = model.selectedDay.map { [$0] } ?? dates
        let providers = UsageProvider.allCases
        let available = providers.compactMap { report.totals($0, on: selected) }
        let totals = available.reduce(TokenCounts(), +)
        let partial = !report.incomplete.isEmpty || !report.unreadable.isEmpty
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(selected.count == 1 ? shortDate(selected[0]) : "\(shortDate(dates[0])) – \(shortDate(today))")
                        if !available.isEmpty {
                            Text(tr(partial ? "{0} 个平台小计" : "{0} 个平台合计", available.count))
                        }
                        if model.selectedDay != nil {
                            Button(tr("全部")) { model.selectedDay = nil }.buttonStyle(.plain).foregroundStyle(theme.actionBlue)
                        }
                    }.font(.system(size: 11)).foregroundStyle(theme.textMuted)
                        .minimumScaleFactor(0.85).lineLimit(2)
                    Text(available.isEmpty ? tr("暂无记录") : count(totals.total))
                        .font(.system(size: 26, weight: .semibold).monospacedDigit()).lineLimit(1)
                        .minimumScaleFactor(0.62).textSelection(.enabled)
                    HStack(spacing: 10) {
                        ForEach(providers) { provider in name(provider) }
                    }.font(.system(size: 10.5)).foregroundStyle(theme.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if dates.count > 1 {
                    chart(report, dates: dates).frame(width: 257)
                } else if !available.isEmpty {
                    VStack(alignment: .trailing, spacing: 6) {
                        Text(tr("输入   {0}", count(totals.input)))
                        Text(tr("输出   {0}", count(totals.output)))
                    }.monospacedDigit().foregroundStyle(theme.textSecondary)
                }
            }
            .padding(.horizontal, 16).frame(minHeight: 110)
            .background(theme.card, in: RoundedRectangle(cornerRadius: 12))
            HStack {
                Text(tr("各平台用量")).fontWeight(.semibold)
                Spacer()
                Text(tr("点平台查看模型明细")).foregroundStyle(theme.textMuted)
            }.font(.system(size: 11.5))
            VStack(spacing: 0) {
                HStack {
                    Text(tr("平台"))
                    Spacer()
                    Text(tr("输入（含缓存）")).frame(width: 105, alignment: .trailing)
                    Text(tr("输出")).frame(width: 87, alignment: .trailing)
                    Text(tr("合计")).frame(width: 109, alignment: .trailing)
                    Color.clear.frame(width: 13)
                }.font(.system(size: 11)).foregroundStyle(theme.textMuted).lineLimit(1).minimumScaleFactor(0.8)
                    .padding(.horizontal, 13).frame(height: 31)
                ForEach(providers) { provider in
                    HairlineDivider(color: theme.divider)
                    usageRow(provider, report: report, dates: selected)
                }
                HairlineDivider(color: theme.divider)
                Button { model.showUnsupported.toggle() } label: {
                    HStack(spacing: 7) {
                        Circle().fill(Color(hex: "#4285F4")).frame(width: 7, height: 7)
                        Text("Antigravity").fontWeight(.medium)
                        Spacer()
                        Text(tr("暂无 Token 数据")).foregroundStyle(theme.textMuted)
                        chevron(model.showUnsupported)
                    }.padding(.horizontal, 13).frame(height: 38).contentShape(Rectangle())
                }.buttonStyle(.plain)
                if model.showUnsupported {
                    Text(tr("当前采集方式仅提供订阅额度，不参与 Token 合计。"))
                        .font(.system(size: 11)).foregroundStyle(theme.textSecondary).padding(.horizontal, 13).padding(.bottom, 10)
                }
            }.background(theme.card, in: RoundedRectangle(cornerRadius: 12))
            if partial {
                let names = providers.filter { report.incomplete.contains($0) || report.unreadable.contains($0) }
                let list = names.map(\.name).formatted(.list(type: .and).locale(AppLanguage.current.locale))
                Text(tr("{0} 的部分记录无法读取或归属，以上只计入可确认的用量。", list))
                    .font(.system(size: 11)).foregroundStyle(theme.healthText(for: .warning))
            }
        }
    }

    private func chevron(_ expanded: Bool) -> some View {
        Image(systemName: expanded ? "chevron.down" : "chevron.right")
            .font(.system(size: 10)).foregroundStyle(theme.textMuted).frame(width: 13)
    }

    @ViewBuilder
    private func usageRow(_ provider: UsageProvider, report: UsageReport, dates: [Date]) -> some View {
        let models = report.models(provider, on: dates)
        let totals = models.values.reduce(TokenCounts(), +)
        let expanded = model.expanded == provider
        Button {
            model.expanded = expanded ? nil : provider
        } label: {
            HStack {
                name(provider).fontWeight(.medium)
                Spacer()
                if models.isEmpty {
                    Text(report.unreadable.contains(provider) ? tr("无法读取日志") :
                         report.missing.contains(provider) ? tr("未找到日志目录") : tr("所选日期暂无记录"))
                        .foregroundStyle(theme.textMuted)
                } else {
                    numbers(totals)
                }
                if !models.isEmpty { chevron(expanded) }
            }.padding(.horizontal, 13).frame(height: 38).contentShape(Rectangle())
        }.buttonStyle(.plain).disabled(models.isEmpty)
        if expanded && !models.isEmpty {
            VStack(alignment: .leading, spacing: 5) {
                Text(provider == .claude || totals.written > 0
                     ? tr("输入含缓存读取 {0} · 写入 {1}", count(totals.cached), count(totals.written))
                     : tr("输入含缓存读取 {0}", count(totals.cached)))
                    .foregroundStyle(theme.textMuted)
                ForEach(models.keys.sorted(), id: \.self) { key in
                    HStack {
                        let counts = models[key, default: TokenCounts()]
                        let title = key == "未知模型" ? tr(key) : key
                        Text(title).lineLimit(1).truncationMode(.middle)
                            .help(tr("{0} · 缓存读取 {1} · 写入 {2}", title, count(counts.cached), count(counts.written)))
                        Spacer()
                        numbers(counts)
                        Color.clear.frame(width: 13, height: 1)
                    }
                }
            }.font(.system(size: 11)).foregroundStyle(theme.textSecondary)
                .padding(.horizontal, 13).padding(.vertical, 10).background(theme.cardElevated)
        }
    }

    @ViewBuilder
    private func numbers(_ counts: TokenCounts) -> some View {
        Text(count(counts.input)).lineLimit(1).minimumScaleFactor(0.72).frame(width: 105, alignment: .trailing).monospacedDigit()
        Text(count(counts.output)).lineLimit(1).minimumScaleFactor(0.72).frame(width: 87, alignment: .trailing).monospacedDigit()
        Text(count(counts.total)).lineLimit(1).minimumScaleFactor(0.72).fontWeight(.semibold).frame(width: 109, alignment: .trailing).monospacedDigit()
    }

    private func chart(_ report: UsageReport, dates: [Date]) -> some View {
        let sums = dates.map { date in UsageProvider.allCases.map { report.totals($0, on: [date])?.total } }
        let peak = max(1, sums.map { ($0[0] ?? 0) + ($0[1] ?? 0) }.max() ?? 0)
        return VStack(spacing: 5) {
            HStack(alignment: .bottom, spacing: 1) {
                ForEach(dates.indices, id: \.self) { i in
                    let day = dates[i]
                    let codex = sums[i][0]
                    let claude = sums[i][1]
                    let tip = "\(shortDate(day)) · Codex \(codex.map(count) ?? tr("无记录")) · Claude Code \(claude.map(count) ?? tr("无记录"))"
                    Button {
                        model.selectedDay = model.selectedDay == day ? nil : day
                    } label: {
                        VStack(spacing: 0) {
                            Spacer(minLength: 0)
                            Rectangle().fill(color(.claude)).frame(height: 64 * CGFloat(claude ?? 0) / CGFloat(peak))
                            Rectangle().fill(color(.codex)).frame(height: 64 * CGFloat(codex ?? 0) / CGFloat(peak))
                        }
                        .padding(.horizontal, dates.count > 7 ? 1 : 7)
                        .frame(maxWidth: .infinity).frame(height: 65)
                        .opacity(model.selectedDay == nil || model.selectedDay == day ? 1 : 0.38)
                        .background(model.selectedDay == day ? theme.cardElevated : Color.clear)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain).help(tip).accessibilityLabel(tip)
                    .accessibilityAddTraits(model.selectedDay == day ? .isSelected : [])
                    .accessibilityHint(tr("选择单日，再点一次显示整个区间"))
                }
            }.overlay(alignment: .bottom) { HairlineDivider(color: theme.divider) }
            HStack(spacing: 0) {
                ForEach(dates.count == 7 ? Array(dates.indices) : [0, 9, 19, 29], id: \.self) { i in
                    if i > 0 && dates.count > 7 { Spacer() }
                    Text(shortDate(dates[i])).lineLimit(1).minimumScaleFactor(0.78)
                        .frame(maxWidth: dates.count == 7 ? .infinity : nil)
                }
            }.font(.system(size: 10)).foregroundStyle(theme.textMuted)
        }
    }
}

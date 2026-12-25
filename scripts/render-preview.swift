import AppKit
import SwiftUI

// Run scripts/render-preview.sh [output-directory] [--verify-picker] [language ...] on macOS.
// Isolated preferences, no polling, fake quota data only. Do not capture the desktop.
@main @MainActor
struct PanelPreviews {
    static let output = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
    static let fm = FileManager.default

    static func main() throws {
        _ = NSApplication.shared
        NSApp.setActivationPolicy(.prohibited)
        try fm.createDirectory(at: output.appendingPathComponent("macos"), withIntermediateDirectories: true)
        let home = output.appendingPathComponent("fixture-\(UUID().uuidString)")
        defer { try? fm.removeItem(at: home) }
        let disk = ConfigStore(baseDirectory: home)
        let options = CommandLine.arguments.dropFirst(2)
        let requested = options.filter { $0 != "--verify-picker" }
        precondition(Set(requested).isSubset(of: AppLanguage.allCases.map(\.rawValue)), "Unknown language")
        for language in AppLanguage.allCases where requested.isEmpty || requested.contains(language.rawValue) {
            let code = language.rawValue
            var config = AppConfig.default
            config.language = language
            config.providerOrder = ["codex", "claude-code", "antigravity"]
            config.showUsedInsteadOfRemaining = false
            config.tokenUsageEnabled = false
            disk.saveConfig(config)
            let store = AgentBarStore(store: disk, autoStart: false)
            store.claudeHookInstalled = false
            store.snapshots = sample(now: Date())
            let model = SettingsViewModel(scanner: TokenUsageScanner(home: home))
            let settings = SettingsView(store: store, viewModel: model)
            try capture(settings, .light, "macos/settings-\(code)")
            if options.contains("--verify-picker") {
                try verifyPicker(settings, store: store, disk: disk)
            }
            var preview: [NSImage] = []
            for mode in [AppAppearanceMode.light, .dark] {
                NSApp.appearance = mode.nsAppearance
                store.config.appearanceMode = mode
                store.setPanelLayout(.dualColumn)
                store.snapshots = sample(now: Date())
                let host = NSHostingView(rootView: MenuBarPopoverView(store: store)
                    .environment(\.locale, language.locale)
                    .preferredColorScheme(mode.preferredColorScheme))
                let window = makeWindow(host, mode)
                for layout in PanelLayout.allCases {
                    store.setPanelLayout(layout)
                    let label = layout == .dualColumn ? "dual" : "compact"
                    let suffix = mode == .light ? "" : "-dark"
                    let image = try render(host, window, "macos/\(label)\(suffix)-\(code)")
                    precondition(!store.isRefreshing && store.activeSnapshots.count == 3)
                    precondition(disk.loadConfig().panelLayout == layout)
                    precondition(host.bounds.width == 332 && store.measuredBodyHeight < 520)
                    if (layout == .dualColumn) == (mode == .light) { preview.append(image) }
                }
                window.orderOut(nil)
                if language == .simplifiedChinese || mode == .light {
                    let name = language == .simplifiedChinese ? "antigravity-\(mode.rawValue)" : "macos/antigravity-\(code)"
                    try showRecovery(store.snapshots[2], mode, name)
                }
            }
            let panels = HStack(alignment: .top, spacing: 38) {
                ForEach(preview.indices, id: \.self) { i in
                    Image(nsImage: preview[i]).clipShape(RoundedRectangle(cornerRadius: 19, style: .continuous))
                        .shadow(color: .black.opacity(0.15), radius: 10, y: 4)
                }
            }.padding(30).background(Color(hex: "#E8EFF9"))
            let name = language == .simplifiedChinese ? "ui-preview" : "macos/layouts-\(code)"
            try capture(panels, .light, name)
        }
    }

    // Exercise the segmented control in our own offscreen window, without UI scripting.
    private static func verifyPicker(_ view: SettingsView, store: AgentBarStore, disk: ConfigStore) throws {
        func controls(in view: NSView) -> [NSSegmentedControl] {
            if let control = view as? NSSegmentedControl { return [control] }
            return view.subviews.flatMap { controls(in: $0) }
        }
        let code = store.config.language.rawValue
        let settings = NSHostingView(rootView: view)
        let panel = NSHostingView(rootView: MenuBarPopoverView(store: store))
        let window = makeWindow(settings, .light)
        let menu = makeWindow(panel, .light)
        defer { window.orderOut(nil); menu.orderOut(nil) }
        layout(settings, window)
        layout(panel, menu)
        let height = panel.bounds.height
        guard let picker = controls(in: settings).first(where: {
            $0.segmentCount == 2 && $0.label(forSegment: 1) == PanelLayout.compactList.title
        }) else { preconditionFailure("Missing layout picker for \(code)") }
        precondition(picker.selectedSegment == 0 && disk.loadConfig().panelLayout == .dualColumn)
        for index in [1, 0] {
            let expected = PanelLayout.allCases[index]
            picker.selectedSegment = index
            let sent = picker.sendAction(picker.action, to: picker.target)
            layout(settings, window)
            layout(panel, menu)
            precondition(sent && store.config.panelLayout == expected && disk.loadConfig().panelLayout == expected)
            precondition(!store.isRefreshing && store.checkedAt.isEmpty)
            precondition(index == 1 ? panel.bounds.height < height : panel.bounds.height == height)
        }
        print("Layout picker verified", code)
    }

    static func sample(now: Date) -> [AgentQuotaSnapshot] {
        func snapshot(_ id: String, _ badge: String, _ windows: [QuotaWindow]) -> AgentQuotaSnapshot {
            let d = ProviderRegistry.builtInDescriptors.first { $0.id == id }!
            return AgentQuotaSnapshot(id: id, name: d.name, badge: badge, accentHex: d.accentHex,
                                      symbolName: d.symbolName, status: .active, windows: windows,
                                      sourceLabel: "示例数据", updatedAt: now, isInstalled: true)
        }
        func period(_ id: String, _ label: String, left: Double, minutes: Int) -> QuotaWindow {
            QuotaWindow(id: id, label: label, kind: .percentage(usedPercent: 100 - left),
                        resetsAt: now.addingTimeInterval(Double(minutes * 60 + 25)))
        }
        let start = Int(now.timeIntervalSince1970)
        let groups = AntigravityProvider.parseAgyUsageJSON("""
            {"groups":[
              {"name":"Gemini Models","buckets":[
                {"id":"g1","window":"5h","remaining_fraction":0.86,"reset_time":\(start + 238 * 60 + 25)},
                {"id":"g2","window":"weekly","remaining_fraction":0.54,"reset_time":\(start + 5 * 86400 + 148 * 60)}]},
              {"name":"Claude and GPT models","buckets":[
                {"id":"3p-5h","window":"5h","remaining_fraction":1},
                {"id":"3p-weekly","window":"weekly","remaining_fraction":0.08}]}
            ]}
            """, includeSupplemental: true)!
        return [
            snapshot("codex", "Plus", [period("codex-primary", "5 小时额度", left: 74, minutes: 153),
                                      period("codex-secondary", "周额度", left: 38, minutes: 4440)]),
            snapshot("claude-code", "订阅额度", [period("claude-5h", "5 小时额度", left: 61, minutes: 84),
                                              period("claude-week", "周额度", left: 82, minutes: 3060)]),
            snapshot("antigravity", "官方 CLI", groups)
        ]
    }

    private static func showRecovery(_ sample: AgentQuotaSnapshot, _ mode: AppAppearanceMode, _ name: String) throws {
        let theme = ThemePalette(colorScheme: mode.preferredColorScheme!)
        let provider = AntigravityProvider()
        var old = sample
        old.issue = "连接失败，请检查网络或代理。稍后自动重试。"
        old.recoveryAction = .openSettings(.credentials)
        let examples = [sample, provider.loginRequired(version: "1.6.4"), old]
        let view = HStack(alignment: .top, spacing: 16) {
            VStack(spacing: 10) {
                ForEach(examples.indices, id: \.self) { i in
                    AgentQuotaCardView(snapshot: examples[i], showUsed: false, theme: theme, onAction: { _ in })
                }
            }.frame(width: 312)
            VStack(spacing: 10) {
                QuotaDetails(snapshot: sample, checkedAt: sample.updatedAt, showUsed: false, busy: false, refresh: {})
                    .background(PanelSurface(theme: theme))
                AgentQuotaCardView(snapshot: provider.loginRequired(previous: old, version: "1.6.4"),
                                   showUsed: false, theme: theme, onAction: { _ in }).frame(width: 312)
            }
        }.padding(14).background(theme.settingsCanvas)
        try capture(view, mode, name)
    }

    private static func capture<V: View>(_ view: V, _ mode: AppAppearanceMode, _ name: String) throws {
        let host = NSHostingView(rootView: view.environment(\.locale, AppLanguage.current.locale)
            .environment(\.colorScheme, mode.preferredColorScheme!))
        let window = makeWindow(host, mode)
        _ = try render(host, window, name)
        window.orderOut(nil)
    }

    private static func makeWindow<V: View>(_ host: NSHostingView<V>, _ mode: AppAppearanceMode) -> NSWindow {
        let frame = NSRect(origin: .zero, size: host.fittingSize)
        let window = NSWindow(contentRect: frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.appearance = mode.nsAppearance
        window.contentView = host
        host.frame = frame
        return window
    }

    private static func layout<V: View>(_ host: NSHostingView<V>, _ window: NSWindow) {
        for _ in 0..<6 {
            host.layoutSubtreeIfNeeded()
            window.displayIfNeeded()
            RunLoop.current.run(until: Date().addingTimeInterval(0.018))
            let size = host.fittingSize
            if size != host.frame.size {
                window.setContentSize(size)
                host.frame = NSRect(origin: .zero, size: size)
            }
        }
        host.layoutSubtreeIfNeeded()
        window.displayIfNeeded()
    }

    private static func render<V: View>(_ host: NSHostingView<V>, _ window: NSWindow, _ name: String) throws -> NSImage {
        layout(host, window)
        let bitmap = host.bitmapImageRepForCachingDisplay(in: host.bounds)!
        host.cacheDisplay(in: host.bounds, to: bitmap)
        let path = output.appendingPathComponent(name + ".png")
        try bitmap.representation(using: .png, properties: [:])!.write(to: path)
        print(name, host.bounds.size)
        let image = NSImage(size: host.bounds.size)
        image.addRepresentation(bitmap)
        return image
    }
}

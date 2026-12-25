import AppKit
import SwiftUI
import UserNotifications

@main
enum AgentBarLauncher {
    static func main() {
        if CommandLine.arguments.contains("--diagnose") {
            Task.detached {
                await runDiagnostics()
                fflush(stdout)
                exit(0)
            }
            RunLoop.main.run()
            return
        }
        AgentBarApp.main()
    }

    private static func runDiagnostics() async {
        let store = ConfigStore.shared
        let config = store.loadConfig()
        AppLanguage.current = config.language
        let custom = store.loadCustomProviders()
        let selected = CommandLine.arguments.firstIndex(of: "--diagnose").flatMap {
            CommandLine.arguments.dropFirst($0 + 1).first
        }
        let providers = ProviderRegistry.activeProviders(config: config, customConfigs: custom)
            .filter { selected == nil || $0.descriptor.id == selected }
        guard !providers.isEmpty else {
            print(tr("未找到匹配的已启用平台。"))
            return
        }

        print("== " + tr("agentBar 本机诊断报告") + " ==")
        print(tr("外观主题") + " · " + config.appearanceMode.title)
        print(tr("自动隐藏未配置平台") + " · " + tr(config.hideUnconfiguredProviders ? "开启" : "关闭"))
        print(tr("代理配置") + " · " + tr(config.proxyURL.isEmpty ? "跟随系统默认代理" : "已配置"))
        print("")

        for provider in providers {
            let live = provider.descriptor.id == "antigravity" && (selected != nil || store.antigravityLoginPaused || store.hasLegacyLoginPause)
            let context = ProviderContext(config: config, store: store, bypassCache: live)
            let snap = await provider.fetch(context: context)
            switch snap.status {
            case .active:
                let items = snap.windows.map { win -> String in
                    let val = win.formattedPrimaryValue(showUsed: false)
                    let reset = QuotaTimeFormatter.resetDescription(for: win.resetsAt, windowLabel: win.label) ?? tr("无重置时间")
                    return "\(snap.usesBuiltInLabels ? tr(win.label) : win.label)=\(val)（\(reset)）"
                }.joined(separator: " | ")
                let state = snap.stale(at: Date(), interval: config.refreshIntervalMinutes) || snap.hasExpiredWindow(at: Date()) ? "待同步" : "已同步"
                print("[\(tr(state))] \(snap.panelName)（\(snap.panelBadge) · \(tr(snap.sourceLabel))）：\(items)")
                if let reason = snap.issue { print("  \(tr(reason))") }
            case .needsSetup(let hint, _):
                print("[\(tr("待接入"))] \(snap.panelName)（\(snap.panelBadge)）：\(tr(hint))")
            case .unavailable(let reason):
                print("[\(tr("未安装"))] \(snap.panelName)：\(tr(reason))")
            case .error(let msg):
                print("[\(tr("异常"))]   \(snap.panelName)：\(tr(msg))")
            }
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, UNUserNotificationCenterDelegate {
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .list]
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // 仅常驻顶部菜单栏，不占用程序坞（Dock）图标
        if Bundle.main.bundleIdentifier != nil { UNUserNotificationCenter.current().delegate = self }
        NSApp.setActivationPolicy(.accessory)
        NSApp.appearance = ConfigStore.shared.loadConfig().appearanceMode.nsAppearance
    }
}

struct AgentBarApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var store = AgentBarStore()
    private let menuBarIcon = MenuBarIconFactory.makeGaugeTemplateImage()

    var body: some Scene {
        MenuBarExtra {
            MenuBarPopoverView(store: store)
                .id(store.config.language)
                .environment(\.locale, store.config.language.locale)
                .preferredColorScheme(store.config.appearanceMode.preferredColorScheme)
        } label: {
            // 使用原型同款极简开口仪表盘 Template 图标
            Image(nsImage: menuBarIcon)
                .accessibilityLabel(store.menuHint)
                .help(store.menuHint)
        }
        .menuBarExtraStyle(.window)
    }
}

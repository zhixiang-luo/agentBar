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
        let custom = store.loadCustomProviders()
        let selected = CommandLine.arguments.firstIndex(of: "--diagnose").flatMap {
            CommandLine.arguments.dropFirst($0 + 1).first
        }
        let providers = ProviderRegistry.activeProviders(config: config, customConfigs: custom)
            .filter { selected == nil || $0.descriptor.id == selected }
        guard !providers.isEmpty else {
            print("未找到匹配的已启用平台。")
            return
        }

        print("== agentBar 本机诊断报告 ==")
        print("外观主题：\(config.appearanceMode.title)")
        print("自动隐藏未配置平台：\(config.hideUnconfiguredProviders ? "开启" : "关闭")")
        print("代理配置：\(config.proxyURL.isEmpty ? "跟随系统默认代理" : "已配置")")
        print("")

        for provider in providers {
            let live = provider.descriptor.id == "antigravity" && (selected != nil || store.antigravityLoginPaused || store.hasLegacyLoginPause)
            let context = ProviderContext(config: config, store: store, bypassCache: live)
            let snap = await provider.fetch(context: context)
            switch snap.status {
            case .active:
                let items = snap.windows.map { win -> String in
                    let val = win.formattedPrimaryValue(showUsed: false)
                    let reset = QuotaTimeFormatter.resetDescription(for: win.resetsAt, windowLabel: win.label) ?? "无重置时间"
                    return "\(win.label)=\(val)（\(reset)）"
                }.joined(separator: " | ")
                let state = snap.stale(at: Date(), interval: config.refreshIntervalMinutes) || snap.hasExpiredWindow(at: Date()) ? "待同步" : "已同步"
                print("[\(state)] \(snap.name)（\(snap.badge) · \(snap.sourceLabel)）：\(items)")
                if let reason = snap.issue { print("  \(reason)") }
            case .needsSetup(let hint, _):
                print("[待接入] \(snap.name)（\(snap.badge)）：\(hint)")
            case .unavailable(let reason):
                print("[未安装] \(snap.name)：\(reason)")
            case .error(let msg):
                print("[异常]   \(snap.name)：\(msg)")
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

import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    static let shared = SettingsWindowController()

    private var window: NSWindow?
    private var viewModel: SettingsViewModel?

    func open(store: AgentBarStore, initialTab: SettingsTab = .providers) {
        if let existing = window, let viewModel {
            if !existing.isVisible {
                viewModel.credentialDraft = store.config
                viewModel.deepseekTestMessage = nil
                viewModel.usage.revision += 1
            }
            viewModel.selectedTab = initialTab
            applyAppearance(store.config.appearanceMode)
            existing.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            return
        }

        let vm = SettingsViewModel(selectedTab: initialTab)
        vm.credentialDraft = store.config
        self.viewModel = vm

        let rootView = SettingsView(store: store, viewModel: vm)
        let hosting = NSHostingController(rootView: rootView)

        let newWindow = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 560, height: 520),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        newWindow.delegate = self
        newWindow.title = tr("agentBar 设置")
        newWindow.titlebarAppearsTransparent = true
        newWindow.appearance = store.config.appearanceMode.nsAppearance
        newWindow.isReleasedWhenClosed = false
        newWindow.center()
        newWindow.contentViewController = hosting

        self.window = newWindow
        newWindow.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func windowWillClose(_ notification: Notification) {
        // The window is retained between openings. Remove the usage task when it closes.
        viewModel?.selectedTab = .providers
        viewModel?.detailID = nil
        viewModel?.credentialDraft = .default
        viewModel?.deepseekTestMessage = nil
    }

    func updateTitle() {
        window?.title = tr("agentBar 设置")
    }

    func applyAppearance(_ mode: AppAppearanceMode) {
        window?.appearance = mode.nsAppearance
    }
}

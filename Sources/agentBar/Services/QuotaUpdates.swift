import Foundation
import UserNotifications

/// Observe the directory because atomic writes replace the file's inode.
final class CacheWatcher {
    private let source: DispatchSourceFileSystemObject
    private var pending: DispatchWorkItem?

    init?(directory: URL, names: [String: String]? = nil, changed: @escaping (Set<String>) -> Void) {
        let watched = names ?? Dictionary(uniqueKeysWithValues: ProviderRegistry.builtInDescriptors.map { ($0.id, $0.id + ".json") })
        let fd = open(directory.path, O_EVTONLY)
        guard fd >= 0 else { return nil }
        source = DispatchSource.makeFileSystemObjectSource(fileDescriptor: fd, eventMask: [.write, .rename], queue: .main)
        func fingerprints() -> [String: Date] {
            var entries: [String: Date] = [:]
            for (id, name) in watched {
                let url = directory.appendingPathComponent(name)
                entries[id] = try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate
            }
            return entries
        }
        var current = fingerprints()
        source.setCancelHandler { close(fd) }
        source.setEventHandler { [weak self] in
            self?.pending?.cancel()
            let work = DispatchWorkItem {
                let latest = fingerprints()
                let ids = Set(current.keys).union(latest.keys).filter { current[$0] != latest[$0] }
                current = latest
                if !ids.isEmpty { changed(ids) }
            }
            self?.pending = work
            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(350), execute: work)
        }
        source.resume()
    }

    deinit {
        pending?.cancel()
        source.cancel()
    }
}

enum QuotaAlerts {
    static func authorize() async -> Bool {
        guard Bundle.main.bundleIdentifier != nil else { return false }
        return (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])) == true
    }

    static func candidates(_ snap: AgentQuotaSnapshot, now: Date, interval: Int) -> [(String, QuotaWindow)] {
        guard snap.status == .active, !snap.stale(at: now, interval: interval) else { return [] }
        return snap.panelWindows.compactMap { win in
            guard case .percentage(let used) = win.kind, (80...100).contains(used),
                  let end = win.resetsAt, end > now else { return nil }
            let key = [snap.id, snap.accountKey ?? "", win.id, String(end.timeIntervalSince1970.rounded())].joined(separator: "|")
            return (key, win)
        }
    }

    @MainActor static func notify(_ snap: AgentQuotaSnapshot, now: Date, interval: Int) {
        guard Bundle.main.bundleIdentifier != nil else { return }
        let defaults = UserDefaults.standard
        let key = "sentQuotaWindows"
        var sent = (defaults.dictionary(forKey: key) as? [String: Double] ?? [:]).filter { $0.value > now.timeIntervalSince1970 }
        let new = candidates(snap, now: now, interval: interval).filter { sent[$0.0] == nil }
        guard !new.isEmpty else { return }
        for (id, win) in new { sent[id] = win.resetsAt?.timeIntervalSince1970 }
        defaults.set(sent, forKey: key)
        let content = UNMutableNotificationContent()
        content.title = tr("{0} 额度提醒", snap.panelName)
        content.body = new.map { "\(snap.usesBuiltInLabels ? tr($0.1.label) : $0.1.label) \($0.1.formattedPrimaryValue(showUsed: false, now: now))" }.joined(separator: " · ")
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request) { error in
            if error != nil {
                DispatchQueue.main.async {
                    var state = UserDefaults.standard.dictionary(forKey: key) ?? [:]
                    for (id, _) in new { state[id] = nil }
                    UserDefaults.standard.set(state, forKey: key)
                }
            }
        }
    }
}

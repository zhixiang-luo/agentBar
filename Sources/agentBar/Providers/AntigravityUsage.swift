import CoreFoundation
import Foundation

extension AntigravityProvider {
    private typealias AgyObject = [String: Any]

    /// agy usage --json 可能返回命令结果或直接返回额度摘要。错误响应中的旧读数不能当成新额度。
    static func parseAgyUsageJSON(_ raw: String, includeSupplemental: Bool = false) -> [QuotaWindow]? {
        let data = Data(raw.utf8)
        guard let root = try? JSONSerialization.jsonObject(with: data) as? AgyObject else { return nil }
        if let status = root["status"], status as? String != "SUCCESS" { return nil }
        if let code = root["code"], !["0", "ok", "success"].contains(String(describing: code).lowercased()) { return nil }

        let payload: AgyObject
        if let command = root["command"] {
            guard let command = command as? AgyObject, command["name"] as? String == "usage",
                  root["status"] as? String == "SUCCESS", let body = command["data"] as? AgyObject else { return nil }
            payload = body
        } else {
            payload = root["response"] as? AgyObject ?? root["summary"] as? AgyObject ?? root["data"] as? AgyObject ?? root
        }

        if let groups = payload["groups"] as? [Any] {
            let models = groups.compactMap { $0 as? AgyObject }.filter { $0["disabled"] as? Bool != true }
            var windows = groupedWindows(models.filter { !isThirdPartyGroup($0) }, supplemental: false)
            if includeSupplemental {
                windows += groupedWindows(models.filter(isThirdPartyGroup), supplemental: true)
            }
            return windows.isEmpty ? nil : windows
        }

        // 保留 agentBar 标准交换格式和旧版扁平返回格式。
        if let entries = root["windows"] as? [AgyObject],
           let standard = try? JSONDecoder().decode(StandardQuotaPayload.self, from: data),
           standard.windows.count == entries.count {
            let windows = standard.windows.enumerated().compactMap { index, item -> QuotaWindow? in
                guard !excluded(entries[index]), let row = item.toQuotaWindow(index: index) else { return nil }
                return QuotaWindow(id: row.id, label: row.label, kind: row.kind, resetsAt: validReset(row.resetsAt), detail: row.detail)
            }
            return windows.isEmpty ? nil : windows
        }
        var windows: [QuotaWindow] = []
        let aliases = [
            ["five_hour", "fiveHour", "session", "primary"],
            ["seven_day", "sevenDay", "weekly", "secondary"],
            ["all", "total", "overall", "monthly"]
        ]
        for (index, keys) in aliases.enumerated() {
            for key in keys {
                guard let bucket = payload[key] as? AgyObject,
                      let row = buildWindow(bucket, label: windowName(key), id: "agy-\(index)") else { continue }
                windows.append(row)
                break
            }
        }
        for key in ["quotas", "models", "buckets"] {
            guard let list = payload[key] as? [Any] else { continue }
            for (index, value) in list.enumerated() {
                guard let item = value as? AgyObject else { continue }
                let label = text(item, "label", "displayName", "display_name", "name", "model", "window") ?? "全部额度"
                if let row = buildWindow(item, label: windowName(label), id: "agy-\(key)-\(index)") { windows.append(row) }
            }
        }
        return windows.isEmpty ? nil : windows
    }

    private static func groupedWindows(_ groups: [AgyObject], supplemental: Bool) -> [QuotaWindow] {
        var rows: [QuotaWindow] = []
        var ids = Set<String>()
        for (index, group) in groups.enumerated() {
            guard let buckets = group["buckets"] as? [Any] else { continue }
            let name = text(group, "displayName", "display_name", "name") ?? "模型组 \(index + 1)"
            let title = groupTitle(name: name, description: group["description"] as? String)
            let groupID = text(group, "groupId", "group_id", "id") ?? name
            var ranked: [(rank: Int, row: QuotaWindow)] = []
            for case let bucket as AgyObject in buckets {
                let bucketID = text(bucket, "bucketId", "bucket_id", "id")
                let display = text(bucket, "displayName", "display_name", "name")
                let key = text(bucket, "window") ?? display ?? bucketID ?? "全部额度"
                let window = windowName(key, fallback: display)
                let label = supplemental || groups.count > 1 ? "\(title) · \(window)" : window
                // 不同模型组可能复用同一 bucket ID，不能合并提醒或在 SwiftUI 中覆盖另一行。
                let prefix = supplemental ? "agy-extra-" : "agy-main-"
                let id = prefix + "\(groupID)-\(bucketID ?? key)"
                guard let row = buildWindow(bucket, label: label, id: id, supplemental: supplemental, modelGroup: title),
                      ids.insert(id).inserted else { continue }
                ranked.append((window == "5 小时额度" ? 0 : window == "周额度" ? 1 : 2, row))
            }
            rows += ranked.sorted { $0.rank < $1.rank }.map(\.row)
        }
        return rows
    }

    private static func groupTitle(name: String, description: String?) -> String {
        if name.lowercased() == "gemini models" { return "Gemini" }
        guard isThirdParty(name) else { return name }
        var models = name.lowercased()
        if let description = description?.lowercased(), let list = description.range(of: "models within this group:") {
            let reported = String(description[list.upperBound...])
            if reported.contains("claude") || reported.contains("gpt") { models = reported }
        }
        if models.contains("claude") { return models.contains("gpt") ? "Claude / GPT" : "Claude" }
        return models.contains("gpt") ? "GPT" : "第三方模型"
    }

    private static func buildWindow(_ bucket: AgyObject, label: String, id: String, supplemental: Bool = false,
                                    modelGroup: String? = nil) -> QuotaWindow? {
        guard bucket["disabled"] as? Bool != true, supplemental || !isThirdPartyGroup(bucket) else { return nil }
        let used: Double
        if let value = number(bucket["used_percentage"] ?? bucket["usedPercent"] ?? bucket["used_percent"]) {
            used = value
        } else if let value = number(bucket["remaining_percentage"] ?? bucket["remainingPercent"] ?? bucket["remaining_percent"]) {
            used = 100 - value
        } else {
            let remaining = bucket["remaining"] as? AgyObject
            let nested = remaining?["remainingFraction"] ?? remaining?["remaining_fraction"]
            let tagged = remaining?["case"] as? String == "remainingFraction" ? remaining?["value"] : nil
            guard let fraction = number(bucket["remainingFraction"] ?? bucket["remaining_fraction"] ?? nested ?? tagged),
                  (0...1).contains(fraction) else { return nil }
            used = (1 - fraction) * 100
        }
        guard (0...100).contains(used) else { return nil }
        let reset = bucket["resetTime"] ?? bucket["reset_time"] ?? bucket["resets_at"] ?? bucket["resetsAt"] ?? bucket["reset_at"]
        let date = StandardQuotaPayload.WindowItem.parseDate(epoch: number(reset), iso: reset as? String)
        return QuotaWindow(id: id, label: label, kind: .percentage(usedPercent: used), resetsAt: validReset(date),
                           modelGroup: modelGroup)
    }

    private static func validReset(_ date: Date?) -> Date? {
        guard let date, date.timeIntervalSince1970 > 0 else { return nil }
        return date
    }

    private static func windowName(_ key: String, fallback: String? = nil) -> String {
        let name = (key + " " + (fallback ?? "")).lowercased()
        if ["5h", "5-hour", "five_hour", "five hour", "fivehour", "session", "primary"].contains(where: name.contains) { return "5 小时额度" }
        if ["week", "7d", "seven_day", "sevenday", "secondary"].contains(where: name.contains) { return "周额度" }
        if name.contains("month") || name.contains("30d") { return "月度额度" }
        if ["all", "total", "credit"].contains(where: name.contains) { return "全部额度" }
        return key
    }

    private static func excluded(_ entry: AgyObject) -> Bool {
        entry["disabled"] as? Bool == true || isThirdPartyGroup(entry)
    }

    private static func isThirdPartyGroup(_ entry: AgyObject) -> Bool {
        let keys = ["displayName", "display_name", "name", "model", "label", "id", "bucketId", "bucket_id", "groupId", "group_id"]
        return keys.compactMap { entry[$0] as? String }.contains(where: isThirdParty)
    }

    private static func isThirdParty(_ name: String) -> Bool {
        let lower = name.lowercased()
        return lower.contains("claude") || lower.contains("gpt") || lower == "3p" || lower.hasPrefix("3p-")
    }

    private static func text(_ entry: AgyObject, _ keys: String...) -> String? {
        for key in keys {
            if let value = (entry[key] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines), !value.isEmpty { return value }
        }
        return nil
    }

    private static func number(_ value: Any?) -> Double? {
        // JSONSerialization 会把 true 和 false 桥接为 NSNumber，不能把它们当成满额或用尽。
        if let n = value as? NSNumber, CFGetTypeID(n) != CFBooleanGetTypeID(), n.doubleValue.isFinite { return n.doubleValue }
        if let s = value as? String, let n = Double(s), n.isFinite { return n }
        return nil
    }
}

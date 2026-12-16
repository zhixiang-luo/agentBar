import CryptoKit
import Foundation

enum UsageProvider: String, CaseIterable, Identifiable {
    case codex, claude
    var id: String { rawValue }
    var name: String { self == .codex ? "Codex" : "Claude Code" }
}

struct TokenCounts: Equatable {
    var input: Int64 = 0
    var output: Int64 = 0
    var cached: Int64 = 0
    var written: Int64 = 0
    var total: Int64 { input + output }

    static func + (a: Self, b: Self) -> Self {
        Self(input: a.input + b.input, output: a.output + b.output,
             cached: a.cached + b.cached, written: a.written + b.written)
    }

    static func - (a: Self, b: Self) -> Self {
        Self(input: max(0, a.input - b.input), output: max(0, a.output - b.output),
             cached: max(0, a.cached - b.cached), written: max(0, a.written - b.written))
    }

    // Codex 的 input_tokens 已含缓存，Claude 单独报告读取与写入。
    static func parse(_ json: [String: Any]?, provider: UsageProvider) -> Self? {
        guard let json else { return nil }
        func count(_ key: String) -> Int64? {
            guard let n = (json[key] as? NSNumber)?.int64Value, (0...1_000_000_000_000).contains(n) else { return nil }
            return n
        }
        guard let input = count("input_tokens"), let output = count("output_tokens") else { return nil }
        if provider == .claude {
            let read = count("cache_read_input_tokens") ?? 0
            let write = count("cache_creation_input_tokens") ?? 0
            return Self(input: input + read + write, output: output, cached: read, written: write)
        }
        return Self(input: input, output: output, cached: count("cached_input_tokens") ?? 0,
                    written: count("cache_write_input_tokens") ?? 0)
    }
}

struct UsageReport {
    typealias Models = [String: TokenCounts]
    var days: [Date: [UsageProvider: Models]] = [:]
    var unreadable = Set<UsageProvider>()
    var missing = Set<UsageProvider>()
    var incomplete = Set<UsageProvider>()
    var asOf = Date()
    var bytesRead: Int64 = 0

    func models(_ provider: UsageProvider, on dates: [Date]) -> Models {
        dates.reduce(into: Models()) { result, date in
            if let counts = days[date]?[provider] { result.merge(counts, uniquingKeysWith: +) }
        }
    }

    func totals(_ provider: UsageProvider, on dates: [Date]) -> TokenCounts? {
        let values = models(provider, on: dates).values
        return values.isEmpty ? nil : values.reduce(TokenCounts(), +)
    }
}

// 仅在使用量页打开时运行。跨次扫描复用内存中的字节位置，不把聊天记录或索引落盘。
actor TokenUsageScanner {
    private struct Event {
        let time: Date
        let model: String
        let counts: TokenCounts
    }

    private struct Cursor {
        var inode: UInt64
        var modified = Date.distantPast
        var size: UInt64 = 0
        var offset: UInt64 = 0
        var suffix: SHA256.Digest?
        var events: [String: Event] = [:]
        var model = "未知模型"
        var session: String
        var previous: TokenCounts?
        var inherited = false
        var incomplete = false
    }

    private let roots: [UsageProvider: [URL]]
    private var files: [URL: Cursor] = [:]
    private let fractional: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter
    }()
    private let standard = ISO8601DateFormatter()

    init(home: URL = FileManager.default.homeDirectoryForCurrentUser) {
        roots = [
            .codex: [home.appendingPathComponent(".codex/sessions"), home.appendingPathComponent(".codex/archived_sessions")],
            .claude: [home.appendingPathComponent(".claude/projects")]
        ]
    }

    func scan(now: Date = Date(), calendar: Calendar = .current) throws -> UsageReport {
        var report = UsageReport(asOf: now)
        let fm = FileManager.default
        let start = calendar.date(byAdding: .day, value: -29, to: calendar.startOfDay(for: now))!
        var retained = Set<URL>()
        for provider in UsageProvider.allCases {
            var records: [String: Event] = [:]
            var foundDirectory = false
            for root in roots[provider] ?? [] {
                guard fm.fileExists(atPath: root.path) else { continue }
                foundDirectory = true
                var failed = false
                guard let list = fm.enumerator(
                    at: root, includingPropertiesForKeys: [.isRegularFileKey, .isSymbolicLinkKey, .contentModificationDateKey],
                    options: [.skipsHiddenFiles, .skipsPackageDescendants],
                    errorHandler: { _, _ in failed = true; return true }
                ) else { report.unreadable.insert(provider); continue }
                for case let url as URL in list where url.pathExtension == "jsonl" {
                    try Task.checkCancellation()
                    do {
                        let attrs = try url.resourceValues(forKeys: [.isRegularFileKey, .isSymbolicLinkKey, .contentModificationDateKey])
                        guard attrs.isRegularFile == true, attrs.isSymbolicLink != true,
                              (attrs.contentModificationDate ?? now) >= start else { continue }
                        retained.insert(url)
                        let cursor = try read(url: url, provider: provider, bytesRead: &report.bytesRead)
                        files[url] = cursor
                        if cursor.incomplete { report.incomplete.insert(provider) }
                        for (key, event) in cursor.events where event.time >= start && event.time <= now {
                            // 同一对话在归档、复制或流式输出后可能重复出现。
                            if let old = records[key], old.counts.total >= event.counts.total { continue }
                            records[key] = event
                        }
                    } catch is CancellationError { throw CancellationError() }
                    catch { report.unreadable.insert(provider) }
                }
                if failed { report.unreadable.insert(provider) }
            }
            if !foundDirectory { report.missing.insert(provider) }
            for event in records.values {
                let day = calendar.startOfDay(for: event.time)
                let prior = report.days[day]?[provider]?[event.model] ?? TokenCounts()
                report.days[day, default: [:]][provider, default: [:]][event.model] = prior + event.counts
            }
        }
        files = files.filter { retained.contains($0.key) }
        return report
    }

    private func read(url: URL, provider: UsageProvider, bytesRead: inout Int64) throws -> Cursor {
        let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
        let inode = (attrs[.systemFileNumber] as? NSNumber)?.uint64Value ?? 0
        let size = (attrs[.size] as? NSNumber)?.uint64Value ?? 0
        let modified = attrs[.modificationDate] as? Date ?? .distantPast
        let fresh = Cursor(inode: inode, session: String(inode))
        var cursor = files[url] ?? fresh
        if cursor.inode == inode && cursor.size == size && cursor.modified == modified { return cursor }

        let handle = try FileHandle(forReadingFrom: url)
        defer { try? handle.close() }
        func fingerprint(_ offset: UInt64) throws -> SHA256.Digest {
            let length = min(offset, 256)
            try handle.seek(toOffset: offset - length)
            return SHA256.hash(data: try handle.read(upToCount: Int(length)) ?? Data())
        }
        if cursor.inode != inode || size <= cursor.size {
            cursor = fresh
        } else if cursor.offset > 0, try fingerprint(cursor.offset) != cursor.suffix {
            cursor = fresh
        }
        try handle.seek(toOffset: cursor.offset)
        var position = cursor.offset
        var buffer = Data()
        var skipping = false
        while position < size {
            try Task.checkCancellation()
            guard let chunk = try handle.read(upToCount: Int(min(size - position, 256 * 1024))), !chunk.isEmpty else { break }
            bytesRead += Int64(chunk.count)
            var from = chunk.startIndex
            // Search contiguous blocks in native code. Avoid copying long responses and tool output.
            while let newline = chunk.withUnsafeBytes({ raw -> Int? in
                guard from < raw.count, let base = raw.baseAddress,
                      let next = memchr(base.advanced(by: from), 10, raw.count - from) else { return nil }
                return base.distance(to: UnsafeRawPointer(next))
            }) {
                if !skipping {
                    if buffer.isEmpty {
                        parse(chunk[from..<newline], provider: provider, cursor: &cursor)
                    } else {
                        buffer.append(chunk[from..<newline])
                        parse(buffer, provider: provider, cursor: &cursor)
                        buffer = Data()
                    }
                }
                skipping = false
                from = newline + 1
                cursor.offset = position + UInt64(from)
            }
            if !skipping, from < chunk.endIndex {
                buffer.append(chunk[from...])
                if provider == .codex && buffer.prefix(512).range(of: Self.responseItem) != nil {
                    // response_item is content, never an event_msg/token_count record.
                    skipping = true
                    buffer = Data()
                } else if buffer.count > 16 * 1024 * 1024 {
                    skipping = true
                    cursor.incomplete = true
                    buffer = Data()
                }
            }
            position += UInt64(chunk.count)
        }
        // 尚未换行的尾行下次重读，避免把写入一半的 JSON 永久跳过。
        if !buffer.isEmpty, (try? JSONSerialization.jsonObject(with: buffer)) != nil {
            parse(buffer, provider: provider, cursor: &cursor)
            cursor.offset = position
        }
        cursor.size = position
        cursor.modified = modified
        if cursor.offset > 0 { cursor.suffix = try fingerprint(cursor.offset) }
        return cursor
    }

    private static let responseItem = Data("\"type\":\"response_item\"".utf8)
    private static let keywords = ["\"token_count\"", "\"session_meta\"", "\"turn_context\"", "\"usage\""].map { Data($0.utf8) }

    private func parse(_ line: Data, provider: UsageProvider, cursor: inout Cursor) {
        if provider == .codex {
            let start = line.prefix(512)
            guard start.range(of: Self.responseItem) == nil,
                  Self.keywords.prefix(3).contains(where: { line.range(of: $0) != nil }) else { return }
        } else {
            guard line.range(of: Self.keywords[3]) != nil else { return }
        }
        guard let json = try? JSONSerialization.jsonObject(with: line) as? [String: Any] else {
            cursor.incomplete = true
            return
        }
        func date() -> Date? {
            guard let ts = json["timestamp"] as? String else { return nil }
            return fractional.date(from: ts) ?? standard.date(from: ts)
        }
        func model(_ raw: Any?) -> String {
            guard let name = raw as? String, !name.isEmpty else { return "未知模型" }
            return String(name.prefix(80))
        }
        if provider == .claude {
            guard json["type"] as? String == "assistant", let msg = json["message"] as? [String: Any],
                  let usage = msg["usage"] as? [String: Any] else { return }
            guard let counts = TokenCounts.parse(usage, provider: .claude), let time = date(),
                  let id = msg["id"] as? String, !id.isEmpty else { cursor.incomplete = true; return }
            let request = (json["requestId"] ?? json["request_id"]) as? String ?? ""
            let key = id + "|" + request
            if let prior = cursor.events[key], prior.counts.total >= counts.total { return }
            cursor.events[key] = Event(time: time, model: model(msg["model"]), counts: counts)
            return
        }
        guard let payload = json["payload"] as? [String: Any] else { return }
        switch json["type"] as? String {
        case "session_meta":
            if let id = payload["id"] as? String { cursor.session = id }
            cursor.inherited = payload["forked_from_id"] is String || payload["history_base"] is [String: Any]
        case "turn_context":
            cursor.model = model(payload["model"])
        case "event_msg":
            guard payload["type"] as? String == "token_count", let info = payload["info"] as? [String: Any],
                  let time = date() else { return }
            let last = TokenCounts.parse(info["last_token_usage"] as? [String: Any], provider: .codex)
            let counts: TokenCounts
            let key: String
            if let total = TokenCounts.parse(info["total_token_usage"] as? [String: Any], provider: .codex) {
                key = "\(cursor.session)|\(total.input)|\(total.output)"
                let previous = cursor.previous
                cursor.previous = total
                if let previous, total.input >= previous.input && total.output >= previous.output {
                    guard total != previous else { return }
                    counts = total - previous
                } else if previous != nil || cursor.inherited {
                    // 分支初始累计值可能继承父会话，只计入可归属本次的增量。
                    guard let last else { cursor.incomplete = true; return }
                    counts = last
                } else {
                    counts = total
                }
            } else if let last {
                key = "\(cursor.session)|\(time.timeIntervalSince1970)|\(last.input)|\(last.output)"
                counts = last
            } else { cursor.incomplete = true; return }
            if cursor.events[key] == nil {
                cursor.events[key] = Event(time: time, model: cursor.model, counts: counts)
            }
        default: break
        }
    }
}

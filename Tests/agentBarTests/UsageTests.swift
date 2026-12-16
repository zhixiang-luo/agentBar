import Foundation
import Testing
@testable import agentBar

private struct Fixture {
    let home = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    let now = Date(timeIntervalSince1970: 1_765_800_000)
    var calendar: Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(secondsFromGMT: 0)!
        return c
    }
    var day: Date { calendar.startOfDay(for: now) }

    @discardableResult func write(_ path: String, _ content: String) throws -> URL {
        let url = home.appendingPathComponent(path)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(content.utf8).write(to: url, options: .atomic)
        try FileManager.default.setAttributes([.modificationDate: now], ofItemAtPath: url.path)
        return url
    }

    func append(_ url: URL, _ content: String) throws {
        let file = try FileHandle(forWritingTo: url)
        defer { try? file.close() }
        try file.seekToEnd()
        try file.write(contentsOf: Data(content.utf8))
    }
    func cleanup() { try? FileManager.default.removeItem(at: home) }
    func codex(_ input: Int, _ output: Int, time: Date? = nil, last: Int? = nil) -> String {
        var info: [String: Any] = ["total_token_usage": ["input_tokens": input, "output_tokens": output, "cached_input_tokens": input/2]]
        if let last { info["last_token_usage"] = ["input_tokens": last, "output_tokens": 2] }
        let event: [String: Any] = [
            "type": "event_msg", "timestamp": ISO8601DateFormatter().string(from: time ?? now),
            "payload": ["type": "token_count", "info": info]
        ]
        return String(decoding: try! JSONSerialization.data(withJSONObject: event), as: UTF8.self) + "\n"
    }
    func claude(_ output: Int, id: String = "a") -> String {
        let ts = ISO8601DateFormatter().string(from: now)
        return """
        {"type":"assistant","timestamp":"\(ts)","requestId":"req","message":{"id":"\(id)","model":"sonnet","usage":{"input_tokens":8,"cache_read_input_tokens":11,"cache_creation_input_tokens":2,"output_tokens":\(output)}}}

        """
    }
}

@Test("Codex 累计值按增量分日和模型，归档、重复事件及输入缓存不重复累加")
func usageDeltaAndArchive() async throws {
    let f = Fixture()
    defer { f.cleanup() }
    let meta = #"{"type":"session_meta","payload":{"id":"s"}}"# + "\n"
    let a = #"{"type":"turn_context","payload":{"model":"A"}}"# + "\n"
    let b = #"{"type":"turn_context","payload":{"model":"B"}}"# + "\n"
    let first = meta + a + f.codex(100, 40, time: f.day.addingTimeInterval(-1))
    let file = try f.write(".codex/sessions/active.jsonl", first + f.codex(110, 44) + f.codex(110, 44))
    try f.write(".codex/archived_sessions/copy.jsonl", first)
    let scanner = TokenUsageScanner(home: f.home)
    let report = try await scanner.scan(now: f.now, calendar: f.calendar)
    #expect(report.missing == [.claude])
    #expect(report.totals(.claude, on: [f.day]) == nil)
    #expect(report.models(.codex, on: [f.day])["A"] == TokenCounts(input: 10, output: 4, cached: 5))
    #expect(report.totals(.codex, on: Array(report.days.keys))?.total == 154)
    let warm = try await scanner.scan(now: f.now, calendar: f.calendar)
    #expect(warm.bytesRead == 0)
    let append = b + f.codex(122, 46)
    try f.append(file, append)
    let updated = try await scanner.scan(now: f.now, calendar: f.calendar)
    #expect(updated.bytesRead == Int64(append.utf8.count))
    #expect(updated.models(.codex, on: [f.day])["B"]?.total == 14)
    #expect(updated.totals(.codex, on: [f.day])?.total == 28)
}

@Test("Claude 流式响应与项目副本按消息去重，单列缓存只增加一次")
func claudeUsageAndTruncatedTail() async throws {
    let f = Fixture()
    defer { f.cleanup() }
    let partial = f.claude(6, id: "b")
    let url = try f.write(".claude/projects/project/a.jsonl", f.claude(1) + f.claude(9) + String(partial.prefix(18)))
    try f.write(".claude/projects/project/subagents/copy.jsonl", f.claude(9))
    let scanner = TokenUsageScanner(home: f.home)
    let first = try await scanner.scan(now: f.now, calendar: f.calendar)
    #expect(first.totals(.claude, on: [f.day]) == TokenCounts(input: 21, output: 9, cached: 11, written: 2))
    try f.append(url, String(partial.dropFirst(18)))
    let more = try await scanner.scan(now: f.now, calendar: f.calendar)
    #expect(more.totals(.claude, on: [f.day])?.total == 57)
    try f.write(".claude/projects/project/a.jsonl", f.claude(2, id: "c"))
    let replaced = try await scanner.scan(now: f.now, calendar: f.calendar)
    #expect(replaced.totals(.claude, on: [f.day])?.total == 53)
}

@Test("分支不继承父会话累计，明确的零和缺数据分开处理")
func forkUsage() async throws {
    let f = Fixture()
    defer { f.cleanup() }
    let fork = #"{"type":"session_meta","payload":{"id":"child","forked_from_id":"root"}}"# + "\n"
    try f.write(".codex/sessions/a.jsonl", fork + f.codex(500, 100, last: 3) + f.codex(520, 102))
    try f.write(".codex/sessions/b.jsonl", f.codex(0, 0, time: f.day.addingTimeInterval(-1)))
    try f.write(".codex/sessions/c.jsonl", f.codex(80, 50, time: f.day.addingTimeInterval(-30*86400)))
    let scanner = TokenUsageScanner(home: f.home)
    let report = try await scanner.scan(now: f.now, calendar: f.calendar)
    #expect(report.totals(.codex, on: [f.day])?.total == 27)
    #expect(report.totals(.codex, on: [f.day.addingTimeInterval(-86400)])?.total == 0)
    #expect(report.days.count == 2)
}

@Test("时区改变时用现有索引按新自然日重新分组")
func timezoneRecalculation() async throws {
    let f = Fixture()
    defer { f.cleanup() }
    try f.write(".codex/sessions/a.jsonl", f.codex(9, 2, time: f.day.addingTimeInterval(-3_600)))
    let scanner = TokenUsageScanner(home: f.home)
    _ = try await scanner.scan(now: f.now, calendar: f.calendar)
    var calendar = f.calendar
    calendar.timeZone = TimeZone(secondsFromGMT: 8*3600)!
    let next = try await scanner.scan(now: f.now, calendar: calendar)
    #expect(next.bytesRead == 0)
    #expect(next.totals(.codex, on: [calendar.startOfDay(for: f.day)])?.total == 11)
}

@Test("超大工具响应不保存也不误报缺失，后续用量和未换行的完整尾行仍可解析")
func oversizedNonUsageResponse() async throws {
    let f = Fixture()
    defer { f.cleanup() }
    let content = #"{"type":"response_item","payload":{"text":""# + String(repeating: "x", count: 17 * 1024 * 1024) + "\"}}\n"
    try f.write(".codex/sessions/large.jsonl", content + String(f.codex(30, 7).dropLast()))
    let report = try await TokenUsageScanner(home: f.home).scan(now: f.now, calendar: f.calendar)
    #expect(report.totals(.codex, on: [f.day])?.total == 37)
    #expect(report.incomplete.isEmpty)
}

@Test("关闭统计后丢弃当前报告、选择和索引")
@MainActor func disablingUsage() async throws {
    let f = Fixture()
    defer { f.cleanup() }
    try f.write(".codex/sessions/test.jsonl", f.codex(30, 7, time: Date()))
    let vm = TokenUsageViewModel(scanner: TokenUsageScanner(home: f.home))
    await vm.load()
    #expect(vm.report != nil)
    vm.selectedDay = Date()
    vm.expanded = .codex
    vm.reset()
    #expect(vm.report == nil && vm.selectedDay == nil && vm.expanded == nil && !vm.loading)
}

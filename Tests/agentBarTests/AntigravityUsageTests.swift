import Foundation
import Testing
@testable import agentBar

struct AntigravityUsageTests {
    @Test("相同周期和 ID 的模型组独立显示，保留细分模型名并排除第三方")
    func separateGroups() throws {
        let raw = """
        {"status":"SUCCESS","command":{"name":"usage","data":{"groups":[
          {"display_name":"Gemini Models","buckets":[
            {"bucket_id":"week","window":"weekly","remaining":{"remaining_fraction":0.75}},
            {"bucket_id":"short","display_name":"Five Hour Limit","remaining":{"case":"remainingFraction","value":0.25}}
          ]},
          {"displayName":"Gemini 4 Argon","buckets":[
            {"bucketId":"week","displayName":"Weekly Limit","remaining":{"remainingFraction":0}}
          ]},
          {"displayName":"Claude and GPT models","buckets":[{"window":"weekly","remainingFraction":0.5}]}
        ]}}}
        """
        let rows = try #require(AntigravityProvider.parseAgyUsageJSON(raw))
        #expect(rows.map(\.label) == ["Gemini · 5 小时额度", "Gemini · 周额度", "Gemini 4 Argon · 周额度"])
        #expect(rows.map(\.remainingPercent) == [25, 75, 0])
        #expect(Set(rows.map(\.id)).count == 3)
        #expect(AntigravityProvider.parseAgyUsageJSON(raw)?.map(\.id) == rows.map(\.id))
    }

    @Test("无效重置时间不覆盖有效百分比，保留含毫秒的重置时间")
    func resetDates() throws {
        let raw = """
        {"code":"OK","summary":{"groups":[{"name":"Gemini Models","buckets":[
          {"id":"a","window":"weekly","remaining_fraction":1,"reset_time":"1970-01-01T00:00:00Z"},
          {"id":"b","window":"weekly","remaining_fraction":1,"reset_time":"1969-12-31T23:59:59Z"},
          {"id":"c","window":"weekly","remaining_fraction":1,"reset_time":"broken"},
          {"id":"d","window":"weekly","remaining_fraction":1,"resetTime":"2027-01-01T00:00:00.250Z"}
        ]}]}}
        """
        let rows = try #require(AntigravityProvider.parseAgyUsageJSON(raw))
        #expect(rows.count == 4)
        #expect(rows.compactMap(\.resetsAt) == [Date(timeIntervalSince1970: 1_798_761_600.25)])
    }

    @Test("拒绝错误或无关的命令响应，避免把错误附带的旧数据当成新额度")
    func failedResponses() {
        let payload = #"{"groups":[{"buckets":[{"window":"weekly","remainingFraction":0.5}]}]}"#
        #expect(AntigravityProvider.parseAgyUsageJSON(#"{"code":0,"response":\#(payload)}"#) != nil)
        #expect(AntigravityProvider.parseAgyUsageJSON(#"{"code":403,"response":\#(payload)}"#) == nil)
        #expect(AntigravityProvider.parseAgyUsageJSON(#"{"status":"ERROR","command":{"name":"usage","data":\#(payload)}}"#) == nil)
        #expect(AntigravityProvider.parseAgyUsageJSON(#"{"status":"SUCCESS","command":{"name":"models","data":\#(payload)}}"#) == nil)
    }

    @Test("缺失、布尔值、越界、禁用及计数均不会被误报为剩余额度百分比")
    func invalidReadings() {
        let raw = """
        {"groups":[{"buckets":[
          {"id":"unknown","window":"5h"},
          {"id":"disabled","disabled":true,"remainingFraction":0},
          {"id":"boolean","remaining_fraction":false},
          {"id":"boolean-used","usedPercent":true},
          {"id":"tagged-count","remaining":{"case":"remainingCount","value":1}},
          {"id":"over","remainingFraction":1.001},
          {"id":"under","remainingFraction":-0.001},
          {"id":"invalid","remainingPercent":"NaN"},
          {"id":"3p-weekly","remainingFraction":0.25}
        ]}]}
        """
        #expect(AntigravityProvider.parseAgyUsageJSON(raw) == nil)
        let disabled = #"{"windows":[{"label":"周额度","disabled":true,"usedPercent":0}]}"#
        #expect(AntigravityProvider.parseAgyUsageJSON(disabled) == nil)
    }

    @Test("旧版扁平数据与标准交换格式仍可读取")
    func legacyFormats() throws {
        let raw = """
        {"five_hour":{"used_percent":"15"},"weekly":{"remainingPercent":65},
         "quotas":[{"name":"monthly","remaining_percentage":20}],
         "models":[{"name":"total","remaining_fraction":0.25},{"name":"GPT","remaining_fraction":1}]}
        """
        let rows = try #require(AntigravityProvider.parseAgyUsageJSON(raw))
        #expect(rows.map(\.label) == ["5 小时额度", "周额度", "月度额度", "全部额度"])
        #expect(rows.map { $0.remainingPercent.rounded() } == [85, 65, 20, 25])
        #expect(Set(rows.map(\.id)).count == 4)
        let standard = #"{"windows":[{"label":"周额度","usedPercent":50,"resetsAtISO":"1970-01-01T00:00:00Z"}]}"#
        let first = try #require(AntigravityProvider.parseAgyUsageJSON(standard)?.first)
        #expect(first.remainingPercent == 50)
        #expect(first.resetsAt == nil)
    }
}

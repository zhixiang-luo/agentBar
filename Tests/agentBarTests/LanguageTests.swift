import Foundation
import Testing
@testable import agentBar

@Test("语言配置可持久化，升级或读取未知语言时默认中文且不丢失其他设置")
func languageConfigRoundTrip() throws {
    for language in AppLanguage.allCases {
        var config = AppConfig.default
        config.language = language
        let data = try JSONEncoder().encode(config)
        #expect(try JSONDecoder().decode(AppConfig.self, from: data) == config)
    }
    for raw in [#"{"refreshIntervalMinutes":7}"#, #"{"language":"unknown","refreshIntervalMinutes":7}"#] {
        let config = try JSONDecoder().decode(AppConfig.self, from: Data(raw.utf8))
        #expect(config.language == .simplifiedChinese)
        #expect(config.refreshIntervalMinutes == 7)
    }
}

@Test("所有界面文案都有八列翻译，变量无遗漏，语言名称唯一")
func translationCoverage() {
    let langs = AppLanguage.allCases
    #expect(Set(langs.map(\.nativeName)).count == 10)
    func placeholders(_ value: String) -> [String] {
        value.matches(of: #/\{\d+\}/#).map { String($0.output) }.sorted()
    }
    for table in [CoreStrings.rows, PanelStrings.rows, ProviderStrings.rows, SettingsStrings.rows] {
        for (key, row) in table {
            #expect(row.count == langs.count - 2, "\(key)")
            for entry in row {
                #expect(!entry.isEmpty && placeholders(key) == placeholders(entry), "\(key) → \(entry)")
            }
        }
    }
}

@Test("切换语言后翻译旧快照、组合字段与嵌套错误，保护用户输入")
func localizeSnapshots() {
    let en = AppLanguage.english
    #expect(en.text("5 小时额度") == "5-hour limit")
    #expect(en.text("Claude · 周额度") == "Claude · " + en.text("周额度"))
    #expect(en.text("当前 agy 1.5.15，请更新至 1.5.22 或更高版本后重试。") ==
            en.text("{0}，请更新至 {1} 或更高版本后重试。", [en.text("当前 agy {0}", ["1.5.15"]), "1.5.22"]))
    #expect(en.text("Cursor 接口请求失败：HTTP 状态码 403") ==
            en.text("Cursor 接口请求失败：{0}", [en.text("HTTP 状态码 {0}", ["403"])]))
    #expect(en.text("充值 ¥35.00 · 赠送 ¥1.80") == en.text("充值 {0} · 赠送 {1}", ["¥35.00", "¥1.80"]))
    #expect(en.text("用户输入{1}") == "用户输入{1}")
    #expect(en.text("{0} / {1}", ["{1}", "test"]) == "{1} / test")
    #expect(AppLanguage.traditionalChinese.text("界面语言").contains("語"))
    for language in AppLanguage.allCases.dropFirst(2) {
        #expect(language.text("界面语言") != "界面语言")
        #expect(language.text("等待同步") != "等待同步")
        #expect(!language.text("检测到 Claude Code 2.1.62。请更新到 2.1.80 或更高版本后再同步订阅额度。").contains("检测到"))
    }
}

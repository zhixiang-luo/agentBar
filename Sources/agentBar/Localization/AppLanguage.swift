import Foundation

enum AppLanguage: String, CaseIterable, Codable, Identifiable {
    case simplifiedChinese = "zh-Hans", traditionalChinese = "zh-Hant"
    case english = "en", japanese = "ja", korean = "ko", spanish = "es"
    case french = "fr", german = "de", portuguese = "pt-BR", russian = "ru"

    var id: String { rawValue }
    var locale: Locale { Locale(identifier: rawValue) }
    var nativeName: String {
        switch self {
        case .simplifiedChinese: return "简体中文"
        case .traditionalChinese: return "繁體中文"
        case .english: return "English"
        case .japanese: return "日本語"
        case .korean: return "한국어"
        case .spanish: return "Español"
        case .french: return "Français"
        case .german: return "Deutsch"
        case .portuguese: return "Português (Brasil)"
        case .russian: return "Русский"
        }
    }

    private static let lock = NSLock()
    private static var selected: Self = .simplifiedChinese
    static var current: Self {
        get { lock.withLock { selected } }
        set { lock.withLock { selected = newValue } }
    }

    static let rows = [CoreStrings.rows, PanelStrings.rows, SettingsStrings.rows, ProviderStrings.rows]
        .reduce(into: [String: [String]]()) { $0.merge($1) { first, _ in first } }

    // The providers keep their stable field names and messages for parsing, caching and sorting.
    // Only match known templates, at display time, so already loaded values change language too.
    private static let templates: [(String, NSRegularExpression)] = {
        let keys = Set(ProviderStrings.rows.keys).union(CoreStrings.rows.keys)
        return keys.filter { $0.contains("{0}") }.sorted { $0.count > $1.count }.compactMap { key in
            var pattern = NSRegularExpression.escapedPattern(for: key)
            for i in 0..<4 {
                pattern = pattern.replacingOccurrences(of: NSRegularExpression.escapedPattern(for: "{\(i)}"), with: "(.+?)")
            }
            guard let regex = try? NSRegularExpression(pattern: "^" + pattern + "$") else { return nil }
            return (key, regex)
        }
    }()
    private static let placeholder = try! NSRegularExpression(pattern: #"\{([0-9]+)\}"#)

    func text(_ key: String, _ values: [String] = [], depth: Int = 0) -> String {
        var result = key
        if self == .traditionalChinese {
            result = key.applyingTransform(StringTransform("Hans-Hant"), reverse: false) ?? key
        } else if self != .simplifiedChinese {
            if let translations = Self.rows[key], let column = Self.allCases.firstIndex(of: self),
               translations.indices.contains(column - 2) {
                result = translations[column - 2]
            } else if values.isEmpty, key.utf8.count < 2048, depth < 4,
                      key.unicodeScalars.contains(where: { (0x3400...0x9fff).contains($0.value) }) {
                let range = NSRange(key.startIndex..., in: key)
                for (format, regex) in Self.templates {
                    guard let match = regex.firstMatch(in: key, range: range) else { continue }
                    let args = (1..<match.numberOfRanges).compactMap { n in
                        Range(match.range(at: n), in: key).map { text(String(key[$0]), depth: depth + 1) }
                    }
                    return text(format, args, depth: depth + 1)
                }
                for separator in [" · ", " / ", " + "] where key.contains(separator) {
                    return key.components(separatedBy: separator).map { text($0, depth: depth + 1) }.joined(separator: separator)
                }
            }
        }
        guard !values.isEmpty else { return result }
        // Substitute once. A filename or custom label containing "{1}" must stay literal.
        let output = NSMutableString(string: result)
        let matches = Self.placeholder.matches(in: result, range: NSRange(result.startIndex..., in: result))
        for match in matches.reversed() {
            guard let i = Int(output.substring(with: match.range(at: 1))), values.indices.contains(i) else { continue }
            output.replaceCharacters(in: match.range, with: values[i])
        }
        return output as String
    }
}

func tr(_ key: String, _ values: Any...) -> String {
    AppLanguage.current.text(key, values.map { String(describing: $0) })
}

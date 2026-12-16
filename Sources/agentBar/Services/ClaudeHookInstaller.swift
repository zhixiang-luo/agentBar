import Foundation

/// 管理 Claude Code 官方 statusLine 采集钩子，零 API 消耗实时同步 5 小时 / 周额度
enum ClaudeHookInstaller {
    private static var claudeSettingsURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".claude", isDirectory: true)
            .appendingPathComponent("settings.json")
    }

    static var isInstalled: Bool {
        guard let data = try? Data(contentsOf: claudeSettingsURL),
              let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let line = json["statusLine"] as? [String: Any],
              let command = line["command"] as? String else { return false }
        return command == ConfigStore.shared.scriptsDirectory.appendingPathComponent("claude-statusline-hook.sh").path
    }

    static func install() -> Result<String, Error> {
        Result { try configure(install: true, url: claudeSettingsURL, store: .shared) }
    }

    static func uninstall() -> Result<String, Error> {
        Result { try configure(install: false, url: claudeSettingsURL, store: .shared) }
    }

    static func configure(install: Bool, url: URL, store: ConfigStore) throws -> String {
        let fm = FileManager.default
        let hook = store.scriptsDirectory.appendingPathComponent("claude-statusline-hook.sh")
        let backup = store.scriptsDirectory.appendingPathComponent("claude-original-statusline.json")
        let legacy = store.scriptsDirectory.appendingPathComponent("claude-original-statusline.txt")
        let mismatch = NSError(domain: "ClaudeHook", code: 1, userInfo: [NSLocalizedDescriptionKey: "状态栏配置已更改或无法安全读取，已保留原文件。"])
        let previous = fm.fileExists(atPath: url.path) ? try Data(contentsOf: url) : nil
        guard var settings = try JSONSerialization.jsonObject(with: previous ?? Data("{}".utf8)) as? [String: Any] else { throw mismatch }
        let line = settings["statusLine"] as? [String: Any]
        let expected = ["type": "command", "command": hook.path]
        let owner = line?["command"] as? String == hook.path
        if owner, !(line as NSDictionary? ?? [:]).isEqual(to: expected) { throw mismatch }
        if install {
            try fm.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            if owner { return "Claude Code 采集已开启。" }
            let original = line?["command"] as? String ?? ""
            guard !original.contains("claude-statusline-hook.sh") else { throw mismatch }
            // Preserve the complete statusLine, including padding and any future fields.
            let saved = try JSONSerialization.data(withJSONObject: ["statusLine": settings["statusLine"] ?? NSNull()])
            try saved.write(to: backup, options: .atomic)
            try fm.setAttributes([.posixPermissions: 0o600], ofItemAtPath: backup.path)
            let content = makeHookScript(cachePath: store.cacheFileURL(for: "claude-code").path, chainedCommand: original)
            try content.write(to: hook, atomically: true, encoding: .utf8)
            try fm.setAttributes([.posixPermissions: 0o700], ofItemAtPath: hook.path)
            settings["statusLine"] = expected
        } else {
            guard owner else { throw mismatch }
            if fm.fileExists(atPath: backup.path) {
                guard let original = try JSONSerialization.jsonObject(with: Data(contentsOf: backup)) as? [String: Any],
                      let value = original["statusLine"] else { throw mismatch }
                settings["statusLine"] = value is NSNull ? nil : value
            } else if fm.fileExists(atPath: legacy.path) {
                let command = try String(contentsOf: legacy, encoding: .utf8)
                settings["statusLine"] = ["type": "command", "command": command]
            } else { settings.removeValue(forKey: "statusLine") }
        }
        let updated = try JSONSerialization.data(withJSONObject: settings, options: [.prettyPrinted, .sortedKeys])
        let latest = fm.fileExists(atPath: url.path) ? try Data(contentsOf: url) : nil
        guard latest == previous else { throw mismatch }
        try updated.write(to: url, options: .atomic)
        if !install {
            for item in [backup, legacy, hook] where fm.fileExists(atPath: item.path) { try? fm.removeItem(at: item) }
        }
        return install ? "已开启 Claude Code 额度采集，等待新的状态栏数据。" : "已卸载采集钩子并恢复原状态栏。"
    }

    private static func makeHookScript(cachePath: String, chainedCommand: String) -> String {
        let escapedCache = cachePath.replacingOccurrences(of: "'", with: "'\\''")
        let chainedBlock: String
        if !chainedCommand.isEmpty {
            chainedBlock = """
            printf '%s' "$INPUT" | \(chainedCommand)
            """
        } else {
            chainedBlock = ""
        }

        return """
        #!/bin/zsh
        INPUT=$(cat)
        /usr/bin/python3 -c '
        import json, sys, time, os, tempfile
        raw = sys.stdin.read()
        try:
            data = json.loads(raw)
        except Exception:
            sys.exit(0)
        rl = data.get("rate_limits") or {}
        windows = []
        five = rl.get("five_hour") or rl.get("session")
        if isinstance(five, dict) and five.get("used_percentage") is not None:
            windows.append({
                "label": "5 小时额度",
                "usedPercent": float(five["used_percentage"]),
                "resetsAt": five.get("resets_at") if isinstance(five.get("resets_at"), (int, float)) else None,
                "resetsAtISO": five.get("resets_at") if isinstance(five.get("resets_at"), str) else None
            })
        seven = rl.get("seven_day") or rl.get("weekly")
        if isinstance(seven, dict) and seven.get("used_percentage") is not None:
            windows.append({
                "label": "周额度",
                "usedPercent": float(seven["used_percentage"]),
                "resetsAt": seven.get("resets_at") if isinstance(seven.get("resets_at"), (int, float)) else None,
                "resetsAtISO": seven.get("resets_at") if isinstance(seven.get("resets_at"), str) else None
            })
        overall = rl.get("all") or rl.get("total") or rl.get("monthly") or rl.get("extra_usage")
        if isinstance(overall, dict) and overall.get("used_percentage") is not None:
            windows.append({
                "label": "全部额度",
                "usedPercent": float(overall["used_percentage"]),
                "resetsAt": overall.get("resets_at") if isinstance(overall.get("resets_at"), (int, float)) else None,
                "resetsAtISO": overall.get("resets_at") if isinstance(overall.get("resets_at"), str) else None
            })
        target = sys.argv[1]
        if windows or not os.path.exists(target):
            payload = {
                "subtitle": "订阅额度",
                "updatedAt": time.time(),
                "windows": windows
            }
            os.makedirs(os.path.dirname(target), exist_ok=True)
            fd, tmp = tempfile.mkstemp(dir=os.path.dirname(target))
            try:
                with os.fdopen(fd, "w", encoding="utf-8") as f:
                    json.dump(payload, f, ensure_ascii=False)
                os.replace(tmp, target)
            finally:
                if os.path.exists(tmp): os.unlink(tmp)
        ' '\(escapedCache)' <<< "$INPUT" >/dev/null 2>&1
        \(chainedBlock)
        """
    }
}

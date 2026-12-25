import Foundation

struct ShellResult {
    let exitCode: Int32
    let stdout: String
    let stderr: String
}

enum ShellRunner {
    static let standardSearchPaths: [String] = [
        "/opt/homebrew/bin",
        "/usr/local/bin",
        "\(NSHomeDirectory())/.local/bin",
        "\(NSHomeDirectory())/.bun/bin",
        "\(NSHomeDirectory())/.cargo/bin",
        "/usr/bin",
        "/bin"
    ]

    static func findExecutable(named name: String) -> String? {
        let fm = FileManager.default
        for dir in standardSearchPaths {
            let candidate = (dir as NSString).appendingPathComponent(name)
            if fm.isExecutableFile(atPath: candidate) {
                return candidate
            }
        }
        if let pathEnv = ProcessInfo.processInfo.environment["PATH"] {
            for dir in pathEnv.split(separator: ":").map(String.init) {
                let candidate = (dir as NSString).appendingPathComponent(name)
                if fm.isExecutableFile(atPath: candidate) {
                    return candidate
                }
            }
        }
        return nil
    }

    static func runShell(_ command: String, timeout: TimeInterval = 8.0) async -> ShellResult {
        await runExecutable("/bin/zsh", arguments: ["-lc", command], timeout: timeout)
    }

    static func runExecutable(_ executable: String, arguments: [String], timeout: TimeInterval,
                              environment: [String: String] = [:], workingDirectory: URL? = nil) async -> ShellResult {
        await withCheckedContinuation { continuation in
            DispatchQueue.global(qos: .userInitiated).async {
                let process = Process()
                process.executableURL = URL(fileURLWithPath: executable)
                process.arguments = arguments
                if let workingDirectory {
                    process.currentDirectoryURL = workingDirectory
                    process.standardInput = FileHandle.nullDevice
                }

                var env = ProcessInfo.processInfo.environment
                let existingPath = env["PATH"] ?? "/usr/bin:/bin"
                env["PATH"] = (standardSearchPaths + [existingPath]).joined(separator: ":")
                process.environment = env.merging(environment) { _, override in override }

                let outPipe = Pipe()
                let errPipe = Pipe()
                process.standardOutput = outPipe
                process.standardError = errPipe

                let completion = ShellCompletion(continuation)
                do {
                    try process.run()
                    // Both streams must be drained while the command runs, even for large diagnostics.
                    let readers = DispatchGroup()
                    let output = CommandOutput()
                    let errors = CommandOutput()
                    for (pipe, buffer) in [(outPipe, output), (errPipe, errors)] {
                        DispatchQueue.global().async(group: readers) {
                            buffer.drain(pipe.fileHandleForReading)
                        }
                    }
                    let deadline = DispatchWorkItem {
                        completion.finish(ShellResult(exitCode: 124, stdout: "", stderr: "timeout")) {
                            if process.isRunning { process.terminate() }
                        }
                    }
                    DispatchQueue.global().asyncAfter(deadline: .now() + timeout, execute: deadline)
                    process.waitUntilExit()
                    readers.wait()
                    deadline.cancel()
                    completion.finish(ShellResult(exitCode: process.terminationStatus, stdout: output.string, stderr: errors.string))
                } catch {
                    completion.finish(ShellResult(exitCode: -1, stdout: "", stderr: "launch failed"))
                }
            }
        }
    }
}

enum HTTPClient {
    static func makeSession(proxyURL: String, timeout: TimeInterval = 10.0) -> URLSession {
        // 使用 default 配置确保可靠继承 macOS 系统代理（如 Clash Verge 系统代理），同时禁用本地缓存
        let config = URLSessionConfiguration.default
        config.urlCache = nil
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        config.timeoutIntervalForRequest = timeout
        config.timeoutIntervalForResource = timeout

        let effectiveProxy = resolveProxyURL(explicit: proxyURL)
        if !effectiveProxy.isEmpty,
           let url = URL(string: effectiveProxy),
           let host = url.host,
           let port = url.port {
            let scheme = (url.scheme ?? "http").lowercased()
            if scheme.hasPrefix("socks") {
                config.connectionProxyDictionary = [
                    kCFNetworkProxiesSOCKSEnable as String: true,
                    kCFNetworkProxiesSOCKSProxy as String: host,
                    kCFNetworkProxiesSOCKSPort as String: port
                ]
            } else {
                config.connectionProxyDictionary = [
                    kCFNetworkProxiesHTTPEnable as String: true,
                    kCFNetworkProxiesHTTPProxy as String: host,
                    kCFNetworkProxiesHTTPPort as String: port,
                    kCFNetworkProxiesHTTPSEnable as String: true,
                    kCFNetworkProxiesHTTPSProxy as String: host,
                    kCFNetworkProxiesHTTPSPort as String: port
                ]
            }
        }

        return URLSession(configuration: config)
    }

    static func resolveProxyURL(explicit: String) -> String {
        let trimmed = explicit.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty { return trimmed }
        let env = ProcessInfo.processInfo.environment
        for key in ["HTTPS_PROXY", "https_proxy", "HTTP_PROXY", "http_proxy", "ALL_PROXY", "all_proxy"] {
            if let val = env[key]?.trimmingCharacters(in: .whitespacesAndNewlines), !val.isEmpty {
                return val
            }
        }
        return ""
    }
}

enum JSONPathExtractor {
    /// 支持点路径和数组下标，例如 `balance_infos.0.total_balance` 或 `data.remaining`
    static func extractDouble(from jsonObject: Any, path: String) -> Double? {
        guard let value = extractValue(from: jsonObject, path: path) else { return nil }
        if let number = value as? NSNumber {
            return number.doubleValue
        }
        if let str = value as? String {
            return Double(str.trimmingCharacters(in: .whitespacesAndNewlines))
        }
        return nil
    }

    static func extractString(from jsonObject: Any, path: String) -> String? {
        guard let value = extractValue(from: jsonObject, path: path) else { return nil }
        if let str = value as? String { return str }
        if let number = value as? NSNumber { return number.stringValue }
        return nil
    }

    static func extractValue(from jsonObject: Any, path: String) -> Any? {
        let components = path
            .split(separator: ".")
            .map { String($0).trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }

        var current: Any = jsonObject
        for key in components {
            if let dict = current as? [String: Any], let next = dict[key] {
                current = next
            } else if let array = current as? [Any], let index = Int(key), array.indices.contains(index) {
                current = array[index]
            } else {
                return nil
            }
        }
        return current
    }
}

private final class CommandOutput {
    private var data = Data()
    var string: String { String(decoding: data, as: UTF8.self) }

    func drain(_ handle: FileHandle) {
        while let block = try? handle.read(upToCount: 65536), !block.isEmpty {
            if data.count < 4_194_304 { data.append(block) }
        }
    }
}

private final class ShellCompletion {
    private let lock = NSLock()
    private var continuation: CheckedContinuation<ShellResult, Never>?

    init(_ continuation: CheckedContinuation<ShellResult, Never>) { self.continuation = continuation }

    @discardableResult
    func finish(_ result: ShellResult, beforeResume: () -> Void = {}) -> Bool {
        lock.lock()
        let target = continuation
        continuation = nil
        lock.unlock()
        guard let target else { return false }
        beforeResume()
        target.resume(returning: result)
        return true
    }
}

struct RetryDelay: LocalizedError {
    let until: Date
    var errorDescription: String? { "请求过于频繁，稍后将自动重试。" }

    static func check(_ response: URLResponse, now: Date = Date()) throws {
        guard let http = response as? HTTPURLResponse, http.statusCode == 429 else { return }
        let raw = http.value(forHTTPHeaderField: "Retry-After") ?? ""
        let date = DateFormatter()
        date.locale = Locale(identifier: "en_US_POSIX")
        date.timeZone = TimeZone(secondsFromGMT: 0)
        date.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        let delay = Double(raw).flatMap { $0.isFinite && $0 >= 0 ? now.addingTimeInterval($0) : nil }
        throw RetryDelay(until: delay ?? date.date(from: raw) ?? now.addingTimeInterval(60))
    }
}

actor CLIVersions {
    static let shared = CLIVersions()
    private var cache: [String: (Date, String)] = [:]

    static func parse(_ output: String) -> String? {
        guard let match = output.range(of: #"\b\d+\.\d+\.\d+\b"#, options: .regularExpression) else { return nil }
        return String(output[match])
    }

    func version(_ executable: String, environment: [String: String] = [:], workingDirectory: URL? = nil) async -> String? {
        let url = URL(fileURLWithPath: executable).resolvingSymlinksInPath()
        let modified = (try? url.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate) ?? .distantPast
        if let (previous, value) = cache[url.path], previous == modified { return value }
        let result = await ShellRunner.runExecutable(executable, arguments: ["--version"], timeout: 5,
                                                     environment: environment, workingDirectory: workingDirectory)
        guard result.exitCode == 0, let version = Self.parse(result.stdout) else { return nil }
        cache[url.path] = (modified, version)
        return version
    }
}

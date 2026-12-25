import CFNetwork
import Foundation

struct AntigravityProvider: QuotaProvider {
    let descriptor = ProviderRegistry.builtInDescriptors[2]
    var executable: String? = ShellRunner.findExecutable(named: "agy")
    static let minimumVersion = "1.5.22"

    func loginRequired(previous: AgentQuotaSnapshot? = nil, version: String? = nil) -> AgentQuotaSnapshot {
        let command = version.map { $0.compare("1.5.28", options: .numeric) != .orderedAscending } == true ? "agy login" : "agy"
        let message = "请在终端运行 \(command)，登录后重试。"
        var snapshot = failure("需登录", message, previous: previous,
                               action: .copyCommand(title: "复制登录命令", command: command))
        snapshot.requiresLogin = true
        return snapshot
    }

    private func failure(_ badge: String, _ message: String, previous: AgentQuotaSnapshot?,
                         action: SetupAction? = nil) -> AgentQuotaSnapshot {
        if var previous, previous.status == .active {
            previous.issue = message
            previous.requiresLogin = false
            previous.recoveryAction = action
            previous.retryAfter = nil
            return previous
        }
        return AgentQuotaSnapshot(id: descriptor.id, name: descriptor.name, badge: badge,
            accentHex: descriptor.accentHex, symbolName: descriptor.symbolName, status: .error(message: message),
            windows: [], sourceLabel: "agy 命令行", updatedAt: Date(), isInstalled: true, recoveryAction: action)
    }

    enum Failure {
        case network, login, unsupported, limited, update, unknown
    }

    // Never display or persist raw CLI diagnostics. A failed token refresh can be a transport error.
    static func classify(_ result: ShellResult, attemptedLogin: Bool = false) -> Failure {
        let output = (result.stderr + "\n" + result.stdout).lowercased()
        func contains(_ tokens: [String]) -> Bool { tokens.contains(where: output.contains) }
        if contains(["invalid_grant", "token has been revoked", "login_required"]) { return .login }
        if contains(["network error", "connection reset", "connection refused", "network is unreachable",
                     "no such host", "dial tcp", "proxyconnect", "tls handshake", "certificate signed by",
                     "context deadline exceeded", "i/o timeout", "timed out connecting", "eof", "dns lookup"]) { return .network }
        if contains(["too many requests", "rate limit exceeded", "http 429", "status code 429"]) { return .limited }
        if contains(["gemini api key", "api key authentication", "agent platform authentication",
                     "no account quota", "quota visibility", "quota is not available", "permission_denied"]) { return .unsupported }
        if attemptedLogin || contains(["accounts.google.com/o/oauth2", "not logged in", "not logged into", "not signed in",
            "unauthenticated", "not authenticated", "authentication required", "authentication failed", "login required",
            "please log in", "please sign in", "run agy login", "select login method", "token expired",
            "token has expired", "keyring auth: timed out"]) { return .login }
        if result.exitCode == 124 || contains(["timeout", "timed out"]) { return .network }
        if contains(["unknown command", "unknown subcommand", "update your cli", "unsupported version", "please update"]) { return .update }
        return .unknown
    }

    func fetch(context: ProviderContext) async -> AgentQuotaSnapshot {
        let fm = FileManager.default
        let cache = cachedSnapshot(context, badge: "模型额度")
        if let cache {
            if executable == nil || cache.usable(context) { return cache }
            await context.interim?(cache)
        }
        guard let executable else {
            let installed = [".gemini/antigravity", ".gemini/antigravity-cli"].contains {
                fm.fileExists(atPath: fm.homeDirectoryForCurrentUser.appendingPathComponent($0).path)
            } || fm.fileExists(atPath: "/Applications/Antigravity.app")
            let setup = ProviderStatus.needsSetup(hint: "安装官方 agy 命令行并登录后，即可同步模型额度。",
                action: .copyCommand(title: "复制安装命令", command: "brew install --cask antigravity-cli"))
            return AgentQuotaSnapshot(id: descriptor.id, name: descriptor.name, badge: installed ? "需安装 agy" : "未安装",
                accentHex: descriptor.accentHex, symbolName: descriptor.symbolName,
                status: installed ? setup : .unavailable(reason: "未检测到本机 Antigravity"),
                windows: [], sourceLabel: "本地检测", updatedAt: Date(), isInstalled: installed)
        }

        let directory = fm.temporaryDirectory.appendingPathComponent("agentBar-agy-\(UUID().uuidString)")
        let opener = directory.appendingPathComponent("open")
        let marker = directory.appendingPathComponent("login-requested")
        let setupFailure = "无法准备静默查询目录，请检查临时目录权限。"
        do {
            try fm.createDirectory(at: directory, withIntermediateDirectories: false, attributes: [.posixPermissions: 0o700])
        } catch { return failure("本机错误", setupFailure, previous: cache) }
        defer { try? fm.removeItem(at: directory) }
        let script = """
        #!/bin/sh
        : > "$AGENTBAR_LOGIN_MARKER"
        exit 1
        """
        guard fm.createFile(atPath: opener.path, contents: Data(script.utf8), attributes: [.posixPermissions: 0o700]),
              fm.isExecutableFile(atPath: opener.path) else { return failure("本机错误", setupFailure, previous: cache) }

        do {
            try fm.linkItem(at: opener, to: directory.appendingPathComponent("xdg-open"))
        } catch { return failure("本机错误", setupFailure, previous: cache) }

        // Keep the CLI away from project files, shell profiles and interactive login. Do not send a prompt.
        let path = ProcessInfo.processInfo.environment["PATH"] ?? "/usr/bin:/bin"
        var env = ["PATH": ([directory.path] + ShellRunner.standardSearchPaths + [path]).joined(separator: ":"),
                   "BROWSER": opener.path, "AGENTBAR_LOGIN_MARKER": marker.path, "AGY_CLI_DISABLE_AUTO_UPDATE": "true"]
        let proxy = HTTPClient.resolveProxyURL(explicit: context.config.proxyURL)
        if let route = proxy.isEmpty ? Self.systemProxy() : proxy {
            guard let url = URL(string: route), let scheme = url.scheme?.lowercased(),
                  ["http", "https", "socks5", "socks5h"].contains(scheme), url.host != nil else {
                return failure("代理错误", "请检查代理地址，或留空跟随系统。", previous: cache,
                               action: .openSettings(.credentials))
            }
            for key in ["HTTPS_PROXY", "HTTP_PROXY", "https_proxy", "http_proxy"] { env[key] = route }
        }
        let version = await CLIVersions.shared.version(executable, environment: env, workingDirectory: directory)
        func upgrade() -> AgentQuotaSnapshot {
            let current = version.map { "当前 agy \($0)" } ?? "未能确认 agy 版本"
            let homebrew = URL(fileURLWithPath: executable).resolvingSymlinksInPath().path.contains("/Caskroom/antigravity-cli/")
            let action = SetupAction.copyCommand(title: "复制更新命令", command: homebrew ? "brew upgrade --cask antigravity-cli" : "agy update")
            return failure("需更新", "\(current)，请更新至 \(Self.minimumVersion) 或更高版本后重试。", previous: cache, action: action)
        }
        guard let version, version.compare(Self.minimumVersion, options: .numeric) != .orderedAscending else { return upgrade() }
        guard !Task.isCancelled else { return failure("已取消", "查询已取消。", previous: cache) }
        let result = await ShellRunner.runExecutable(executable, arguments: ["usage", "--json"], timeout: 30,
                                                     environment: env, workingDirectory: directory)
        if result.exitCode == 0, let windows = Self.parseAgyUsageJSON(result.stdout, includeSupplemental: true), !windows.isEmpty {
            let source = "agy \(version) · " + (env["HTTPS_PROXY"] == nil ? "默认网络" : proxy.isEmpty ? "系统代理" : "指定代理")
            return AgentQuotaSnapshot(id: descriptor.id, name: descriptor.name, badge: "官方 CLI",
                accentHex: descriptor.accentHex, symbolName: descriptor.symbolName, status: .active,
                windows: windows, sourceLabel: source, updatedAt: Date(), isInstalled: true)
        }
        switch Self.classify(result, attemptedLogin: fm.fileExists(atPath: marker.path)) {
        case .login:
            return loginRequired(previous: cache, version: version)
        case .update:
            return upgrade()
        case .network:
            return failure("网络异常", "连接失败，请检查网络或代理。稍后自动重试。", previous: cache,
                           action: .openSettings(.credentials))
        case .limited:
            var snapshot = failure("请求频繁", "查询过于频繁，稍后会自动重试。", previous: cache)
            snapshot.retryAfter = Date().addingTimeInterval(60)
            return snapshot
        case .unsupported:
            return failure("额度不可见", "当前登录方式或账号权限不提供模型额度，请在 Antigravity 的用量设置中核对。", previous: cache)
        case .unknown:
            let message = result.exitCode == 0 ? "没有可识别的 Gemini 额度，请在终端运行 agy usage 核对。"
                : "agy 查询失败（退出码 \(result.exitCode)），请在终端运行 agy usage 核对。"
            return failure("暂无读数", message, previous: cache)
        }
    }

    /// Resolve the system's static proxy for Google, respecting bypass rules. Leave PAC to the CLI.
    static func systemProxy() -> String? {
        guard let settings = CFNetworkCopySystemProxySettings()?.takeRetainedValue(),
              let url = URL(string: "https://oauth2.googleapis.com"),
              let proxies = CFNetworkCopyProxiesForURL(url as CFURL, settings).takeRetainedValue() as? [[String: Any]],
              let first = proxies.first else { return nil }
        return proxyAddress(first)
    }

    static func proxyAddress(_ proxy: [String: Any]) -> String? {
        guard let type = proxy[kCFProxyTypeKey as String] as? String,
              let host = proxy[kCFProxyHostNameKey as String] as? String, !host.isEmpty,
              let port = proxy[kCFProxyPortNumberKey as String] as? Int, (1...65535).contains(port) else { return nil }
        var components = URLComponents()
        if type == kCFProxyTypeHTTP as String || type == kCFProxyTypeHTTPS as String {
            components.scheme = "http"
        } else if type == kCFProxyTypeSOCKS as String {
            components.scheme = "socks5"
        } else { return nil }
        components.host = host
        components.port = port
        return components.string
    }
}

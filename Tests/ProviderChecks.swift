// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

// All responses are local fixtures. No credentials, Keychain access, or billable calls.
enum ProviderChecks {
    @MainActor static func run() async throws -> Int {
        var count = 0
        func check(_ value: Bool, _ message: String) {
            precondition(value, message)
            count += 1
        }

        func rejects(_ expected: StudyError, _ body: () throws -> Void) {
            do {
                try body()
                fatalError("Unexpected success for \(expected)")
            } catch { check(error as? StudyError == expected, "Unexpected error category") }
        }

        let standard = Data(#"{"choices":[{"message":{"content":"OK"}}]}"#.utf8)
        let claude = Data(#"{"content":[{"type":"thinking","thinking":"private"},{"type":"text","text":"OK"}]}"#.utf8)
        let token = "fixture-key"
        let saved = Data(
            #"{"endpoint":"https://old.example/v1/chat/completions","model":"custom","key":"fixture-key"}"#.utf8)
        let legacy = try JSONDecoder().decode(Provider.self, from: saved)
        check(legacy.service == nil && legacy.validUntil == nil && legacy.key == token, "Old keychain config migration")
        check(try legacy.url().host == "old.example", "Preserve custom URL")
        check(
            TutorMode.restored(saved: nil, provider: nil, hasProjects: false, deviceAvailable: true) == .firstUse,
            "Show setup before welcome")
        check(
            TutorMode.restored(saved: "offline", provider: nil, hasProjects: false, deviceAvailable: true) == .offline,
            "Remember skip")
        check(
            TutorMode.restored(saved: nil, provider: legacy, hasProjects: false, deviceAvailable: true) == .remote,
            "Preserve existing config")
        check(
            TutorMode.restored(saved: nil, provider: nil, hasProjects: true, deviceAvailable: false) == .offline,
            "Existing projects bypass new-user flow")
        check(
            TutorMode.restored(saved: nil, provider: nil, hasProjects: true, deviceAvailable: true) == .device,
            "Keep device model on upgrade")
        check(
            TutorMode.restored(saved: "remote", provider: nil, hasProjects: false, deviceAvailable: false) == .firstUse,
            "No credential after restore")
        let workspace = Workspace(preview: Library())
        check(!workspace.hasTutor && workspace.mode == .firstUse, "Isolated first run")
        try workspace.useLocal(.offline)
        check(workspace.mode == .offline && !workspace.hasTutor, "Offline mode")
        check(Set(AIService.allCases.map(\.preset.endpoint)).count == AIService.allCases.count, "Duplicate endpoint")
        check(AIService.allCases.count == 23, "Expected presets")
        check(
            AIService.qwen.matches("千问") && AIService.qwen.matches("QWEn") && AIService.openai.matches("chatgpt"),
            "Search by alias")
        for service in AIService.allCases {
            let p = service.connection(key: " \(token)\n")
            check(p.key == token && !p.model.isEmpty && p.service == service, "Key is the only required field")
            check(try p.url().scheme == "https" && service.preset.console.scheme == "https", "HTTPS endpoints")
            check(try JSONDecoder().decode(Provider.self, from: JSONEncoder().encode(p)) == p, "Keychain round trip")
            var other = p
            other.endpoint = legacy.endpoint
            rejects(.badProvider) { _ = try other.url() }
            let response = service == .claude ? claude : standard
            var calls = 0
            try await workspace.connect(p) { request in
                calls += 1
                check(
                    request.url?.absoluteString == p.endpoint && request.httpMethod == "POST",
                    "No cross-provider fallback")
                let payload = try JSONSerialization.jsonObject(with: request.httpBody!) as! [String: Any]
                let messages = payload["messages"] as! [[String: String]]
                check(payload["model"] as? String == p.model && messages.last?["content"] == "OK", "Credential probe")
                check(
                    messages.compactMap { $0["content"] }.allSatisfy { ["Reply with OK only.", "OK"].contains($0) },
                    "Probe cannot send project data")
                check(!String(decoding: request.httpBody!, as: UTF8.self).contains(token), "No key in JSON")
                if service == .claude {
                    check(
                        request.value(forHTTPHeaderField: "x-api-key") == token
                            && request.value(forHTTPHeaderField: "Authorization") == nil
                            && request.value(forHTTPHeaderField: "anthropic-version") != nil && messages.count == 1
                            && payload["system"] != nil, "Anthropic Messages")
                } else {
                    check(
                        request.value(forHTTPHeaderField: "Authorization") == "Bearer " + token
                            && request.value(forHTTPHeaderField: "x-api-key") == nil
                            && messages.first?["role"] == "system" && messages.count == 2, "Bearer chat")
                }
                return response
            }
            check(calls == 1 && workspace.provider == p && workspace.mode == .remote, "Checked before activation")
            let actual = try ModelAPI.request(p, instructions: "Plan", input: "My goal")
            check(
                actual.url?.absoluteString == p.endpoint && (try? ModelAPI.reply(response, service: service)) == "OK",
                "Real request and reply contract")
        }
        let previous = workspace.provider
        do {
            try await workspace.connect(AIService.deepseek.connection(key: "invalid")) { _ in
                throw StudyError.invalidKey
            }
            fatalError("Invalid key was accepted")
        } catch StudyError.invalidKey {
            check(workspace.provider == previous, "Failed change kept prior configuration")
        }
        do {
            try await workspace.connect(legacy) { _ in throw CancellationError() }
            fatalError("Cancelled probe was accepted")
        } catch is CancellationError { check(workspace.provider == previous, "Cancellation kept prior configuration") }
        try workspace.useLocal(.offline)
        check(!workspace.hasTutor && workspace.provider == nil, "Disconnect")
        for invalid in ["", " ", "a b", "a\r\nInjected: bad", "a\u{00}b"] {
            rejects(.badProvider) { _ = try AIService.deepseek.connection(key: invalid).url() }
        }
        var expired = legacy
        expired.validUntil = .distantPast
        rejects(.expiredAuth) { _ = try expired.url() }
        for (status, expected): (Int, StudyError) in [
            (302, .connectionFailed), (400, .unavailableModel),
            (401, .invalidKey), (402, .noCredit), (403, .accessDenied), (404, .unavailableModel), (429, .rateLimited),
            (503, .modelFailed),
        ] {
            rejects(expected) { try AIHTTP.check(status: status, data: Data()) }
        }
        rejects(.noCredit) { try AIHTTP.check(status: 429, data: Data("insufficient_quota".utf8)) }
        rejects(.invalidReply) { _ = try ModelAPI.reply(standard, service: .claude) }
        rejects(.invalidReply) { _ = try ModelAPI.reply(Data("{}".utf8), service: .gemini) }
        let mixed = Data(#"{"choices":[{"message":{"content":"<think>unrelated</think> answer"}}]}"#.utf8)
        check(try ModelAPI.reply(mixed, service: .minimax) == "answer", "Only final text is used")

        check(
            AccountLogin.challenge("dBjftJeZ4CVP-mB92K27uhbUJU1p1r_wW1gFWFOEjXk")
                == "E9Melhoa2OwvFrEMTJguCHaoeK1t8URWbuGJSstw-cM", "RFC 7636 S256")
        check(AccountLogin(.openai) == nil && AccountLogin(.poe, config: [:]) == nil, "No unsupported login")
        func items(_ url: URL) -> [String: String] {
            let pairs = URLComponents(url: url, resolvingAgainstBaseURL: false)!.queryItems!
            return Dictionary(uniqueKeysWithValues: pairs.map { ($0.name, $0.value ?? "") })
        }
        let manual = AccountLogin(.openrouter, config: [:])!
        let fields = items(manual.authorization)
        check(fields["callback_url"] == nil && fields["code_challenge_method"] == "S256", "Browser code mode")
        check(!manual.authorization.absoluteString.contains("code_verifier"), "Do not send verifier to sign-in page")
        let authorized = try await manual.exchange(code: " abc ") { request in
            let body = try JSONDecoder().decode([String: String].self, from: request.httpBody!)
            check(
                request.url?.absoluteString == "https://openrouter.ai/api/v1/auth/keys", "Only exchange at OpenRouter")
            check(
                body["code"] == "abc" && AccountLogin.challenge(body["code_verifier"]!) == fields["code_challenge"],
                "PKCE binding")
            return Data(#"{"key":"fixture-login"}"#.utf8)
        }
        check(authorized.key == "fixture-login" && authorized.service == .openrouter, "Account key pinned to provider")
        rejects(.malformedCode) { _ = try manual.exchangeRequest(code: " ") }
        let automatic = AccountLogin(.openrouter, config: ["callbackBase": "https://study.example/auth"])!
        let options = items(automatic.authorization)
        check(
            options["callback_url"] == "https://study.example/auth/openrouter" && options["state"] != nil,
            "OpenRouter HTTPS return")
        let returned = try automatic.code(
            from: URL(string: options["callback_url"]! + "?code=test&state=" + options["state"]!)!)
        check(
            try automatic.exchangeRequest(code: returned).url?.host == "openrouter.ai",
            "OpenRouter always exchanges on its own host")
        check(
            AccountLogin(.openrouter, config: ["callbackBase": "http://insecure.example"])?.callback == nil,
            "Insecure callback rejected")
        for kind in [AIService.poe, .huggingface] {
            let config = [kind.rawValue: "test-client", "callbackBase": "app.tideleaf.study://oauth"]
            let session = AccountLogin(kind, config: config)!
            let options = items(session.authorization)
            let state = options["state"]!
            let base = options["redirect_uri"]!
            let callback = URL(string: base + "?state=" + state + "&code=a%2Bb")!
            check(try session.code(from: callback) == "a+b", "Callback encoding")
            for value in [
                base + "?code=a&state=wrong", base + "?code=a&state=" + state + "&state=" + state,
                base + "?state=" + state + "&error=access_denied", base + "/wrong?code=a&state=" + state,
            ] {
                rejects(.authFailed) { _ = try session.code(from: URL(string: value)!) }
            }
            let other = AccountLogin(kind, config: config)!
            rejects(.authFailed) { _ = try other.code(from: callback) }
            let connection = try await session.exchange(code: "a+b") { request in
                let body = String(decoding: request.httpBody!, as: UTF8.self)
                check(body.contains("code=a%2Bb") && !body.contains("client_secret"), "Public client encoding")
                if kind == .poe { return Data(#"{"api_key":"k","api_key_expires_in":600}"#.utf8) }
                return Data(#"{"access_token":"k","scope":"inference-api","expires_in":600}"#.utf8)
            }
            check(
                connection.service == kind && connection.key == "k" && connection.validUntil! > Date(), "Account expiry"
            )
        }
        return count
    }
}

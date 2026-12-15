// SPDX-License-Identifier: AGPL-3.0-only
import CryptoKit
import Foundation

struct AccountLogin {
    static let choices: [AIService] = [.openrouter, .poe, .huggingface]
    static let registration: [String: String] = {
        guard let file = Bundle.main.url(forResource: "AIAccounts", withExtension: "plist"),
            let data = try? Data(contentsOf: file),
            let settings = try? PropertyListDecoder().decode([String: String].self, from: data)
        else { return [:] }
        return settings
    }()

    let service: AIService
    private let clientID: String
    let callback: URL?
    private let state = random()
    private let verifier = random()

    init?(_ service: AIService, config: [String: String] = registration) {
        self.service = service
        guard Self.choices.contains(service) else { return nil }
        let url = Self.callbackBase(config)?.appendingPathComponent(service.rawValue)
        if service == .openrouter {
            // Without an associated HTTPS domain, use OpenRouter's single-use browser code.
            clientID = ""
            callback = url?.scheme == "https" ? url : nil
        } else {
            guard let client = config[service.rawValue]?.clean, !client.isEmpty, let url else { return nil }
            clientID = client
            callback = url
        }
    }

    static func available(_ service: AIService) -> AccountLogin? {
        guard let login = AccountLogin(service) else { return nil }
        if login.callback?.scheme == "https" {
            if #available(iOS 17.4, macOS 14.4, *) { return login }
            return service == .openrouter ? AccountLogin(service, config: [:]) : nil
        }
        return login
    }

    private static func callbackBase(_ config: [String: String]) -> URL? {
        guard let base = config["callbackBase"], let parts = URLComponents(string: base),
            parts.scheme == "https" || parts.scheme == "app.tideleaf.study",
            let host = parts.host, !host.isEmpty, parts.query == nil, parts.fragment == nil,
            parts.user == nil, parts.password == nil, parts.port == nil
        else { return nil }
        return parts.url
    }

    private static func random() -> String {
        SymmetricKey(size: .bits256).withUnsafeBytes { base64URL(Data($0)) }
    }

    private static func base64URL(_ bytes: Data) -> String {
        bytes.base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    static func challenge(_ value: String) -> String {
        base64URL(Data(SHA256.hash(data: Data(value.utf8))))
    }

    private static func encode(_ fields: [String: String]) -> String {
        let safe = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        return fields.sorted { $0.key < $1.key }.map { name, value in
            name + "=" + value.addingPercentEncoding(withAllowedCharacters: safe)!
        }.joined(separator: "&")
    }

    var authorization: URL {
        var fields = ["code_challenge": Self.challenge(verifier), "code_challenge_method": "S256"]
        let base: String
        if service != .openrouter, let callback {
            base = service == .poe ? "https://poe.com/oauth/authorize" : "https://huggingface.co/oauth/authorize"
            fields["scope"] = service == .poe ? "apikey:create" : "inference-api"
            fields["state"] = state
            fields["response_type"] = "code"
            fields["client_id"] = clientID
            fields["redirect_uri"] = callback.absoluteString
        } else {
            base = "https://openrouter.ai/auth"
            fields["key_label"] = "AI Study Coach"
            if let callback {
                fields["callback_url"] = callback.absoluteString
                fields["state"] = state
            }
        }
        return URL(string: base + "?" + Self.encode(fields))!
    }

    func code(from url: URL) throws -> String {
        guard let callback, var actual = URLComponents(url: url, resolvingAgainstBaseURL: false) else {
            throw StudyError.authFailed
        }
        let fields = actual.queryItems ?? []
        actual.query = nil
        let states = fields.filter { $0.name == "state" }
        let codes = fields.filter { $0.name == "code" }
        guard actual.url == callback, states.count == 1, states.first?.value == state,
            !fields.contains(where: { $0.name == "error" }), codes.count == 1,
            let code = codes.first?.value, !code.isEmpty
        else { throw StudyError.authFailed }
        return code
    }

    func exchangeRequest(code: String) throws -> URLRequest {
        let code = code.clean
        guard (1...4096).contains(code.utf8.count), code.utf8.allSatisfy({ (33...126).contains($0) }) else {
            throw StudyError.malformedCode
        }
        var request: URLRequest
        if service != .openrouter, let callback {
            let url = service == .poe ? "https://api.poe.com/token" : "https://huggingface.co/oauth/token"
            request = URLRequest(url: URL(string: url)!, timeoutInterval: 30)
            request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
            request.httpBody = Data(
                Self.encode([
                    "grant_type": "authorization_code", "code": code, "code_verifier": verifier,
                    "redirect_uri": callback.absoluteString, "client_id": clientID,
                ]).utf8)
        } else {
            request = URLRequest(url: URL(string: "https://openrouter.ai/api/v1/auth/keys")!, timeoutInterval: 30)
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode([
                "code": code, "code_verifier": verifier, "code_challenge_method": "S256",
            ])
        }
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    func exchange(code: String, send: (URLRequest) async throws -> Data = AIHTTP.send) async throws -> Provider {
        struct Grant: Decodable {
            let key, api_key, access_token, scope: String?
            let api_key_expires_in, expires_in: Double?
        }
        let request = try exchangeRequest(code: code)
        do {
            let grant = try JSONDecoder().decode(Grant.self, from: await send(request))
            try Task.checkCancellation()
            let key: String?
            let seconds: Double?
            switch service {
            case .openrouter:
                key = grant.key
                seconds = nil
            case .poe:
                key = grant.api_key
                seconds = grant.api_key_expires_in
            case .huggingface:
                if let scope = grant.scope, !scope.split(separator: " ").contains("inference-api") {
                    throw StudyError.authFailed
                }
                key = grant.access_token
                seconds = grant.expires_in
            default: throw StudyError.authFailed
            }
            guard let key, !key.clean.isEmpty else { throw StudyError.authFailed }
            var connection = service.connection(key: key)
            connection.validUntil = seconds.map { Date().addingTimeInterval($0) }
            _ = try connection.url()
            return connection
        } catch is CancellationError { throw CancellationError() } catch StudyError.connectionFailed {
            throw StudyError.connectionFailed
        } catch { throw StudyError.authFailed }
    }
}

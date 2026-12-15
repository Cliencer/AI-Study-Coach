// SPDX-License-Identifier: AGPL-3.0-only
import Foundation

private final class NoRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(
        _ session: URLSession, task: URLSessionTask,
        willPerformHTTPRedirection response: HTTPURLResponse,
        newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
    ) {
        completionHandler(nil)
    }
}

enum AIHTTP {
    static func send(_ request: URLRequest) async throws -> Data {
        try Task.checkCancellation()
        let config = URLSessionConfiguration.ephemeral
        config.httpCookieStorage = nil
        config.urlCredentialStorage = nil
        config.urlCache = nil
        let session = URLSession(configuration: config, delegate: NoRedirect(), delegateQueue: nil)
        defer { session.invalidateAndCancel() }
        do {
            let (stream, response) = try await session.bytes(for: request)
            guard let http = response as? HTTPURLResponse, http.url == request.url else {
                throw StudyError.connectionFailed
            }
            var data = Data()
            for try await byte in stream {
                guard data.count < 1_000_000 else { throw StudyError.invalidReply }
                data.append(byte)
            }
            try Task.checkCancellation()
            try check(status: http.statusCode, data: data)
            return data
        } catch let error as StudyError { throw error } catch is CancellationError { throw CancellationError() } catch {
            throw StudyError.connectionFailed
        }
    }

    static func check(status: Int, data: Data) throws {
        if (200..<300).contains(status) { return }
        // Do not display or log the server body. Some providers echo credentials in errors.
        let body = String(decoding: data.prefix(4096), as: UTF8.self).lowercased()
        if status == 402
            || [
                "insufficient_quota", "credit_balance_exhausted", "insufficient balance",
                "insufficient_balance", "credit balance is too low", "余额不足",
            ].contains(where: body.contains)
        {
            throw StudyError.noCredit
        }
        switch status {
        case 401: throw StudyError.invalidKey
        case 403: throw StudyError.accessDenied
        case 404, 400, 422: throw StudyError.unavailableModel
        case 429: throw StudyError.rateLimited
        case 300..<400: throw StudyError.connectionFailed
        default: throw StudyError.modelFailed
        }
    }
}

enum ModelAPI {
    static func request(_ provider: Provider, instructions: String, input: String, probe: Bool = false) throws
        -> URLRequest
    {
        var request = URLRequest(url: try provider.url(), timeoutInterval: probe ? 45 : 110)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var payload: [String: Any] = ["model": provider.model.clean]
        if provider.service == .claude {
            request.setValue(provider.key.clean, forHTTPHeaderField: "x-api-key")
            request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")
            payload["system"] = instructions
            payload["messages"] = [["role": "user", "content": input]]
            payload["max_tokens"] = probe ? 32 : 4096
        } else {
            request.setValue("Bearer " + provider.key.clean, forHTTPHeaderField: "Authorization")
            payload["messages"] = [["role": "system", "content": instructions], ["role": "user", "content": input]]
            if provider.service == .deepseek {
                payload["thinking"] = ["type": "disabled"]
            }
            if probe {
                if provider.service == .openai {
                    payload["max_completion_tokens"] = 512
                } else {
                    payload["max_tokens"] = 512
                }
            }
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        return request
    }

    static func reply(_ data: Data, service: AIService?) throws -> String {
        struct Response: Decodable {
            struct Choice: Decodable {
                struct Message: Decodable { let content: String? }
                let message: Message
            }
            struct Block: Decodable {
                let type: String
                let text: String?
            }
            let choices: [Choice]?
            let content: [Block]?
        }
        guard let response = try? JSONDecoder().decode(Response.self, from: data) else {
            throw StudyError.invalidReply
        }
        var result =
            (service == .claude
            ? response.content?.filter { $0.type == "text" }.compactMap(\.text).joined(separator: "\n")
            : response.choices?.first?.message.content)?.clean ?? ""
        // Some OpenAI-compatible models put reasoning before the answer in content.
        if result.hasPrefix("<think>") {
            guard let end = result.range(of: "</think>") else { throw StudyError.invalidReply }
            result = String(result[end.upperBound...]).clean
        }
        guard !result.isEmpty else { throw StudyError.invalidReply }
        return result
    }

    static func generate(_ provider: Provider, instructions: String, input: String) async throws -> String {
        let request = try request(provider, instructions: instructions, input: input)
        return try reply(await AIHTTP.send(request), service: provider.service)
    }

    // The probe is independent of all projects. The user initiates it after seeing the billing notice.
    static func verify(_ provider: Provider, send: (URLRequest) async throws -> Data = AIHTTP.send) async throws {
        let check = try request(provider, instructions: "Reply with OK only.", input: "OK", probe: true)
        _ = try reply(await send(check), service: provider.service)
        try Task.checkCancellation()
    }
}

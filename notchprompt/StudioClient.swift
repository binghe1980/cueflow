//
//  StudioClient.swift
//  Cueflow (随读)
//
//  F9 AI Script Studio — Cloudflare gateway client. Speaks the wire contract
//  in PRD §6.2: POST /v1/generate (SSE, OpenAI delta format) + GET /v1/health.
//  Holds no secrets: the gateway keeps the LLM key and all prompts (S1/S2).
//
//  Compiled standalone by Tools/studiotest together with ScriptTemplates.swift
//  and StudioGenerator.swift — keep it Foundation/Security-only.
//

import Foundation

// MARK: - SSE line parsing (pure, unit-tested in studiotest)

enum StudioSSE {
    private struct Chunk: Decodable {
        struct Choice: Decodable {
            struct Delta: Decodable { let content: String? }
            let delta: Delta?
        }
        let choices: [Choice]?
    }

    /// True for the terminator line `data: [DONE]`.
    static func isDone(_ line: String) -> Bool {
        guard line.hasPrefix("data:") else { return false }
        return line.dropFirst(5).trimmingCharacters(in: .whitespaces) == "[DONE]"
    }

    /// Extracts the content delta from one SSE line; nil for comments,
    /// empty keep-alives, [DONE], or undecodable payloads.
    static func delta(fromLine line: String) -> String? {
        guard line.hasPrefix("data:") else { return nil }
        let payload = line.dropFirst(5).trimmingCharacters(in: .whitespaces)
        guard !payload.isEmpty, payload != "[DONE]",
              let data = payload.data(using: .utf8),
              let chunk = try? JSONDecoder().decode(Chunk.self, from: data) else { return nil }
        return chunk.choices?.first?.delta?.content
    }
}

// MARK: - Device token (anonymous rate-limit identity, PRD §3)

enum StudioDeviceToken {
    private static let defaultsKey = "studioDeviceToken"

    /// Stable anonymous UUID for rate limiting. Deliberately NOT in the
    /// Keychain: it isn't a secret, and Keychain items bind to the creating
    /// binary's code signature — dev (ad-hoc) builds re-sign on every rebuild,
    /// so reads trigger a system "wants to access keychain" prompt each time.
    /// UserDefaults is prompt-free everywhere; losing the ID on reinstall only
    /// resets an anti-abuse counter, nothing user-visible.
    static func get() -> String {
        if let existing = UserDefaults.standard.string(forKey: defaultsKey) {
            return existing
        }
        let token = UUID().uuidString
        UserDefaults.standard.set(token, forKey: defaultsKey)
        return token
    }
}

// MARK: - Gateway client

@MainActor
final class StudioClient: StudioGenerating {
    /// Production gateway URL — filled in after `wrangler deploy` (M2 联调).
    /// Empty string = not configured → the wizard stays on the offline mock.
    static let defaultURLString = "https://cueflow-gateway.szwkill.workers.dev"

    /// Debug/dev override without rebuilding:
    ///   defaults write <bundle-id> studioGatewayURL http://127.0.0.1:8799
    static func makeIfConfigured() -> StudioClient? {
        let override = UserDefaults.standard.string(forKey: "studioGatewayURL") ?? ""
        let raw = override.isEmpty ? defaultURLString : override
        guard !raw.isEmpty, let url = URL(string: raw) else { return nil }
        return StudioClient(baseURL: url)
    }

    private let baseURL: URL
    private let session: URLSession
    private(set) var quotaRemaining: Int?

    init(baseURL: URL) {
        self.baseURL = baseURL
        let config = URLSessionConfiguration.ephemeral   // no cache, no cookies
        config.timeoutIntervalForRequest = 30            // connect + first byte
        config.timeoutIntervalForResource = 300          // whole stream cap (reasoning models think 30–90s first)
        self.session = URLSession(configuration: config)
    }

    private var appHeader: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
        return "cueflow/\(version)"
    }

    func checkHealth() async -> Bool {
        var request = URLRequest(url: baseURL.appendingPathComponent("v1/health"))
        request.timeoutInterval = 5
        guard let (_, response) = try? await session.data(for: request),
              let http = response as? HTTPURLResponse else { return false }
        return http.statusCode == 200
    }

    func generate(_ request: StudioRequest) -> AsyncThrowingStream<String, Error> {
        var urlRequest = URLRequest(url: baseURL.appendingPathComponent("v1/generate"))
        urlRequest.httpMethod = "POST"
        urlRequest.setValue("application/json", forHTTPHeaderField: "Content-Type")
        urlRequest.setValue(appHeader, forHTTPHeaderField: "X-CF-App")
        urlRequest.setValue(StudioDeviceToken.get(), forHTTPHeaderField: "X-CF-Device")
        urlRequest.httpBody = try? JSONEncoder().encode(request)

        return AsyncThrowingStream { continuation in
            let task = Task { @MainActor in
                do {
                    let (bytes, response) = try await self.session.bytes(for: urlRequest)
                    guard let http = response as? HTTPURLResponse else {
                        throw StudioError.upstreamFailed
                    }
                    if let quotaRaw = http.value(forHTTPHeaderField: "X-Quota-Remaining"),
                       let quota = Int(quotaRaw) {
                        self.quotaRemaining = quota
                    }
                    guard http.statusCode == 200 else {
                        throw try await Self.mapError(status: http.statusCode, bytes: bytes)
                    }
                    for try await line in bytes.lines {
                        if Task.isCancelled { break }
                        if StudioSSE.isDone(line) { break }
                        if let delta = StudioSSE.delta(fromLine: line) {
                            continuation.yield(delta)
                        }
                    }
                    continuation.finish()
                } catch let error as StudioError {
                    continuation.finish(throwing: error)
                } catch is CancellationError {
                    continuation.finish(throwing: CancellationError())
                } catch let error as URLError {
                    switch error.code {
                    case .cancelled:
                        continuation.finish(throwing: CancellationError())
                    case .notConnectedToInternet, .networkConnectionLost, .cannotConnectToHost,
                         .cannotFindHost, .dnsLookupFailed, .timedOut:
                        continuation.finish(throwing: StudioError.offline)
                    default:
                        continuation.finish(throwing: StudioError.interrupted)
                    }
                } catch {
                    continuation.finish(throwing: StudioError.interrupted)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    /// Maps non-200 gateway responses to StudioError (PRD §6.2 error codes).
    private static func mapError(status: Int, bytes: URLSession.AsyncBytes) async throws -> StudioError {
        var body = ""
        for try await line in bytes.lines {
            body += line
            if body.count > 2000 { break }
        }
        switch status {
        case 429:
            struct QuotaBody: Decodable { let resetAt: String? }
            let hint = (try? JSONDecoder().decode(QuotaBody.self, from: Data(body.utf8)))?.resetAt
            return .quotaExceeded(resetHint: hint.flatMap(Self.localResetTime))
        case 503: return .maintenance
        case 400: return .badRequest
        default: return .upstreamFailed
        }
    }

    /// "2026-07-03T00:00:00.000Z" → "08:00" in the user's timezone (display hint).
    private static func localResetTime(_ iso: String) -> String? {
        let parser = ISO8601DateFormatter()
        parser.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let date = parser.date(from: iso) ?? ISO8601DateFormatter().date(from: iso)
        guard let date else { return nil }
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }
}

import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// One HTTP call, so the tests answer from recorded fixtures instead of the network.
public protocol HTTPTransport: Sendable {
    /// The body and the status. Throws when no answer came at all.
    func send(_ request: URLRequest) async throws -> (body: Data, status: Int)
}

/// The network, through URLSession.
public struct URLSessionTransport: HTTPTransport {
    public init() {}

    public func send(_ request: URLRequest) async throws -> (body: Data, status: Int) {
        let (body, response) = try await URLSession.shared.data(for: request)
        return (body, (response as? HTTPURLResponse)?.statusCode ?? 0)
    }
}

/// The explainer that calls the provider's model: one chat completion, answered as JSON.
public struct ProviderExplainer: Explainer {
    private let provider: Provider
    private let key: String?
    private let language: ExplanationLanguage
    private let transport: any HTTPTransport
    /// Told what a call cost, in dollars, when the provider says it (OpenRouter does).
    private let onCost: @Sendable (Double) -> Void

    public init(settings: GloseSettings, key: String?, transport: any HTTPTransport = URLSessionTransport(), onCost: @escaping @Sendable (Double) -> Void = { _ in }) {
        provider = settings.provider
        self.key = key
        language = settings.language
        self.transport = transport
        self.onCost = onCost
    }

    public func explain(_ passage: String) async throws(GlossFailure) -> Gloss {
        guard let request = request(for: passage) else { throw .explainerUnavailable }
        let answer: (body: Data, status: Int)
        do {
            answer = try await transport.send(request)
        } catch {
            throw .offline
        }
        switch answer.status {
        case 200..<300: break
        case 401, 403: throw .keyRefused
        default: throw .providerFailed(status: answer.status)
        }
        guard let completion = try? JSONDecoder().decode(ChatCompletion.self, from: answer.body),
              let content = completion.choices.first?.message.content
        else { throw .unreadableAnswer }
        if let cost = completion.usage?.cost, cost > 0 { onCost(cost) }
        return try ExplainerPrompt.gloss(from: content)
    }

    func request(for passage: String) -> URLRequest? {
        guard let url = provider.chatCompletions else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        // A phone on a train: better a clear "offline" than a panel that spins for a minute.
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        if let key, !key.isEmpty { request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
        // OpenRouter shows this name next to the key's usage.
        if provider.isOpenRouter { request.setValue("Glose", forHTTPHeaderField: "X-Title") }
        let body = ChatRequest(
            model: provider.model,
            messages: [
                .init(role: "system", content: ExplainerPrompt.instructions(language)),
                .init(role: "user", content: passage),
            ],
            responseFormat: .init(type: "json_object"),
            temperature: 0.2
        )
        request.httpBody = try? JSONEncoder().encode(body)
        return request
    }
}

struct ChatRequest: Codable, Equatable {
    var model: String
    var messages: [Message]
    var responseFormat: ResponseFormat
    var temperature: Double

    struct Message: Codable, Equatable {
        var role: String
        var content: String
    }

    struct ResponseFormat: Codable, Equatable {
        var type: String
    }

    enum CodingKeys: String, CodingKey {
        case model, messages, temperature
        case responseFormat = "response_format"
    }
}

private struct ChatCompletion: Decodable {
    var choices: [Choice]
    var usage: Usage?

    struct Choice: Decodable {
        var message: Message
    }

    struct Message: Decodable {
        var content: String?
    }

    struct Usage: Decodable {
        /// OpenRouter's: what the call cost, in dollars. Other providers don't say.
        var cost: Double?
    }
}

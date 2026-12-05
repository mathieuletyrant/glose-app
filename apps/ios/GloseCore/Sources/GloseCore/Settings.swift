import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// Who translates: Apple first and the explainer after (auto), Apple alone, or the explainer alone.
public enum TranslationMode: String, Codable, Sendable, CaseIterable {
    case auto, apple, llm
}

/// The language the tone and the expressions are explained in.
public enum ExplanationLanguage: String, Codable, Sendable, CaseIterable {
    case french, simpleEnglish
}

/// Where the explainer's model is called: OpenRouter, or any address that speaks OpenAI's chat completions (Ollama…).
public struct Provider: Equatable, Sendable, Codable {
    /// As typed in the settings, up to the `/v1`.
    public var baseURL: String
    public var model: String

    public static let openRouter = Provider(baseURL: "https://openrouter.ai/api/v1", model: "google/gemini-3.5-flash-lite")

    public init(baseURL: String, model: String) {
        self.baseURL = baseURL
        self.model = model
    }

    public var isOpenRouter: Bool { URL(string: baseURL)?.host == URL(string: Self.openRouter.baseURL)?.host }

    /// Whether a call can be tried: OpenRouter needs a key, a server of one's own may take none.
    public func isSetUp(key: String?) -> Bool {
        guard chatCompletions != nil, !model.isEmpty else { return false }
        return !isOpenRouter || !(key ?? "").isEmpty
    }

    var chatCompletions: URL? { url("chat/completions") }

    /// Reads a path under the address, with the key when there is one. A status that isn't a success is a failure.
    func get(_ path: String, key: String?, transport: any HTTPTransport) async throws(GlossFailure) -> Data {
        guard let url = url(path) else { throw .explainerUnavailable }
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        if let key, !key.isEmpty { request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
        let answer: (body: Data, status: Int)
        do {
            answer = try await transport.send(request)
        } catch {
            throw .offline
        }
        switch answer.status {
        case 200..<300: return answer.body
        case 401, 403: throw .keyRefused
        default: throw .providerFailed(status: answer.status)
        }
    }

    /// A path under the address. Nil when the address typed isn't an http(s) URL.
    func url(_ path: String) -> URL? {
        let trimmed = baseURL.trimmingCharacters(in: .whitespaces)
        guard let url = URL(string: trimmed), let scheme = url.scheme, ["http", "https"].contains(scheme), url.host != nil else { return nil }
        return url.appendingPathComponent(path)
    }
}

/// What the Settings screen keeps, shared by the app and its extensions. The API key is not here: it is a secret.
public struct GloseSettings: Equatable, Sendable, Codable {
    public var mode: TranslationMode
    public var provider: Provider
    public var language: ExplanationLanguage
    /// "Textes pro en local": nothing leaves the iPhone, the provider is never called.
    public var localOnly: Bool

    public init(mode: TranslationMode = .auto, provider: Provider = .openRouter, language: ExplanationLanguage = .french, localOnly: Bool = false) {
        self.mode = mode
        self.provider = provider
        self.language = language
        self.localOnly = localOnly
    }

    /// Whether the explanations wait for a key: the provider would be called, and can't be yet. Never with local
    /// only, where it isn't called.
    public func needsKey(_ key: String?) -> Bool {
        !localOnly && mode != .apple && provider.isOpenRouter && !provider.isSetUp(key: key)
    }

    /// Settings saved by an older version miss the newer keys: each takes its default.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let defaults = GloseSettings()
        mode = (try? container.decode(TranslationMode.self, forKey: .mode)) ?? defaults.mode
        provider = (try? container.decode(Provider.self, forKey: .provider)) ?? defaults.provider
        language = (try? container.decode(ExplanationLanguage.self, forKey: .language)) ?? defaults.language
        localOnly = (try? container.decode(Bool.self, forKey: .localOnly)) ?? defaults.localOnly
    }
}

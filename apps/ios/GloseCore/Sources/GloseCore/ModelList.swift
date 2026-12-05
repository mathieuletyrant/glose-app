import Foundation

/// A model the provider runs, as its list gives it.
public struct ProviderModel: Equatable, Sendable, Identifiable {
    /// What the settings keep and the provider is asked for ("google/gemini-3.5-flash-lite").
    public let id: String
    public let name: String
    /// Dollars for a thousand glosses, 0 for a free model. Nil when the provider gives no price (a server of one's own).
    public let costPerThousandGlosses: Double?
    /// Among the few to pick from first: see `ModelList`.
    public let isRecommended: Bool
}

/// The provider's models a gloss can be asked from (`GET /models`), the recommended ones first.
///
/// OpenRouter lists hundreds. Kept: those that answer text alone and take the JSON format the explainer asks for.
/// Recommended: the best of those, by the quality index OpenRouter gives, whose thousand glosses cost a dollar at
/// most. A server of one's own gives names only: every model is kept, none is recommended.
public struct ModelList: Sendable {
    /// A typical gloss: the instructions and a passage in, the JSON out.
    static let tokensIn = 600.0
    static let tokensOut = 250.0
    /// What a thousand glosses may cost, in dollars, for a model to be recommended.
    public static let recommendedCost = 1.0
    static let recommendedCount = 8

    private let provider: Provider
    private let key: String?
    private let transport: any HTTPTransport

    public init(provider: Provider, key: String?, transport: any HTTPTransport = URLSessionTransport()) {
        self.provider = provider
        self.key = key
        self.transport = transport
    }

    public func models() async throws(GlossFailure) -> [ProviderModel] {
        try await Self.read(provider.get("models", key: key, transport: transport))
    }

    /// The models of a provider's answer: the recommended ones by quality, then the others by name.
    static func read(_ body: Data) throws(GlossFailure) -> [ProviderModel] {
        guard let listed = try? JSONDecoder().decode(Listed.self, from: body) else { throw .unreadableAnswer }
        let usable = listed.data.filter(\.canGloss)
        let recommended = usable
            .filter(\.isCandidate)
            .sorted { ($0.quality ?? 0, $1.id) > ($1.quality ?? 0, $0.id) }
            .prefix(recommendedCount)
        let others = usable
            .filter { model in !recommended.contains { $0.id == model.id } }
            .sorted { $0.label.localizedCaseInsensitiveCompare($1.label) == .orderedAscending }
        return recommended.map { $0.model(recommended: true) } + others.map { $0.model(recommended: false) }
    }
}

private struct Listed: Decodable {
    var data: [Item]

    struct Item: Decodable {
        var id: String
        var name: String?
        var architecture: Architecture?
        var pricing: Pricing?
        var supportedParameters: [String]?
        var benchmarks: Benchmarks?

        enum CodingKeys: String, CodingKey {
            case id, name, architecture, pricing, benchmarks
            case supportedParameters = "supported_parameters"
        }

        var label: String { name ?? id }

        /// Text alone out, and the JSON format in. A list that says neither (a server of one's own) keeps its models.
        var canGloss: Bool {
            (architecture?.outputModalities).map { $0 == ["text"] } ?? true
                && supportedParameters.map { $0.contains("response_format") } ?? true
        }

        /// Dollars for a thousand glosses. OpenRouter prices a token, as text; a router that picks the model for
        /// you is priced -1: no price.
        var cost: Double? {
            guard let pricing, let prompt = Double(pricing.prompt ?? ""), let completion = Double(pricing.completion ?? ""),
                  prompt >= 0, completion >= 0
            else { return nil }
            return 1000 * (ModelList.tokensIn * prompt + ModelList.tokensOut * completion)
        }

        var quality: Double? { benchmarks?.artificialAnalysis?.intelligenceIndex }

        /// Measured, paid and cheap enough. A variant ("…:batch", "…:free") is its model at other terms, slower
        /// or limited: never recommended.
        var isCandidate: Bool {
            guard let cost, quality != nil, !id.contains(":") else { return false }
            return cost > 0 && cost <= ModelList.recommendedCost
        }

        func model(recommended: Bool) -> ProviderModel {
            ProviderModel(id: id, name: label, costPerThousandGlosses: cost, isRecommended: recommended)
        }
    }

    struct Architecture: Decodable {
        var outputModalities: [String]?

        enum CodingKeys: String, CodingKey {
            case outputModalities = "output_modalities"
        }
    }

    struct Pricing: Decodable {
        var prompt: String?
        var completion: String?
    }

    struct Benchmarks: Decodable {
        var artificialAnalysis: Index?

        enum CodingKeys: String, CodingKey {
            case artificialAnalysis = "artificial_analysis"
        }
    }

    struct Index: Decodable {
        var intelligenceIndex: Double?

        enum CodingKeys: String, CodingKey {
            case intelligenceIndex = "intelligence_index"
        }
    }
}

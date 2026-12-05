import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

/// What the API key spent this month, asked from the provider. Only OpenRouter says (`GET /key`): it is the key's own
/// count, the one that is billed, whatever used the key.
public struct Spending: Sendable {
    private let provider: Provider
    private let key: String?
    private let transport: any HTTPTransport

    public init(provider: Provider, key: String?, transport: any HTTPTransport = URLSessionTransport()) {
        self.provider = provider
        self.key = key
        self.transport = transport
    }

    /// In dollars, for the current UTC month (OpenRouter's month). Nil when the provider doesn't say, or has no key
    /// to say it for: nothing is called then.
    public func thisMonth() async throws(GlossFailure) -> Double? {
        guard provider.isOpenRouter, let key, !key.isEmpty else { return nil }
        let body = try await provider.get("key", key: key, transport: transport)
        guard let read = try? JSONDecoder().decode(KeyAnswer.self, from: body) else { throw .unreadableAnswer }
        return read.data.usageMonthly
    }
}

private struct KeyAnswer: Decodable {
    var data: Usage

    struct Usage: Decodable {
        var usageMonthly: Double

        enum CodingKeys: String, CodingKey {
            case usageMonthly = "usage_monthly"
        }
    }
}

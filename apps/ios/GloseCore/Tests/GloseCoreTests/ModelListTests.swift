import Foundation
import Testing
@testable import GloseCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct ModelListTests {
    private func openRouter() async throws -> [ProviderModel] {
        try await ModelList(provider: .openRouter, key: "sk-or-v1-test", transport: FakeTransport(fixture: "openrouter-models")).models()
    }

    @Test func asksTheProviderForItsModelsWithTheKey() async throws {
        let transport = try FakeTransport(fixture: "openrouter-models")
        _ = try await ModelList(provider: .openRouter, key: "sk-or-v1-test", transport: transport).models()

        let request = try #require(transport.requests.first)
        #expect(request.url?.absoluteString == "https://openrouter.ai/api/v1/models")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer sk-or-v1-test")
    }

    /// Best first, and by name of id when two are as good.
    @Test func theRecommendedAreTheBestCheapOnesBestFirst() async throws {
        let recommended = try await openRouter().filter(\.isRecommended)
        #expect(recommended.map(\.id) == [
            "anthropic/claude-haiku-5.5", "meta/muse-ember", "deepseek/deepseek-v4.1-flash-1017", "z-ai/glm-5.3",
            "thinkingmachines/inkling-2-small", "inclusionai/ling-3.1-flash", "xiaomi/mimo-v2.6-pro", "minimax/minimax-m3.1-flash",
        ])
        #expect(recommended.allSatisfy { ($0.costPerThousandGlosses ?? 9) <= ModelList.recommendedCost })
    }

    @Test func theOthersFollowByName() async throws {
        let others = try await openRouter().filter { !$0.isRecommended }.map(\.name)
        #expect(others == others.sorted { $0.localizedCaseInsensitiveCompare($1) == .orderedAscending })
        #expect(others.contains("Google: Gemini 3.5 Flash Lite"))
    }

    @Test func aModelThatCantGlossIsLeftOut() async throws {
        let ids = try await openRouter().map(\.id)
        // Answers more than text.
        #expect(!ids.contains("google/gemini-omni-1.2-flash"))
        // Doesn't take the JSON format.
        #expect(!ids.contains("inclusionai/ling-3.2-air"))
    }

    @Test(arguments: ["anthropic/claude-haiku-5.5:batch", "anthropic/claude-fable-5.1", "inclusionai/lingsante-3.1-air-vl", "~recursive/flint-latest:free"])
    func aVariantACostlyOneAndOneNotMeasuredAreListedNotRecommended(id: String) async throws {
        let model = try #require(try await openRouter().first { $0.id == id })
        #expect(!model.isRecommended)
    }

    @Test func theCostIsThatOfAThousandGlosses() async throws {
        let models = try await openRouter()
        // $0.30 and $2.50 a million tokens: 600 in and 250 out, a thousand times.
        #expect(abs((models.first { $0.id == "google/gemini-3.5-flash-lite" }?.costPerThousandGlosses ?? 0) - 0.805) < 0.0001)
        #expect(models.first { $0.id == "~recursive/flint-latest:free" }?.costPerThousandGlosses == 0)
    }

    @Test func aRouterThatPicksTheModelHasNoPriceToTell() throws {
        let router = #"{"data": [{"id": "openrouter/auto", "name": "Auto Router", "pricing": {"prompt": "-1", "completion": "-1"}}]}"#
        let models = try ModelList.read(Data(router.utf8))
        #expect(models == [ProviderModel(id: "openrouter/auto", name: "Auto Router", costPerThousandGlosses: nil, isRecommended: false)])
    }

    @Test func aServerOfOnesOwnListsItsModelsWithoutPriceNorRecommendation() async throws {
        let transport = try FakeTransport(fixture: "ollama-models")
        let provider = Provider(baseURL: "http://umbrel.local:11434/v1", model: "gemma")
        let models = try await ModelList(provider: provider, key: nil, transport: transport).models()

        #expect(models.map(\.id) == ["gemma3:12b", "translategemma:4b"])
        #expect(models.allSatisfy { !$0.isRecommended && $0.costPerThousandGlosses == nil })
        #expect(transport.requests.first?.value(forHTTPHeaderField: "Authorization") == nil)
    }

    @Test func anEmptyListIsEmpty() throws {
        #expect(try ModelList.read(Data(#"{"data": []}"#.utf8)).isEmpty)
    }

    @Test func aRefusedKeyIsSaid() async throws {
        let transport = try FakeTransport(fixture: "openrouter-401", status: 401)
        await #expect(throws: GlossFailure.keyRefused) {
            try await ModelList(provider: .openRouter, key: "wrong", transport: transport).models()
        }
    }

    @Test func noAnswerAtAllIsOffline() async {
        await #expect(throws: GlossFailure.offline) {
            try await ModelList(provider: .openRouter, key: "key", transport: FakeTransport(failing: .notConnectedToInternet)).models()
        }
    }

    @Test func anAnswerThatIsNoListIsUnreadable() async throws {
        let transport = try FakeTransport(fixture: "openrouter-key")
        await #expect(throws: GlossFailure.unreadableAnswer) {
            try await ModelList(provider: .openRouter, key: "key", transport: transport).models()
        }
    }

    @Test func anAddressThatIsNoneCantBeAsked() async {
        await #expect(throws: GlossFailure.explainerUnavailable) {
            try await ModelList(provider: Provider(baseURL: "umbrel", model: "gemma"), key: nil, transport: FakeTransport(failing: .badURL)).models()
        }
    }
}

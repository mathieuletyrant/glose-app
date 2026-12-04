import Foundation
import Testing
@testable import GloseCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct SpendingTests {
    @Test func asksOpenRouterWhatTheKeySpentThisMonth() async throws {
        let transport = try FakeTransport(fixture: "openrouter-key")
        let spent = try await Spending(provider: .openRouter, key: "sk-or-v1-test", transport: transport).thisMonth()

        #expect(spent == 0.42)
        let request = try #require(transport.requests.first)
        #expect(request.url?.absoluteString == "https://openrouter.ai/api/v1/key")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer sk-or-v1-test")
    }

    @Test(arguments: [nil, ""])
    func withoutAKeyNothingIsAsked(key: String?) async throws {
        let transport = try FakeTransport(fixture: "openrouter-key")
        #expect(try await Spending(provider: .openRouter, key: key, transport: transport).thisMonth() == nil)
        #expect(transport.requests.isEmpty)
    }

    @Test func aServerOfOnesOwnIsNotAsked() async throws {
        let transport = try FakeTransport(fixture: "openrouter-key")
        let provider = Provider(baseURL: "http://umbrel.local:11434/v1", model: "gemma")
        #expect(try await Spending(provider: provider, key: "any", transport: transport).thisMonth() == nil)
        #expect(transport.requests.isEmpty)
    }

    @Test func aRefusedKeyIsSaid() async throws {
        let transport = try FakeTransport(fixture: "openrouter-401", status: 401)
        await #expect(throws: GlossFailure.keyRefused) {
            try await Spending(provider: .openRouter, key: "wrong", transport: transport).thisMonth()
        }
    }

    @Test func noAnswerAtAllIsOffline() async {
        let transport = FakeTransport(failing: .notConnectedToInternet)
        await #expect(throws: GlossFailure.offline) {
            try await Spending(provider: .openRouter, key: "key", transport: transport).thisMonth()
        }
    }

    @Test func anAnswerWithoutTheMonthIsUnreadable() async throws {
        let transport = try FakeTransport(fixture: "openrouter-gloss")
        await #expect(throws: GlossFailure.unreadableAnswer) {
            try await Spending(provider: .openRouter, key: "key", transport: transport).thisMonth()
        }
    }

    @Test func anotherStatusIsSaidWithItsNumber() async throws {
        let transport = try FakeTransport(fixture: "openrouter-401", status: 500)
        await #expect(throws: GlossFailure.providerFailed(status: 500)) {
            try await Spending(provider: .openRouter, key: "key", transport: transport).thisMonth()
        }
    }
}

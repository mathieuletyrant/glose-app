import Foundation
import Testing
@testable import GloseCore
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

struct ProviderExplainerTests {
    @Test func readsTheGlossOfAnOpenRouterAnswer() async throws {
        let transport = try FakeTransport(fixture: "openrouter-gloss")
        let explainer = ProviderExplainer(settings: GloseSettings(), key: "sk-or-v1-test", transport: transport)

        let gloss = try await explainer.explain(sample)

        #expect(gloss.translation.hasPrefix("Tu peux t'attaquer au parcours d'onboarding ?"))
        #expect(gloss.tone == "Amical et détendu, aucune pression. Une vraie deadline quand même : jeudi.")
        #expect(gloss.expressions.map(\.term) == ["take a stab at", "circle back", "EOD", "left holding the bag"])
    }

    @Test func asksTheSettingsModelForJSONWithTheKey() async throws {
        let transport = try FakeTransport(fixture: "openrouter-gloss")
        let settings = GloseSettings(language: .simpleEnglish)
        _ = try await ProviderExplainer(settings: settings, key: "sk-or-v1-test", transport: transport).explain(sample)

        let request = try #require(transport.requests.first)
        #expect(request.url?.absoluteString == "https://openrouter.ai/api/v1/chat/completions")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer sk-or-v1-test")
        let body = try JSONDecoder().decode(ChatRequest.self, from: #require(request.httpBody))
        #expect(body.model == "google/gemini-3.5-flash-lite")
        #expect(body.responseFormat.type == "json_object")
        #expect(body.messages.map(\.role) == ["system", "user"])
        #expect(body.messages.first?.content.contains("simple English") == true)
        #expect(body.messages.last?.content == sample)
    }

    @Test func theModelIsToldOfNoLanguageThePassageWouldBeIn() {
        let instructions = ExplainerPrompt.instructions(.french)
        #expect(instructions.contains("another language, whichever it is"))
        #expect(!instructions.contains("English"))
        #expect(instructions.contains("already in French is given as it is"))
    }

    @Test func aServerOfOnesOwnIsCalledWithoutAKey() async throws {
        let transport = try FakeTransport(fixture: "ollama-fenced")
        let settings = GloseSettings(provider: Provider(baseURL: "http://umbrel.local:11434/v1/", model: "translategemma:4b"))
        let gloss = try await ProviderExplainer(settings: settings, key: nil, transport: transport).explain(sample)

        let request = try #require(transport.requests.first)
        #expect(request.url?.absoluteString == "http://umbrel.local:11434/v1/chat/completions")
        #expect(request.value(forHTTPHeaderField: "Authorization") == nil)
        #expect(request.value(forHTTPHeaderField: "X-Title") == nil)
        // The JSON sat in a code fence after a sentence; the empty tone, the doubled and the nameless expressions go.
        #expect(gloss == Gloss(translation: "Tout le monde sur le pont.", expressions: [Expression(term: "all hands on deck", meaning: "Chacun doit aider.")]))
    }

    @Test func aRefusedKeyIsSaid() async throws {
        let transport = try FakeTransport(fixture: "openrouter-401", status: 401)
        await #expect(throws: GlossFailure.keyRefused) {
            try await ProviderExplainer(settings: GloseSettings(), key: "wrong", transport: transport).explain(sample)
        }
    }

    @Test func anotherStatusIsSaidWithItsNumber() async throws {
        let transport = try FakeTransport(fixture: "openrouter-401", status: 502)
        await #expect(throws: GlossFailure.providerFailed(status: 502)) {
            try await ProviderExplainer(settings: GloseSettings(), key: "key", transport: transport).explain(sample)
        }
    }

    @Test func noAnswerAtAllIsOffline() async {
        let transport = FakeTransport(failing: .notConnectedToInternet)
        await #expect(throws: GlossFailure.offline) {
            try await ProviderExplainer(settings: GloseSettings(), key: "key", transport: transport).explain(sample)
        }
    }

    @Test func anAnswerThatIsNotACompletionIsUnreadable() async throws {
        // A 200 whose body is the error shape: no choices.
        let transport = try FakeTransport(fixture: "openrouter-401")
        await #expect(throws: GlossFailure.unreadableAnswer) {
            try await ProviderExplainer(settings: GloseSettings(), key: "key", transport: transport).explain(sample)
        }
    }

    @Test func anAddressThatIsNoURLCallsNothing() async throws {
        let transport = try FakeTransport(fixture: "openrouter-gloss")
        let settings = GloseSettings(provider: Provider(baseURL: "umbrel", model: "any"))
        await #expect(throws: GlossFailure.explainerUnavailable) {
            try await ProviderExplainer(settings: settings, key: nil, transport: transport).explain(sample)
        }
        #expect(transport.requests.isEmpty)
    }
}

struct ExplainerPromptTests {
    @Test func readsABareObject() throws {
        let gloss = try ExplainerPrompt.gloss(from: #"{"translation": " Bonjour ", "tone": "Neutre.", "expressions": []}"#)
        #expect(gloss == Gloss(translation: "Bonjour", tone: "Neutre."))
    }

    @Test func aMissingToneAndMissingExpressionsAreNone() throws {
        #expect(try ExplainerPrompt.gloss(from: #"{"translation": "Bonjour"}"#) == Gloss(translation: "Bonjour"))
    }

    @Test(arguments: ["", "I can't help with that.", "{}", #"{"translation": "  "}"#, "} {", #"{"translation": 3}"#])
    func anAnswerWithoutATranslationIsUnreadable(answer: String) {
        #expect(throws: GlossFailure.unreadableAnswer) { try ExplainerPrompt.gloss(from: answer) }
    }

    @Test func theInstructionsNameTheLanguageOfTheExplanations() {
        #expect(ExplainerPrompt.instructions(.french).contains("explained in French"))
        #expect(ExplainerPrompt.instructions(.simpleEnglish).contains("explained in simple English"))
    }
}

import Foundation
import Testing
@testable import GloseCore

struct SettingsTests {
    /// Defaults of its own, removed after: no test reads another's.
    private func withStore(_ body: (SettingsStore) throws -> Void) throws {
        let suite = "glose-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(SettingsStore(defaults: defaults))
    }

    @Test func anIPhoneThatSavedNothingHasTheDefaults() throws {
        try withStore { store in
            #expect(store.settings == GloseSettings(mode: .auto, provider: .openRouter, language: .french, localOnly: false))
        }
    }

    @Test func savedSettingsAreReadBack() throws {
        try withStore { store in
            let settings = GloseSettings(mode: .llm, provider: Provider(baseURL: "http://umbrel.local:11434/v1", model: "gemma"), language: .simpleEnglish, localOnly: true)
            store.settings = settings
            #expect(store.settings == settings)
        }
    }

    @Test func settingsOfAnOlderVersionTakeTheDefaultsForWhatTheyMiss() throws {
        let old = Data(#"{"mode": "apple", "language": "klingon"}"#.utf8)
        let settings = try JSONDecoder().decode(GloseSettings.self, from: old)
        #expect(settings == GloseSettings(mode: .apple))
    }

    @Test func openRouterNeedsAKeyAServerOfOnesOwnDoesNot() {
        #expect(!Provider.openRouter.isSetUp(key: nil))
        #expect(!Provider.openRouter.isSetUp(key: ""))
        #expect(Provider.openRouter.isSetUp(key: "sk-or-v1-test"))
        #expect(Provider(baseURL: "http://umbrel.local:11434/v1", model: "gemma").isSetUp(key: nil))
        #expect(!Provider(baseURL: "http://umbrel.local:11434/v1", model: "").isSetUp(key: nil))
        #expect(!Provider(baseURL: "not a url", model: "gemma").isSetUp(key: "key"))
    }

    @Test func theExplanationsWaitForAKeyOnlyWhenOpenRouterWouldBeCalled() {
        #expect(GloseSettings().needsKey(nil))
        #expect(GloseSettings().needsKey(""))
        #expect(!GloseSettings().needsKey("sk-or-v1-test"))
        #expect(!GloseSettings(localOnly: true).needsKey(nil))
        #expect(!GloseSettings(mode: .apple).needsKey(nil))
        #expect(!GloseSettings(provider: Provider(baseURL: "http://umbrel.local:11434/v1", model: "gemma")).needsKey(nil))
    }

    @Test func theKeyIsKeptAndAnEmptyOneRemovesIt() {
        let secrets = MemorySecrets()
        #expect(secrets.apiKey == nil)
        secrets.apiKey = "sk-or-v1-test"
        #expect(secrets.apiKey == "sk-or-v1-test")
        secrets.apiKey = ""
        #expect(secrets.apiKey == nil)
        #expect(secrets.keep(apiKey: "sk-or-v1-kept"))
        #expect(secrets.apiKey == "sk-or-v1-kept")
        #expect(!RefusingSecrets().keep(apiKey: "sk-or-v1-lost"))
    }
}

struct PanelStateTests {
    private let gloss = Gloss(translation: "En contexte")

    @Test func nothingYetIsWaitingWithoutATranslation() {
        let state = PanelState()
        #expect(state.translation == nil)
        #expect(state.isWaiting)
        #expect(!state.isRefining)
    }

    @Test func applesTranslationShowsWhileTheGlossIsRefined() {
        var state = PanelState()
        state.apply(.quickTranslation("Rapide"))
        #expect(state.translation == "Rapide")
        #expect(state.isRefining)
    }

    @Test func theGlossReplacesApplesTranslation() {
        var state = PanelState()
        state.apply(.quickTranslation("Rapide"))
        state.apply(.gloss(gloss))
        #expect(state.translation == "En contexte")
        #expect(!state.isRefining)
        #expect(!state.isWaiting)
    }

    @Test func aFailureKeepsApplesTranslation() {
        var state = PanelState()
        state.apply(.quickTranslation("Rapide"))
        state.apply(.failed(.offline))
        #expect(state.translation == "Rapide")
        #expect(state.failure == .offline)
        #expect(state.failures == [.offline])
        #expect(!state.isRefining)
    }

    @Test func aMissingQuickTranslationIsNotSaidWhileTheGlossMayCome() {
        var state = PanelState()
        state.apply(.noQuickTranslation(.translatorUnavailable))
        #expect(state.failures.isEmpty)
        #expect(state.isWaiting)
    }

    @Test func aMissingQuickTranslationIsNotSaidOnceTheGlossIsThere() {
        var state = PanelState()
        state.apply(.noQuickTranslation(.translatorUnavailable))
        state.apply(.gloss(gloss))
        #expect(state.failures.isEmpty)
    }

    @Test func whenNeitherAnsweredBothReasonsAreSaidApplesFirst() {
        var state = PanelState()
        state.apply(.noQuickTranslation(.translatorUnavailable))
        state.apply(.failed(.explainerUnavailable))
        #expect(state.failures == [.translatorUnavailable, .explainerUnavailable])
    }

    @Test func appleModeEndsOnItsTranslation() {
        var state = PanelState()
        state.apply(.quickTranslation("Rapide"))
        state.finish()
        #expect(state.translation == "Rapide")
        #expect(!state.isRefining)
        #expect(state.failure == nil)
    }
}

/// A Keychain that keeps nothing: what a build signed without its Keychain group does.
private struct RefusingSecrets: SecretStore {
    func read(_: String) -> String? { nil }
    func write(_: String, for _: String) -> Bool { false }
}

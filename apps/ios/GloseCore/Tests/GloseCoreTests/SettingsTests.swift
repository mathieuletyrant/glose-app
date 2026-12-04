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

    @Test func theMonthsSpendingAddsUpAndStartsAgainTheNextMonth() throws {
        try withStore { store in
            let december = Date(timeIntervalSince1970: 1_796_400_000)
            let january = december.addingTimeInterval(40 * 86_400)
            #expect(store.cost(inMonthOf: december) == 0)
            store.addCost(0.25, on: december)
            store.addCost(0.5, on: december)
            #expect(store.cost(inMonthOf: december) == 0.75)
            #expect(store.cost(inMonthOf: january) == 0)
        }
    }

    @Test func aMonthIsTheCalendarsOwn() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: "Europe/Paris"))
        // 2026-12-31 23:30 UTC is already January in Paris.
        let newYearsEve = try #require(ISO8601DateFormatter().date(from: "2026-12-31T23:30:00Z"))
        #expect(SettingsStore.month(of: newYearsEve, calendar: calendar) == "2027-01")
    }

    @Test func openRouterNeedsAKeyAServerOfOnesOwnDoesNot() {
        #expect(!Provider.openRouter.isSetUp(key: nil))
        #expect(!Provider.openRouter.isSetUp(key: ""))
        #expect(Provider.openRouter.isSetUp(key: "sk-or-v1-test"))
        #expect(Provider(baseURL: "http://umbrel.local:11434/v1", model: "gemma").isSetUp(key: nil))
        #expect(!Provider(baseURL: "http://umbrel.local:11434/v1", model: "").isSetUp(key: nil))
        #expect(!Provider(baseURL: "not a url", model: "gemma").isSetUp(key: "key"))
    }

    @Test func theKeyIsKeptAndAnEmptyOneRemovesIt() {
        let secrets = MemorySecrets()
        #expect(secrets.apiKey == nil)
        secrets.apiKey = "sk-or-v1-test"
        #expect(secrets.apiKey == "sk-or-v1-test")
        secrets.apiKey = ""
        #expect(secrets.apiKey == nil)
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
        #expect(!state.isRefining)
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

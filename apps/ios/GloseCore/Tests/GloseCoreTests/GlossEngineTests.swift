import Testing
@testable import GloseCore

struct GlossEngineTests {
    private let gloss = Gloss(translation: "Tu peux t'y attaquer ?", tone: "Amical.", expressions: [Expression(term: "take a stab at", meaning: "Essayer.")])

    private func engine(_ mode: TranslationMode, _ translator: FakeTranslator = FakeTranslator(), _ explainers: [FakeExplainer]) -> GlossEngine {
        GlossEngine(mode: mode, translator: translator, explainers: explainers)
    }

    @Test func autoShowsApplesTranslationThenTheGloss() async {
        let steps = await collect(engine(.auto, FakeTranslator(), [FakeExplainer(answer: .success(gloss), delay: .milliseconds(80))]).steps(for: sample))
        #expect(steps == [.quickTranslation("Tu peux essayer ?"), .gloss(gloss)])
    }

    @Test func aQuickTranslationThatComesAfterTheGlossIsDropped() async {
        let late = FakeTranslator(delay: .milliseconds(80))
        let steps = await collect(engine(.auto, late, [FakeExplainer(answer: .success(gloss))]).steps(for: sample))
        #expect(steps == [.gloss(gloss)])
    }

    @Test func autoWithoutApplesTranslationStillGivesTheGloss() async {
        let missing = FakeTranslator(answer: .failure(.translatorUnavailable))
        let steps = await collect(engine(.auto, missing, [FakeExplainer(answer: .success(gloss), delay: .milliseconds(80))]).steps(for: sample))
        #expect(steps == [.noQuickTranslation(.translatorUnavailable), .gloss(gloss)])
    }

    @Test func autoSaysBothReasonsWhenNeitherAppleNorAnExplainerAnswers() async {
        let missing = FakeTranslator(answer: .failure(.translatorUnavailable))
        let none = FakeExplainer(answer: .failure(.explainerUnavailable), delay: .milliseconds(80))
        let steps = await collect(engine(.auto, missing, [none]).steps(for: sample))
        #expect(steps == [.noQuickTranslation(.translatorUnavailable), .failed(.explainerUnavailable)])
    }

    @Test func aMissingQuickTranslationIsNotSaidAfterTheGloss() async {
        let late = FakeTranslator(answer: .failure(.translatorUnavailable), delay: .milliseconds(80))
        let steps = await collect(engine(.auto, late, [FakeExplainer(answer: .success(gloss))]).steps(for: sample))
        #expect(steps == [.gloss(gloss)])
    }

    @Test func autoKeepsTheQuickTranslationWhenTheExplainerFails() async {
        let offline = FakeExplainer(answer: .failure(.offline), delay: .milliseconds(80))
        let steps = await collect(engine(.auto, FakeTranslator(), [offline]).steps(for: sample))
        #expect(steps == [.quickTranslation("Tu peux essayer ?"), .failed(.offline)])
    }

    @Test func appleModeNeverCallsAnExplainer() async {
        let steps = await collect(engine(.apple, FakeTranslator(), [FakeExplainer(answer: .success(gloss))]).steps(for: sample))
        #expect(steps == [.quickTranslation("Tu peux essayer ?")])
    }

    @Test func appleModeSaysWhenTheTranslationIsMissing() async {
        let missing = FakeTranslator(answer: .failure(.translatorUnavailable))
        let steps = await collect(engine(.apple, missing, []).steps(for: sample))
        #expect(steps == [.failed(.translatorUnavailable)])
    }

    @Test func llmModeWaitsForTheGlossAlone() async {
        let steps = await collect(engine(.llm, FakeTranslator(), [FakeExplainer(answer: .success(gloss))]).steps(for: sample))
        #expect(steps == [.gloss(gloss)])
    }

    @Test func theNextExplainerAnswersWhenTheFirstFails() async {
        let steps = await collect(engine(.llm, FakeTranslator(), [FakeExplainer(answer: .failure(.offline)), FakeExplainer(answer: .success(gloss))]).steps(for: sample))
        #expect(steps == [.gloss(gloss)])
    }

    @Test func theFirstExplainersFailureIsTheOneReported() async {
        let steps = await collect(engine(.llm, FakeTranslator(), [FakeExplainer(answer: .failure(.keyRefused)), FakeExplainer(answer: .failure(.explainerUnavailable))]).steps(for: sample))
        #expect(steps == [.failed(.keyRefused)])
    }

    @Test func noExplainerAtAllIsAFailure() async {
        let steps = await collect(engine(.llm, FakeTranslator(), []).steps(for: sample))
        #expect(steps == [.failed(.explainerUnavailable)])
    }

    @Test func anEmptyPassageIsRefusedWithoutACall() async {
        let steps = await collect(engine(.auto, FakeTranslator(), [FakeExplainer()]).steps(for: "  \n "))
        #expect(steps == [.failed(.emptyPassage)])
    }

    private let fromProvider = Gloss(translation: "provider")
    private let fromIPhone = Gloss(translation: "iPhone")

    private func settingsEngine(_ settings: GloseSettings, provider: FakeExplainer?) -> GlossEngine {
        GlossEngine(settings: settings, translator: FakeTranslator(), provider: provider, local: FakeExplainer(answer: .success(fromIPhone)))
    }

    @Test func theProviderExplainsWhenItIsSetUp() async {
        let steps = await collect(settingsEngine(GloseSettings(mode: .llm), provider: FakeExplainer(answer: .success(fromProvider))).steps(for: sample))
        #expect(steps == [.gloss(fromProvider)])
    }

    @Test func theIPhoneExplainsWithoutNetwork() async {
        let steps = await collect(settingsEngine(GloseSettings(mode: .llm), provider: FakeExplainer(answer: .failure(.offline))).steps(for: sample))
        #expect(steps == [.gloss(fromIPhone)])
    }

    @Test func theIPhoneExplainsWithoutAProvider() async {
        let steps = await collect(settingsEngine(GloseSettings(mode: .llm), provider: nil).steps(for: sample))
        #expect(steps == [.gloss(fromIPhone)])
    }

    @Test func localOnlyNeverCallsTheProvider() async {
        let steps = await collect(settingsEngine(GloseSettings(mode: .llm, localOnly: true), provider: FakeExplainer(answer: .success(fromProvider))).steps(for: sample))
        #expect(steps == [.gloss(fromIPhone)])
    }

    @Test func localOnlyWithoutTheIPhonesModelSaysSoRatherThanAskingForAKey() async {
        let settings = GloseSettings(mode: .llm, localOnly: true)
        let engine = GlossEngine(settings: settings, translator: FakeTranslator(), provider: FakeExplainer(answer: .success(fromProvider)), local: FakeExplainer(answer: .failure(.explainerUnavailable)))
        #expect(await collect(engine.steps(for: sample)) == [.failed(.localOnlyUnavailable)])
    }

    @Test func withoutLocalOnlyAMissingExplainerStaysAMissingExplainer() async {
        let engine = GlossEngine(settings: GloseSettings(mode: .llm), translator: FakeTranslator(), provider: nil, local: FakeExplainer(answer: .failure(.explainerUnavailable)))
        #expect(await collect(engine.steps(for: sample)) == [.failed(.explainerUnavailable)])
    }
}

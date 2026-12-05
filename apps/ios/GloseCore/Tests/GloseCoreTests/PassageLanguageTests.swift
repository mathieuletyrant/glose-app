import Testing
@testable import GloseCore

struct PassageLanguageTests {
    @Test(arguments: ["en", "es", "pt-BR", "zh-Hans", "ja"])
    func anyOtherLanguageIsTranslatedFromItself(language: String) {
        #expect(PassageLanguage.toTranslate(sample, detector: FakeDetector(language: language)) == language)
    }

    @Test(arguments: ["fr", "fr-CA", "FR", "fr_FR"])
    func aPassageInTheReadersLanguageIsNotTranslated(language: String) {
        #expect(PassageLanguage.toTranslate("Bonjour à tous", detector: FakeDetector(language: language)) == nil)
    }

    @Test(arguments: [nil, "", "  "])
    func aLanguageTheDetectorCantTellIsNotTranslated(language: String?) {
        #expect(PassageLanguage.toTranslate("???", detector: FakeDetector(language: language)) == nil)
    }
}

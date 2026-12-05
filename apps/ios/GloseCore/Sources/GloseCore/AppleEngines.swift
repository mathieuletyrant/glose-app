#if canImport(Translation) && canImport(FoundationModels)
import Foundation
import FoundationModels
import Translation

/// Apple's Translation, from the passage's language to French, when both are installed on the iPhone: instant and
/// offline.
public struct AppleTranslator: Translator {
    public static let english = Locale.Language(identifier: "en")
    public static let french = Locale.Language(identifier: PassageLanguage.reader)

    private let detector: any LanguageDetector

    public init(detector: any LanguageDetector = AppleLanguageDetector()) {
        self.detector = detector
    }

    /// Whether English and French, the languages most passages need, are on the iPhone. When not, the Settings offer
    /// their download; another language is downloaded in Apple's Translate app.
    public static func isInstalled() async -> Bool {
        await LanguageAvailability().status(from: english, to: french) == .installed
    }

    public func translate(_ passage: String) async throws(GlossFailure) -> String {
        guard let language = PassageLanguage.toTranslate(passage, detector: detector) else { throw .translatorUnavailable }
        let source = Locale.Language(identifier: language)
        // A language to download would ask the user first: the panel has no time for that, the explainer answers.
        guard await LanguageAvailability().status(from: source, to: Self.french) == .installed else { throw .translatorUnavailable }
        do {
            return try await TranslationSession(installedSource: source, target: Self.french).translate(passage).targetText
        } catch {
            throw .translatorUnavailable
        }
    }
}

/// The explainer that runs on the iPhone (Apple's Foundation Models): free, offline, nothing leaves the device.
/// Missing when Apple Intelligence is off, not available in the region, or still downloading its model.
public struct LocalExplainer: Explainer {
    private let language: ExplanationLanguage

    public init(language: ExplanationLanguage) {
        self.language = language
    }

    public func explain(_ passage: String) async throws(GlossFailure) -> Gloss {
        guard case .available = SystemLanguageModel.default.availability else { throw .explainerUnavailable }
        let answer: LocalGloss
        do {
            let session = LanguageModelSession(instructions: ExplainerPrompt.task(language))
            answer = try await session.respond(to: passage, generating: LocalGloss.self).content
        } catch {
            throw .explainerUnavailable
        }
        return try ExplainerPrompt.gloss(
            translation: answer.translation,
            tone: answer.tone,
            expressions: answer.expressions.map { ($0.term, $0.meaning) }
        )
    }
}

/// The shape the iPhone's model fills: the gloss's fields, each with its guide.
@Generable
struct LocalGloss {
    @Guide(description: "The passage in natural French, in context: idioms and jargon by their meaning, never word for word. Proper nouns and acronyms stay as they are. A passage already in French is given as it is.")
    var translation: String
    @Guide(description: "One short sentence on the register and the intent of the passage. An empty string for a single word or a neutral sentence.")
    var tone: String
    @Guide(description: "The idioms, phrasal verbs, jargon and acronyms of the passage a French speaker may not know, in the order they appear, at most 6.")
    var expressions: [LocalExpression]
}

@Generable
struct LocalExpression {
    @Guide(description: "The expression, exactly as written in the passage.")
    var term: String
    @Guide(description: "What it means here, in one short sentence.")
    var meaning: String
}

public extension GlossEngine {
    /// The engine of the app and its extensions: Apple's translation, the provider when it is set up, and the
    /// iPhone's own model.
    static func live(store: SettingsStore = .shared, secrets: any SecretStore = Keychain()) -> GlossEngine {
        let settings = store.settings
        let key = secrets.apiKey
        var provider: ProviderExplainer?
        if settings.provider.isSetUp(key: key) {
            provider = ProviderExplainer(settings: settings, key: key)
        }
        return GlossEngine(settings: settings, translator: AppleTranslator(), provider: provider, local: LocalExplainer(language: settings.language))
    }
}
#endif

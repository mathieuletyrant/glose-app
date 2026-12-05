/// What Glose gives for a passage: its translation in context, its tone, and the expressions worth knowing.
public struct Gloss: Equatable, Sendable, Codable {
    public var translation: String
    /// The register and the intent, in one sentence. Nil for a word or a neutral sentence.
    public var tone: String?
    public var expressions: [Expression]

    public init(translation: String, tone: String? = nil, expressions: [Expression] = []) {
        self.translation = translation
        self.tone = tone
        self.expressions = expressions
    }
}

/// An idiom, a phrasal verb, a piece of jargon or an acronym of the passage, with what it means there.
public struct Expression: Equatable, Sendable, Codable, Identifiable {
    /// As written in the passage.
    public var term: String
    public var meaning: String

    public var id: String { term }

    public init(term: String, meaning: String) {
        self.term = term
        self.meaning = meaning
    }
}

/// Why a passage got no gloss, or no translation.
public enum GlossFailure: Error, Equatable, Sendable {
    /// Nothing but spaces was shared.
    case emptyPassage
    /// The provider couldn't be reached.
    case offline
    /// The provider refused the API key (401, 403).
    case keyRefused
    /// The provider answered another error.
    case providerFailed(status: Int)
    /// The model's answer isn't the JSON asked for.
    case unreadableAnswer
    /// Apple's translation isn't there: the passage's language or French isn't installed on this iPhone, the
    /// language couldn't be told, or the passage is in French already.
    case translatorUnavailable
    /// No explainer can answer: no provider set up, and the iPhone's own model is off or missing.
    case explainerUnavailable
    /// Local only is on, and the iPhone's own model is off or missing: nothing else may explain.
    case localOnlyUnavailable
    /// The capture couldn't be read, or holds no text.
    case unreadableCapture
}

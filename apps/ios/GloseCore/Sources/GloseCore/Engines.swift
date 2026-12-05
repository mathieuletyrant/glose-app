/// Translates a passage at once, from its language, without its context: Apple's Translation on the iPhone.
public protocol Translator: Sendable {
    func translate(_ passage: String) async throws(GlossFailure) -> String
}

/// Makes the gloss of a passage with a language model: the provider's, or the iPhone's own.
public protocol Explainer: Sendable {
    func explain(_ passage: String) async throws(GlossFailure) -> Gloss
}

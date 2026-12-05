import Foundation

/// Says what language a passage is written in: a BCP 47 code ("en", "pt-BR", "zh-Hans"), nil when it can't tell.
public protocol LanguageDetector: Sendable {
    func language(of passage: String) -> String?
}

/// The rules about a passage's language: any language is read, and French is the reader's.
public enum PassageLanguage {
    /// The reader's language: what a passage is translated into.
    public static let reader = "fr"

    /// The language the translator translates the passage from. Nil when the detector can't tell, and when the
    /// passage is in the reader's language already: there is nothing to translate then.
    public static func toTranslate(_ passage: String, detector: any LanguageDetector) -> String? {
        guard let language = detector.language(of: passage)?.trimmingCharacters(in: .whitespaces), !language.isEmpty else { return nil }
        return base(language) == base(reader) ? nil : language
    }

    /// "fr" of "fr-CA": a region or a script doesn't make another language to translate from.
    private static func base(_ language: String) -> String {
        language.split(whereSeparator: { $0 == "-" || $0 == "_" }).first.map { $0.lowercased() } ?? ""
    }
}

#if canImport(NaturalLanguage)
import NaturalLanguage

/// Apple's language recognizer, on the iPhone.
public struct AppleLanguageDetector: LanguageDetector {
    public init() {}

    public func language(of passage: String) -> String? {
        NLLanguageRecognizer.dominantLanguage(for: passage)?.rawValue
    }
}
#endif

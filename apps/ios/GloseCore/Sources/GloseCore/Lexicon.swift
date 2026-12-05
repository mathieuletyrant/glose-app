import Foundation

/// An expression kept in the lexicon, with the passage it was met in.
public struct LexiconEntry: Equatable, Sendable, Identifiable {
    public var term: String
    public var meaning: String
    public var theme: String?
    /// The passage the expression was met in.
    public var context: String?
    /// The day it was kept, "2026-12-05".
    public var added: String?
    /// Lines of the file Glose doesn't know: kept as they are, so what someone else wrote there isn't lost.
    public var others: [String]

    public var id: String { Lexicon.key(term) }

    public init(term: String, meaning: String, theme: String? = nil, context: String? = nil, added: String? = nil, others: [String] = []) {
        self.term = term
        self.meaning = meaning
        self.theme = theme
        self.context = context
        self.added = added
        self.others = others
    }
}

/// The expressions Glose explained, kept to be read again and reviewed. It is a Markdown file the reader, or their
/// assistant, can read and edit: a `## term` per entry, then `- fr:`, `- thème:`, `- contexte:` and `- ajouté:`.
public struct Lexicon: Equatable, Sendable {
    /// What the file says before its first entry.
    public var preamble: [String]
    /// The latest kept first.
    public var entries: [LexiconEntry]

    public init(entries: [LexiconEntry] = [], preamble: [String] = ["# Lexique"]) {
        self.entries = entries
        self.preamble = preamble
    }

    /// Two spellings of one expression ("Circle back", "circle  back") are one entry.
    static func key(_ term: String) -> String {
        term.lowercased().split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    /// Keeps a gloss's expressions, with the passage as their context. An expression already there stays as it is:
    /// its entry may have been corrected by hand. False when nothing was added.
    @discardableResult public mutating func keep(_ expressions: [Expression], from passage: String, on day: String) -> Bool {
        let context = Self.oneLine(passage)
        var known = Set(entries.map(\.id))
        var added: [LexiconEntry] = []
        for expression in expressions {
            let term = Self.oneLine(expression.term)
            guard !term.isEmpty, known.insert(Self.key(term)).inserted else { continue }
            added.append(LexiconEntry(term: term, meaning: Self.oneLine(expression.meaning), context: context.isEmpty ? nil : context, added: day))
        }
        entries.insert(contentsOf: added, at: 0)
        return !added.isEmpty
    }

    /// False when the lexicon had no such expression.
    @discardableResult public mutating func remove(_ term: String) -> Bool {
        let count = entries.count
        entries.removeAll { $0.id == Self.key(term) }
        return entries.count != count
    }

    /// This lexicon with the entries of another it doesn't have, after its own.
    public func merging(_ other: Lexicon) -> Lexicon {
        let known = Set(entries.map(\.id))
        return Lexicon(entries: entries + other.entries.filter { !known.contains($0.id) }, preamble: preamble)
    }

    /// The entries whose expression, meaning or context holds the words searched. All of them for an empty search.
    public func matching(_ search: String) -> [LexiconEntry] {
        let search = Self.key(search)
        guard !search.isEmpty else { return entries }
        return entries.filter { entry in
            [entry.term, entry.meaning, entry.context ?? ""].contains { Self.key($0).contains(search) }
        }
    }

    /// A context is one line of the file, and short: a long passage is cut.
    private static func oneLine(_ text: String) -> String {
        let line = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return line.count > 240 ? line.prefix(240) + "…" : line
    }
}

public extension Lexicon {
    /// Reads the file. A line that isn't understood is kept with its entry.
    init(markdown: String) {
        var preamble: [String] = []
        var entries: [LexiconEntry] = []
        for line in markdown.split(separator: "\n", omittingEmptySubsequences: false).map(String.init) {
            if line.hasPrefix("## ") {
                entries.append(LexiconEntry(term: String(line.dropFirst(3)).trimmingCharacters(in: .whitespaces), meaning: ""))
            } else if entries.isEmpty {
                preamble.append(line)
            } else if !line.trimmingCharacters(in: .whitespaces).isEmpty {
                Self.read(line, into: &entries[entries.count - 1])
            }
        }
        while preamble.last?.trimmingCharacters(in: .whitespaces).isEmpty == true { preamble.removeLast() }
        var known = Set<String>()
        self.init(entries: entries.filter { !$0.term.isEmpty && known.insert($0.id).inserted }, preamble: preamble)
    }

    /// The file.
    var markdown: String {
        var lines = preamble
        for entry in entries {
            if !lines.isEmpty { lines.append("") }
            lines.append("## \(entry.term)")
            if !entry.meaning.isEmpty { lines.append("- fr: \(entry.meaning)") }
            if let theme = entry.theme { lines.append("- thème: \(theme)") }
            if let context = entry.context { lines.append("- contexte: \"\(context)\"") }
            if let added = entry.added { lines.append("- ajouté: \(added)") }
            lines += entry.others
        }
        return lines.joined(separator: "\n") + "\n"
    }

    private static func read(_ line: String, into entry: inout LexiconEntry) {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("- "), let colon = trimmed.firstIndex(of: ":") else {
            entry.others.append(line)
            return
        }
        let name = trimmed[trimmed.index(trimmed.startIndex, offsetBy: 2)..<colon].trimmingCharacters(in: .whitespaces).lowercased()
        let value = trimmed[trimmed.index(after: colon)...].trimmingCharacters(in: .whitespaces)
        switch name {
        case "fr": entry.meaning = value
        case "thème", "theme": entry.theme = value
        case "contexte": entry.context = unquoted(value)
        case "ajouté", "ajoute": entry.added = value
        default: entry.others.append(line)
        }
    }

    private static func unquoted(_ value: String) -> String {
        guard value.count >= 2, let first = value.first, let last = value.last, "\"«“".contains(first), "\"»”".contains(last) else { return value }
        return String(value.dropFirst().dropLast()).trimmingCharacters(in: .whitespaces)
    }
}

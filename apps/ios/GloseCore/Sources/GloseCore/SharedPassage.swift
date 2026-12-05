import Foundation

/// The passage in what an app shares. Apps don't agree on the shape: a string, a styled text, the bytes of a text,
/// or a file that holds it.
public enum SharedPassage {
    /// The text of one shared value. Nil when it holds none.
    public static func text(of value: Any?) -> String? {
        switch value {
        case let text as String: kept(text)
        case let styled as NSAttributedString: kept(styled.string)
        case let data as Data: kept(String(data: data, encoding: .utf8))
        // A web address is no passage: only a file is read.
        case let file as URL where file.isFileURL: kept(try? String(contentsOf: file, encoding: .utf8))
        default: nil
        }
    }

    /// The passage of a share: its texts, one per line, or what the app said of the share when it attached none.
    public static func passage(texts: [String], content: String?) -> String {
        let texts = texts.compactMap(kept)
        return texts.isEmpty ? kept(content) ?? "" : texts.joined(separator: "\n")
    }

    private static func kept(_ text: String?) -> String? {
        guard let text = text?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return text
    }
}

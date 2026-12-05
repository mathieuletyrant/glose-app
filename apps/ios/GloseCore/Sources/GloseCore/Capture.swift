import Foundation

/// A line of text read on a capture, and where it is: a box in fractions of the image, from its top left corner.
public struct ScreenLine: Equatable, Sendable, Identifiable {
    public var text: String
    public var box: Box

    public var id: String { "\(box.left)-\(box.top)-\(text)" }

    public init(text: String, box: Box) {
        self.text = text
        self.box = box
    }

    /// A rectangle in fractions (0 to 1) of the image's width and height, from its top left corner.
    public struct Box: Equatable, Sendable {
        public var left: Double
        public var top: Double
        public var width: Double
        public var height: Double

        public init(left: Double, top: Double, width: Double, height: Double) {
            self.left = left
            self.top = top
            self.width = width
            self.height = height
        }

        var bottom: Double { top + height }

        func union(_ other: Box) -> Box {
            let edge = min(left, other.left)
            let start = min(top, other.top)
            return Box(left: edge, top: start, width: max(left + width, other.left + other.width) - edge, height: max(bottom, other.bottom) - start)
        }
    }
}

/// Reads the lines of text of a capture, on the iPhone.
public protocol TextRecognizer: Sendable {
    func lines(in image: Data) async throws(GlossFailure) -> [ScreenLine]
}

/// The rules about a capture: which of its lines make a passage to touch, and the passage of the whole screen.
public enum Capture {
    /// The passages of a capture, from top to bottom: the lines a sentence wraps over are one passage, and what
    /// holds no word (a clock, a battery level, a lone letter) is dropped.
    public static func passages(of lines: [ScreenLine]) -> [ScreenLine] {
        let read = lines
            .map { ScreenLine(text: $0.text.trimmingCharacters(in: .whitespacesAndNewlines), box: $0.box) }
            .filter { hasAWord($0.text) }
            .sorted { ($0.box.top, $0.box.left) < ($1.box.top, $1.box.left) }
        var passages: [ScreenLine] = []
        for line in read {
            if let last = passages.last, continues(last, with: line) {
                passages[passages.count - 1] = ScreenLine(text: last.text + " " + line.text, box: last.box.union(line.box))
            } else {
                passages.append(line)
            }
        }
        return passages
    }

    /// "Tout l'écran": every passage, one per line.
    public static func whole(_ passages: [ScreenLine]) -> String {
        passages.map(\.text).joined(separator: "\n")
    }

    private static func hasAWord(_ text: String) -> Bool {
        text.filter(\.isLetter).count >= 2
    }

    /// A line continues a passage when it sits right under it, starts at the same edge, and the passage's last line
    /// didn't end its sentence.
    private static func continues(_ passage: ScreenLine, with line: ScreenLine) -> Bool {
        guard let end = passage.text.last, !".?!:…".contains(end) else { return false }
        let gap = line.box.top - passage.box.bottom
        return gap < line.box.height * 0.7 && gap > -line.box.height * 0.5 && abs(line.box.left - passage.box.left) < 0.03
    }
}

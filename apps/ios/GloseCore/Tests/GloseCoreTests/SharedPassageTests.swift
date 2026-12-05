import Foundation
import Testing
@testable import GloseCore

struct SharedPassageTests {
    @Test func aStringIsThePassage() {
        #expect(SharedPassage.text(of: "  take a stab at it \n") == "take a stab at it")
    }

    @Test func aStyledTextGivesItsString() {
        #expect(SharedPassage.text(of: NSAttributedString(string: "ballpark figure")) == "ballpark figure")
    }

    @Test func theBytesOfATextAreRead() {
        #expect(SharedPassage.text(of: Data("circle back".utf8)) == "circle back")
        #expect(SharedPassage.text(of: Data([0xFF, 0xFE, 0xFD])) == nil)
    }

    @Test func aFileOfTextIsReadAndAWebAddressIsNot() throws {
        let file = FileManager.default.temporaryDirectory.appendingPathComponent("shared-\(UUID().uuidString).txt")
        try Data("low-hanging fruit".utf8).write(to: file)
        defer { try? FileManager.default.removeItem(at: file) }
        #expect(SharedPassage.text(of: file) == "low-hanging fruit")
        #expect(SharedPassage.text(of: URL(string: "https://example.com/article")) == nil)
        #expect(SharedPassage.text(of: file.appendingPathExtension("missing")) == nil)
    }

    @Test func nothingOrSpacesIsNoText() {
        #expect(SharedPassage.text(of: nil) == nil)
        #expect(SharedPassage.text(of: " \n ") == nil)
        #expect(SharedPassage.text(of: 42) == nil)
    }

    @Test func thePassageIsTheTextsOnePerLine() {
        #expect(SharedPassage.passage(texts: ["one", " ", "two"], content: "ignored") == "one\ntwo")
    }

    @Test func withoutAnAttachedTextThePassageIsWhatTheAppSaidOfTheShare() {
        #expect(SharedPassage.passage(texts: [], content: " the selection ") == "the selection")
        #expect(SharedPassage.passage(texts: [], content: nil).isEmpty)
    }
}

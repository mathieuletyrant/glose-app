import Testing
@testable import GloseCore

struct CaptureTests {
    private func line(_ text: String, left: Double = 0.1, top: Double, height: Double = 0.03) -> ScreenLine {
        ScreenLine(text: text, box: .init(left: left, top: top, width: 0.8, height: height))
    }

    @Test func aSentenceThatWrapsIsOnePassage() {
        let passages = Capture.passages(of: [line("Headcount is flat, so we have to", top: 0.20), line("be ruthless about scope.", top: 0.235)])
        #expect(passages.map(\.text) == ["Headcount is flat, so we have to be ruthless about scope."])
        #expect(passages[0].box == .init(left: 0.1, top: 0.20, width: 0.8, height: 0.065))
    }

    @Test func aLineAfterAnEndedSentenceIsAnotherPassage() {
        let passages = Capture.passages(of: [line("Let's not boil the ocean.", top: 0.20), line("Alex owns the API", top: 0.235)])
        #expect(passages.map(\.text) == ["Let's not boil the ocean.", "Alex owns the API"])
    }

    @Test func aLineFurtherDownOrIndentedIsAnotherPassage() {
        let passages = Capture.passages(of: [line("Q1 planning", top: 0.10), line("Payments revamp", top: 0.30), line("is a moonshot", left: 0.3, top: 0.335)])
        #expect(passages.count == 3)
    }

    @Test func passagesAreReadFromTopToBottomWhateverTheOrderGiven() {
        let passages = Capture.passages(of: [line("second one.", top: 0.5), line("first one.", top: 0.1)])
        #expect(passages.map(\.text) == ["first one.", "second one."])
    }

    @Test func whatHoldsNoWordIsDropped() {
        let passages = Capture.passages(of: [line("09:41", top: 0.01), line("82", top: 0.01), line(" ", top: 0.02), line("A", top: 0.03), line("OK", top: 0.5)])
        #expect(passages.map(\.text) == ["OK"])
    }

    @Test func aCaptureWithoutTextHasNoPassage() {
        #expect(Capture.passages(of: []).isEmpty)
        #expect(Capture.whole([]).isEmpty)
    }

    @Test func theWholeScreenIsEveryPassageOnePerLine() {
        let passages = Capture.passages(of: [line("first one.", top: 0.1), line("second one.", top: 0.5)])
        #expect(Capture.whole(passages) == "first one.\nsecond one.")
    }
}

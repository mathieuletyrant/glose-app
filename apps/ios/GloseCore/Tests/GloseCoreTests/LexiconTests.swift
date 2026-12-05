import Foundation
import Testing
@testable import GloseCore

struct LexiconTests {
    private let circleBack = Expression(term: "circle back", meaning: "Revenir sur un sujet plus tard.")
    private let stab = Expression(term: "take a stab at", meaning: "Essayer.")

    @Test func aGlossesExpressionsAreKeptWithTheirPassageTheLatestFirst() {
        var lexicon = Lexicon()
        let first = lexicon.keep([circleBack], from: "let's circle back\n before EOD", on: "2026-12-04")
        let second = lexicon.keep([stab], from: "take a stab at it", on: "2026-12-05")
        #expect(first && second)
        #expect(lexicon.entries.map(\.term) == ["take a stab at", "circle back"])
        #expect(lexicon.entries[1] == LexiconEntry(term: "circle back", meaning: "Revenir sur un sujet plus tard.", context: "let's circle back before EOD", added: "2026-12-04"))
    }

    @Test func anExpressionAlreadyThereStaysAsItIs() {
        var lexicon = Lexicon(entries: [LexiconEntry(term: "Circle back", meaning: "Corrigé à la main.")])
        let added = lexicon.keep([Expression(term: "circle  BACK", meaning: "Autre chose."), Expression(term: " ", meaning: "rien")], from: "x", on: "2026-12-05")
        #expect(!added)
        #expect(lexicon.entries == [LexiconEntry(term: "Circle back", meaning: "Corrigé à la main.")])
    }

    @Test func aLongPassageIsCutInTheContext() {
        var lexicon = Lexicon()
        lexicon.keep([stab], from: String(repeating: "word ", count: 100), on: "2026-12-05")
        #expect(lexicon.entries[0].context?.count == 241)
        #expect(lexicon.entries[0].context?.hasSuffix("…") == true)
    }

    @Test func theFileIsReadAsTheSpecWritesIt() {
        let lexicon = Lexicon(markdown: """
        # Lexique

        ## circle back
        - fr: revenir sur un sujet plus tard
        - thème: réunions
        - contexte: "let's circle back before EOD Thursday"
        """)
        #expect(lexicon.preamble == ["# Lexique"])
        #expect(lexicon.entries == [LexiconEntry(term: "circle back", meaning: "revenir sur un sujet plus tard", theme: "réunions", context: "let's circle back before EOD Thursday")])
    }

    @Test func whatGloseDoesNotKnowSurvivesARewrite() {
        let file = """
        Mes expressions du boulot.

        ## moonshot
        - fr: pari très ambitieux
        - niveau: avancé
        une note libre

        ## moonshot
        - fr: un doublon

        ##
        """
        let lexicon = Lexicon(markdown: file)
        #expect(lexicon.entries.count == 1)
        #expect(lexicon.entries[0].others == ["- niveau: avancé", "une note libre"])
        #expect(Lexicon(markdown: lexicon.markdown) == lexicon)
        #expect(lexicon.markdown == "Mes expressions du boulot.\n\n## moonshot\n- fr: pari très ambitieux\n- niveau: avancé\nune note libre\n")
    }

    @Test func anEmptyFileIsAnEmptyLexicon() {
        #expect(Lexicon(markdown: "").entries.isEmpty)
        #expect(Lexicon(markdown: "").markdown == "\n")
        #expect(Lexicon().markdown == "# Lexique\n")
    }

    @Test func writingThenReadingGivesTheSameLexicon() {
        var lexicon = Lexicon()
        lexicon.keep([circleBack, stab], from: "« circle back » and take a stab", on: "2026-12-05")
        #expect(Lexicon(markdown: lexicon.markdown) == lexicon)
    }

    @Test func removingAndSearching() {
        var lexicon = Lexicon()
        lexicon.keep([circleBack, stab], from: "the onboarding flow", on: "2026-12-05")
        #expect(lexicon.matching("  ").count == 2)
        #expect(lexicon.matching("STAB").map(\.term) == ["take a stab at"])
        #expect(lexicon.matching("revenir").map(\.term) == ["circle back"])
        #expect(lexicon.matching("onboarding").count == 2)
        #expect(lexicon.matching("nothing").isEmpty)
        let removed = lexicon.remove("Circle Back")
        let again = lexicon.remove("circle back")
        #expect(removed && !again)
        #expect(lexicon.entries.map(\.term) == ["take a stab at"])
    }
}

struct LexiconStoreTests {
    private let circleBack = Expression(term: "circle back", meaning: "Revenir plus tard.")
    private let stab = Expression(term: "take a stab at", meaning: "Essayer.")

    private func folder() -> URL {
        FileManager.default.temporaryDirectory.appendingPathComponent("glose-lexicon-\(UUID().uuidString)")
    }

    private func store(device: URL, cloud: URL?) -> LexiconStore {
        LexiconStore(folders: { .init(device: device, cloud: cloud) }, today: { Date(timeIntervalSince1970: 1_796_472_000) })
    }

    private func file(_ folder: URL) -> String? {
        try? String(contentsOf: folder.appendingPathComponent(LexiconStore.fileName), encoding: .utf8)
    }

    @Test func expressionsGoToICloudDrive() async {
        let device = folder(), cloud = folder()
        let store = store(device: device, cloud: cloud)
        #expect(await store.keep([circleBack], from: "let's circle back", localOnly: false))
        #expect(file(cloud)?.contains("## circle back\n- fr: Revenir plus tard.\n- contexte: \"let's circle back\"\n- ajouté: 20") == true)
        #expect(file(device) == nil)
        #expect(await store.isOnCloud())
    }

    @Test func withLocalOnlyTheyStayOnTheIPhone() async {
        let device = folder(), cloud = folder()
        let store = store(device: device, cloud: cloud)
        await store.keep([circleBack], from: "confidential", localOnly: true)
        #expect(file(cloud) == nil)
        #expect(file(device)?.contains("## circle back") == true)
    }

    @Test func withoutICloudDriveEverythingStaysOnTheIPhone() async {
        let device = folder()
        let store = store(device: device, cloud: nil)
        await store.keep([circleBack], from: "x", localOnly: false)
        #expect(file(device)?.contains("## circle back") == true)
        #expect(await !store.isOnCloud())
    }

    @Test func theLexiconReadIsBothFilesAndAnExpressionIsKeptOnce() async {
        let device = folder(), cloud = folder()
        let store = store(device: device, cloud: cloud)
        await store.keep([circleBack], from: "x", localOnly: false)
        await store.keep([circleBack, stab], from: "y", localOnly: true)
        #expect(await store.read().entries.map(\.term) == ["circle back", "take a stab at"])
        #expect(file(device)?.contains("circle back") == false)
    }

    @Test func removingReachesBothFiles() async {
        let device = folder(), cloud = folder()
        let store = store(device: device, cloud: cloud)
        await store.keep([circleBack], from: "x", localOnly: false)
        await store.keep([stab], from: "y", localOnly: true)
        #expect(await store.remove("circle back"))
        #expect(await store.remove("take a stab at"))
        #expect(await store.read().entries.isEmpty)
    }

    @Test func aFolderThatCannotBeWrittenIsAFailureAndAMissingFileAnEmptyLexicon() async {
        let store = store(device: URL(fileURLWithPath: "/proc/glose-nowhere"), cloud: nil)
        #expect(await store.read().entries.isEmpty)
        #expect(await !store.keep([circleBack], from: "x", localOnly: false))
        #expect(await store.keep([], from: "x", localOnly: false))
    }

    @Test func aFileThatCannotBeReadIsNeverWrittenOver() async throws {
        let cloud = folder()
        try FileManager.default.createDirectory(at: cloud, withIntermediateDirectories: true)
        let unreadable = Data([0xFF, 0xFE, 0x00, 0xC3])
        try unreadable.write(to: cloud.appendingPathComponent(LexiconStore.fileName))
        let store = store(device: folder(), cloud: cloud)
        #expect(await !store.keep([circleBack], from: "x", localOnly: false))
        #expect(await !store.remove("circle back"))
        #expect(try Data(contentsOf: cloud.appendingPathComponent(LexiconStore.fileName)) == unreadable)
    }

    @Test func aFileNotDownloadedYetIsNeverWrittenOver() async throws {
        let cloud = folder()
        try FileManager.default.createDirectory(at: cloud, withIntermediateDirectories: true)
        try Data().write(to: cloud.appendingPathComponent(".lexique.md.icloud"))
        #expect(await !store(device: folder(), cloud: cloud).keep([circleBack], from: "x", localOnly: false))
        #expect(file(cloud) == nil)
    }

    @Test func theDayIsWrittenInTheCalendarGiven() {
        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        #expect(LexiconStore.day(Date(timeIntervalSince1970: 0), calendar: utc) == "1970-01-01")
    }
}

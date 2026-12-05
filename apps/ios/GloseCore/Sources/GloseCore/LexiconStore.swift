import Foundation

/// Where the lexicon's file is kept: on the reader's iCloud Drive (`Glose/lexique.md`, which they and their
/// assistant can read and edit), and on the iPhone alone for what was glossed with local only.
public struct LexiconStore: Sendable {
    /// The folders of the two files. `cloud` is nil when the iPhone has no iCloud Drive: everything stays on it.
    public struct Folders: Sendable {
        public var device: URL
        public var cloud: URL?

        public init(device: URL, cloud: URL?) {
            self.device = device
            self.cloud = cloud
        }
    }

    public static let fileName = "lexique.md"

    private let folders: @Sendable () -> Folders
    private let today: @Sendable () -> Date

    /// `folders` is asked at each call, off the main thread: finding iCloud Drive's can take a while.
    public init(folders: @escaping @Sendable () -> Folders, today: @escaping @Sendable () -> Date = { Date() }) {
        self.folders = folders
        self.today = today
    }

    /// The whole lexicon: iCloud Drive's, then what the iPhone keeps for itself.
    public func read() async -> Lexicon {
        let folders = folders()
        let device = Self.read(in: folders.device) ?? Lexicon()
        guard let cloud = folders.cloud else { return device }
        return (Self.read(in: cloud) ?? Lexicon()).merging(device)
    }

    /// Whether the lexicon is kept on iCloud Drive.
    public func isOnCloud() async -> Bool {
        folders().cloud != nil
    }

    /// Keeps a gloss's expressions. With local only they stay on the iPhone: a passage is their context, and it
    /// must not leave. False when the file couldn't be read or written.
    @discardableResult public func keep(_ expressions: [Expression], from passage: String, localOnly: Bool) async -> Bool {
        guard !expressions.isEmpty else { return true }
        let folders = folders()
        let folder = localOnly ? folders.device : folders.cloud ?? folders.device
        // Read and written in one go, nothing awaited in between: the reader's assistant and iCloud Drive write the
        // file too. One that is there but can't be read is never written over: it would lose what it holds.
        guard var lexicon = Self.read(in: folder) else { return false }
        // Known anywhere is known: an expression kept on iCloud Drive isn't kept again on the iPhone.
        let elsewhere = [folders.device, folders.cloud].compactMap(\.self).filter { $0 != folder }.compactMap(Self.read(in:))
        let known = Set(elsewhere.flatMap(\.entries).map(\.id))
        guard lexicon.keep(expressions.filter { !known.contains(Lexicon.key($0.term)) }, from: passage, on: Self.day(today())) else { return true }
        return Self.write(lexicon, in: folder)
    }

    /// Removes an expression, wherever it is kept. False when a file couldn't be read or written.
    @discardableResult public func remove(_ term: String) async -> Bool {
        let folders = folders()
        var removed = true
        for folder in [folders.device, folders.cloud].compactMap(\.self) {
            guard var lexicon = Self.read(in: folder) else {
                removed = false
                continue
            }
            if lexicon.remove(term) { removed = Self.write(lexicon, in: folder) && removed }
        }
        return removed
    }

    /// An empty lexicon when there is no file yet. Nil when there is one and it can't be read.
    private static func read(in folder: URL) -> Lexicon? {
        let file = folder.appendingPathComponent(fileName)
        var text: String?
        coordinate(reading: file) { text = try? String(contentsOf: $0, encoding: .utf8) }
        if let text { return Lexicon(markdown: text) }
        // iCloud Drive leaves a placeholder for a file it hasn't downloaded yet.
        let placeholder = folder.appendingPathComponent(".\(fileName).icloud")
        return [file, placeholder].contains { FileManager.default.fileExists(atPath: $0.path) } ? nil : Lexicon()
    }

    private static func write(_ lexicon: Lexicon, in folder: URL) -> Bool {
        var written = false
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            return false
        }
        coordinate(writing: folder.appendingPathComponent(fileName)) {
            written = (try? Data(lexicon.markdown.utf8).write(to: $0, options: .atomic)) != nil
        }
        return written
    }

    // iCloud Drive and the reader's assistant write the file too: on an iPhone, each access waits for its turn, and
    // a read downloads the file first.
    private static func coordinate(reading file: URL, _ access: (URL) -> Void) {
        #if canImport(Darwin)
        var error: NSError?
        NSFileCoordinator().coordinate(readingItemAt: file, options: [], error: &error, byAccessor: access)
        #else
        access(file)
        #endif
    }

    private static func coordinate(writing file: URL, _ access: (URL) -> Void) {
        #if canImport(Darwin)
        var error: NSError?
        NSFileCoordinator().coordinate(writingItemAt: file, options: .forReplacing, error: &error, byAccessor: access)
        #else
        access(file)
        #endif
    }

    /// "2026-12-05", in the iPhone's time zone.
    public static func day(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }
}

#if canImport(Darwin)
public extension LexiconStore {
    /// The iCloud container whose documents are the "Glose" folder of iCloud Drive.
    static let cloudContainer = "iCloud.com.mathieuletyrant.glose"

    /// The lexicon of the app and its extensions: on iCloud Drive when the iPhone has it, and in the App Group.
    static let live = LexiconStore(folders: {
        let files = FileManager.default
        let device = files.containerURL(forSecurityApplicationGroupIdentifier: SettingsStore.appGroup) ?? files.temporaryDirectory
        let cloud = files.url(forUbiquityContainerIdentifier: cloudContainer)?.appendingPathComponent("Documents")
        return Folders(device: device.appendingPathComponent("Lexique"), cloud: cloud)
    })
}
#endif

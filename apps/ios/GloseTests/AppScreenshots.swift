import GloseCore
import SwiftUI
import Testing
import UIKit
@testable import Glose

/// Outside the suite: its `@Suite` attribute can't refer to the suite's own members.
private let screenshotsDirectory = ProcessInfo.processInfo.environment["GLOSE_SCREENSHOTS_DIR"]

/// The app's screens photographed on the simulator, in light and in dark, with the mock-ups' passage answered by
/// fakes. The views are hosted in a window of the test host: no UI automation, no app launch per screen.
///
/// `GLOSE_SCREENSHOTS_DIR` is a folder of the Mac the PNGs are written to (the suite is off without it); from
/// xcodebuild, pass it as `TEST_RUNNER_GLOSE_SCREENSHOTS_DIR`.
@MainActor
@Suite(.serialized, .enabled(if: screenshotsDirectory != nil, "needs a folder for the screenshots"))
struct AppScreenshots {
    /// The home before a key is typed: it asks for one.
    @Test func home() async throws {
        let suite = "glose-screenshots-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        for style in Self.styles {
            let window = try Self.show(HomeView(store: SettingsStore(defaults: defaults), secrets: MemorySecrets(), transport: Sample.KeyTransport(), lexicon: Sample.lexicon()), style)
            try await Self.settle(1)
            Self.screenshot(window, "00-home", style)
        }
    }

    @Test func settings() async throws {
        let suite = "glose-screenshots-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = SettingsStore(defaults: defaults)
        // The key itself never shows: iOS leaves a secure field blank in a capture.
        let secrets = MemorySecrets()
        secrets.apiKey = "sk-or-v1-0123456789"
        for style in Self.styles {
            let window = try Self.show(SettingsView(store: store, secrets: secrets, transport: Sample.KeyTransport(), translatorInstalled: { false }), style)
            // The month's spending is asked a beat after the screen shows.
            try await Self.settle(3)
            Self.screenshot(window, "01-settings", style)
        }
    }

    @Test func models() async throws {
        for style in Self.styles {
            let picker = ModelPicker(provider: .openRouter, key: "sk-or-v1-0123456789", transport: Sample.KeyTransport(), model: .constant(Provider.openRouter.model)) {}
            let window = try Self.show(picker, style)
            // The list is read once the screen shows; the first window of a run is slow to.
            try await Self.settle(4)
            Self.screenshot(window, "05-models", style)
        }
    }

    /// Apple's translation on screen while the explainer still works.
    @Test func panelRefining() async throws {
        for style in Self.styles {
            let answers = Sample.Answers()
            let window = try Self.show(GlossPanel(passage: Sample.passage, engine: Sample.engine(after: .seconds(60), answers: answers)) {}, style)
            try await Self.until("Apple's translation") { answers.translated }
            Self.screenshot(window, "02-panel-refining", style)
        }
    }

    @Test func panel() async throws {
        for style in Self.styles {
            let answers = Sample.Answers()
            let window = try Self.show(GlossPanel(passage: Sample.passage, engine: Sample.engine(answers: answers)) {}, style)
            try await Self.until("the gloss") { answers.explained }
            Self.screenshot(window, "03-panel", style)
        }
    }

    /// Without network: Apple's translation stays, the panel says why nothing more comes.
    @Test func panelOffline() async throws {
        let answers = Sample.Answers()
        let window = try Self.show(GlossPanel(passage: Sample.passage, engine: Sample.engine(explainer: .failure(.offline), answers: answers)) {}, .light)
        try await Self.until("the failure") { answers.explained }
        Self.screenshot(window, "04-panel-offline", .light)
    }

    /// A capture read: its passages wait for a touch.
    @Test func capture() async throws {
        for style in Self.styles {
            let view = CaptureView(image: Sample.capture(), recognizer: Sample.CaptureRecognizer(), engine: { Sample.engine() }, onClose: {})
            let window = try Self.show(view, style)
            try await Self.settle(2)
            Self.screenshot(window, "06-capture", style)
        }
    }

    @Test func lexicon() async throws {
        let store = Sample.lexicon()
        await store.keep(Sample.gloss.expressions, from: Sample.passage, localOnly: false)
        for style in Self.styles {
            let window = try Self.show(NavigationStack { LexiconView(store: store) }, style)
            try await Self.settle(2)
            Self.screenshot(window, "07-lexicon", style)
        }
    }

    @Test func actionGuide() async throws {
        for style in Self.styles {
            let window = try Self.show(ActionGuideView {}, style)
            try await Self.settle(1)
            Self.screenshot(window, "08-action-guide", style)
        }
    }

    // One style after the other, never side by side: showing a window hides the one before it.
    private static let styles: [UIUserInterfaceStyle] = [.light, .dark]

    /// Waits for a fake to have answered, then for the panel to have drawn it.
    private static func until(_ what: String, timeout: Duration = .seconds(20), _ condition: () -> Bool) async throws {
        let deadline = ContinuousClock.now + timeout
        while !condition() {
            try #require(ContinuousClock.now < deadline, "\(what) never came")
            try await Task.sleep(for: .milliseconds(50))
        }
        try await settle(1)
    }

    // Kept: a window let go disappears before its screenshot.
    private static var windows: [UIWindow] = []

    private static func show(_ view: some View, _ style: UIUserInterfaceStyle) throws -> UIWindow {
        for window in windows { window.isHidden = true }
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = UIWindow(windowScene: scene)
        window.overrideUserInterfaceStyle = style
        window.rootViewController = UIHostingController(rootView: view.tint(.glose))
        window.makeKeyAndVisible()
        windows.append(window)
        return window
    }

    private static func settle(_ seconds: Double = 2) async throws {
        try await Task.sleep(for: .seconds(seconds))
    }

    private static func screenshot(_ window: UIWindow, _ name: String, _ style: UIUserInterfaceStyle) {
        let image = UIGraphicsImageRenderer(bounds: window.bounds).image { _ in
            _ = window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        guard let screenshotsDirectory else { return }
        let folder = URL(fileURLWithPath: screenshotsDirectory)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? image.pngData()?.write(to: folder.appending(path: "\(name)-\(style == .dark ? "dark" : "light").png"))
    }
}

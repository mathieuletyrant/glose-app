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
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func settings(style: UIUserInterfaceStyle) async throws {
        let suite = "glose-screenshots-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = SettingsStore(defaults: defaults)
        store.addCost(0.42)
        let secrets = MemorySecrets()
        secrets.apiKey = "sk-or-v1-0123456789"
        let window = try Self.show(SettingsView(store: store, secrets: secrets), style)
        try await Self.settle()
        Self.screenshot(window, "01-settings", style)
    }

    /// Apple's translation on screen while the explainer still works.
    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func panelRefining(style: UIUserInterfaceStyle) async throws {
        let window = try Self.show(GlossPanel(passage: Sample.passage, engine: Sample.engine(after: .seconds(60))) {}, style)
        try await Self.settle()
        Self.screenshot(window, "02-panel-refining", style)
    }

    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func panel(style: UIUserInterfaceStyle) async throws {
        let window = try Self.show(GlossPanel(passage: Sample.passage, engine: Sample.engine()) {}, style)
        try await Self.settle()
        Self.screenshot(window, "03-panel", style)
    }

    /// Without network: Apple's translation stays, the panel says why nothing more comes.
    @Test func panelOffline() async throws {
        let window = try Self.show(GlossPanel(passage: Sample.passage, engine: Sample.engine(explainer: .failure(.offline))) {}, .light)
        try await Self.settle()
        Self.screenshot(window, "04-panel-offline", .light)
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

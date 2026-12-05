import SwiftUI

/// The app is its home and its settings: a gloss is asked from any other app, through the share sheet.
@main
struct GloseApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
                .tint(.glose)
        }
    }
}

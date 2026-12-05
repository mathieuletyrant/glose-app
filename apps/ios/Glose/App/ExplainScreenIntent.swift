import AppIntents
import Observation
import UniformTypeIdentifiers

/// "Expliquer l'écran": the action a shortcut gives a capture to (the Action button, a tap on the back, the
/// Control Center). Glose opens on the capture, its text read on the iPhone.
struct ExplainScreenIntent: AppIntent {
    static let title: LocalizedStringResource = "Expliquer l'écran"
    // App Store Connect refuses a description that names the device ("iPhone"): ITMS-90626.
    static let description = IntentDescription("Lit le texte d'une capture d'écran, sans qu'elle quitte l'appareil, et ouvre Glose pour toucher la phrase à expliquer.")
    // The passages are touched in the app: iOS brings it to the front.
    static let supportedModes: IntentModes = .foreground

    // Shortcuts fills the capture with what the action before gave ("Prendre une capture d'écran"), without a variable
    // to pick by hand.
    @Parameter(title: "Capture", supportedContentTypes: [.image], inputConnectionBehavior: .connectToPreviousIntentResult)
    var capture: IntentFile

    @MainActor
    func perform() async throws -> some IntentResult {
        CaptureInbox.shared.captured = CapturedScreen(image: capture.data)
        return .result()
    }
}

/// A capture the action received, on its way to the screen.
struct CapturedScreen: Identifiable {
    let id = UUID()
    let image: Data
}

/// Where the action leaves a capture for the home to show.
@MainActor
@Observable
final class CaptureInbox {
    static let shared = CaptureInbox()
    var captured: CapturedScreen?
}

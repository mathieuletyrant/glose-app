import GloseCore
import SwiftUI
import UIKit

/// "Partager > Glose": the panel for the text shared, in the sheet iOS shows over the app it comes from.
final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        Task { await show(sharedText()) }
    }

    private func show(_ passage: String) {
        let panel = GlossPanel(passage: passage, engine: .live()) { [weak self] in
            self?.extensionContext?.completeRequest(returningItems: nil)
        }
        let host = UIHostingController(rootView: panel.tint(.glose))
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
    }

    /// The texts shared, one per line. Empty when the app shared none: the panel says so.
    private func sharedText() async -> String {
        let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
        var texts: [String] = []
        for provider in items.flatMap({ $0.attachments ?? [] }) where provider.canLoadObject(ofClass: String.self) {
            if let text = await text(from: provider) { texts.append(text) }
        }
        return texts.joined(separator: "\n")
    }

    private func text(from provider: NSItemProvider) async -> String? {
        await withCheckedContinuation { continuation in
            // `@Sendable`: iOS calls back off the main thread, and a closure taken for main-actor code would trap there.
            _ = provider.loadObject(ofClass: String.self) { @Sendable text, _ in
                continuation.resume(returning: text)
            }
        }
    }
}

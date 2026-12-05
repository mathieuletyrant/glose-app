import GloseCore
import SwiftUI
import UIKit
import UniformTypeIdentifiers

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

    /// The passage shared: the texts attached, or what the app said of the share. Empty when it shared no text: the
    /// panel says so.
    private func sharedText() async -> String {
        let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
        var texts: [String] = []
        for provider in items.flatMap({ $0.attachments ?? [] }) {
            if let text = await text(from: provider) { texts.append(text) }
        }
        let content = items.compactMap { $0.attributedContentText?.string }.joined(separator: "\n")
        return SharedPassage.passage(texts: texts, content: content)
    }

    /// Plain text as the app gives it (a string, bytes, a file), then what iOS can make a string of.
    private func text(from provider: NSItemProvider) async -> String? {
        if provider.hasItemConformingToTypeIdentifier(UTType.plainText.identifier), let text = await item(of: .plainText, from: provider) {
            return text
        }
        guard provider.canLoadObject(ofClass: String.self) else { return nil }
        return await withCheckedContinuation { continuation in
            _ = provider.loadObject(ofClass: String.self) { @Sendable text, _ in
                continuation.resume(returning: SharedPassage.text(of: text))
            }
        }
    }

    private func item(of type: UTType, from provider: NSItemProvider) async -> String? {
        await withCheckedContinuation { continuation in
            // `@Sendable`: iOS calls back off the main thread, and a closure taken for main-actor code would trap there.
            provider.loadItem(forTypeIdentifier: type.identifier, options: nil) { @Sendable value, _ in
                continuation.resume(returning: SharedPassage.text(of: value))
            }
        }
    }
}

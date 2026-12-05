import GloseCore
import SwiftUI
import UIKit
import UniformTypeIdentifiers

/// "Partager > Glose": the panel for the text shared, or the capture to touch for an image, in the sheet iOS shows
/// over the app it comes from.
final class ShareViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        Task {
            let passage = await sharedText()
            // An image is read only when no text came with it: a selection says better what to explain.
            if passage.isEmpty, let image = await sharedImage() {
                show(CaptureView(image: image, engine: { .live() }, keep: LexiconStore.live.keeper(), onClose: close))
            } else {
                show(GlossPanel(passage: passage, engine: .live(), keep: LexiconStore.live.keeper(), onClose: close))
            }
        }
    }

    private func close() {
        extensionContext?.completeRequest(returningItems: nil)
    }

    private func show(_ view: some View) {
        let host = UIHostingController(rootView: view.tint(.glose))
        addChild(host)
        host.view.frame = self.view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        self.view.addSubview(host.view)
        host.didMove(toParent: self)
    }

    /// The first image shared: a capture, a photo.
    private func sharedImage() async -> Data? {
        let items = extensionContext?.inputItems as? [NSExtensionItem] ?? []
        guard let provider = items.flatMap({ $0.attachments ?? [] }).first(where: { $0.hasItemConformingToTypeIdentifier(UTType.image.identifier) }) else { return nil }
        return await withCheckedContinuation { continuation in
            _ = provider.loadDataRepresentation(forTypeIdentifier: UTType.image.identifier) { @Sendable data, _ in
                continuation.resume(returning: data)
            }
        }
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

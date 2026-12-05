import GloseCore
import SwiftUI
import UIKit

/// A capture with its passages to touch: the one touched is glossed in the panel, "Tout l'écran" glosses them all.
struct CaptureView: View {
    private let image: Data
    private let recognizer: any TextRecognizer
    private let engine: @MainActor () -> GlossEngine
    private let keep: Keep?
    private let onClose: () -> Void
    @State private var reading = Reading.inProgress
    @State private var picked: Picked?

    init(image: Data, recognizer: any TextRecognizer = VisionRecognizer(), engine: @escaping @MainActor () -> GlossEngine, keep: Keep? = nil, onClose: @escaping () -> Void) {
        self.image = image
        self.recognizer = recognizer
        self.engine = engine
        self.keep = keep
        self.onClose = onClose
    }

    private enum Reading: Equatable {
        case inProgress
        case read([ScreenLine])
        case failed(GlossFailure)
    }

    /// The passage being glossed. A new one each time: touching the same line twice opens the panel twice.
    private struct Picked: Identifiable {
        let id = UUID()
        let passage: String
    }

    private var passages: [ScreenLine] {
        if case let .read(passages) = reading { passages } else { [] }
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                status
                capture
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Expliquer l'écran")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Fermer", action: onClose)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tout l'écran") { picked = Picked(passage: Capture.whole(passages)) }
                        .disabled(passages.isEmpty)
                }
            }
        }
        .task { await read() }
        .sheet(item: $picked) { picked in
            GlossPanel(passage: picked.passage, engine: engine(), keep: keep) { self.picked = nil }
                .presentationDetents([.medium, .large])
        }
    }

    @ViewBuilder private var status: some View {
        switch reading {
        case .inProgress:
            HStack(spacing: 8) {
                ProgressView()
                Text("Lecture du texte…")
            }
            .foregroundStyle(.secondary)
        case .read:
            Text("Touche la phrase à expliquer")
                .font(.headline)
        case let .failed(failure):
            Label(failure.message, systemImage: "exclamationmark.triangle")
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder private var capture: some View {
        if let picture = UIImage(data: image) {
            Image(uiImage: picture)
                .resizable()
                .scaledToFit()
                .overlay {
                    GeometryReader { geometry in
                        ForEach(passages) { passage in
                            button(passage, in: geometry.size)
                        }
                    }
                }
                .clipShape(.rect(cornerRadius: 18))
                .shadow(color: .black.opacity(0.15), radius: 12, y: 4)
                .accessibilityLabel("Capture")
        }
    }

    /// A passage's box on the capture, a little wider than its text so that a finger finds it.
    private func button(_ passage: ScreenLine, in size: CGSize) -> some View {
        let width = passage.box.width * size.width + 8
        let height = max(passage.box.height * size.height + 6, 24)
        return Button { picked = Picked(passage: passage.text) } label: {
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.yellow.opacity(0.22))
                .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.glose, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3])))
        }
        .buttonStyle(.plain)
        .frame(width: width, height: height)
        .position(x: (passage.box.left + passage.box.width / 2) * size.width, y: (passage.box.top + passage.box.height / 2) * size.height)
        .accessibilityLabel(passage.text)
    }

    private func read() async {
        do {
            let passages = try await Capture.passages(of: recognizer.lines(in: image))
            reading = passages.isEmpty ? .failed(.unreadableCapture) : .read(passages)
        } catch {
            reading = .failed(error)
        }
    }
}

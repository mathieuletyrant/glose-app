import AVFoundation
import GloseCore
import SwiftUI
import UIKit

/// The panel over the app a passage comes from: its translation at once, then its tone and its expressions.
struct GlossPanel: View {
    @State private var model: PanelModel
    @State private var copied = false
    @State private var speaker = AVSpeechSynthesizer()
    private let onClose: () -> Void

    /// `keep`: where the gloss's expressions are kept. Nil for a passage that is only a trial.
    init(passage: String, engine: GlossEngine, keep: Keep? = nil, onClose: @escaping () -> Void) {
        _model = State(initialValue: PanelModel(passage: passage, engine: engine, keep: keep))
        self.onClose = onClose
    }

    private var state: PanelState { model.state }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header
                if !model.passage.isEmpty {
                    Text("« \(model.passage) »")
                        .font(.footnote)
                        .italic()
                        .foregroundStyle(.secondary)
                        .lineLimit(3)
                }
                translation
                if let tone = state.gloss?.tone { toneCard(tone) }
                if let expressions = state.gloss?.expressions, !expressions.isEmpty { list(expressions) }
                ForEach(state.failures, id: \.message) { failure in
                    Label(failure.message, systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .animation(.default, value: state)
        }
        .safeAreaInset(edge: .bottom) { actions }
        .sensoryFeedback(.success, trigger: state.gloss)
        .task { await model.run() }
    }

    private var header: some View {
        HStack {
            Text("Glose").font(.headline)
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.bold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .accessibilityLabel("Fermer")
        }
    }

    @ViewBuilder private var translation: some View {
        if let translation = state.translation {
            VStack(alignment: .leading, spacing: 8) {
                Text(translation)
                    .font(.title3.weight(.semibold))
                    .contentTransition(.opacity)
                    .textSelection(.enabled)
                HStack(spacing: 8) {
                    Text(state.gloss == nil ? "Apple" : "En contexte")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color.glose)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.glose.opacity(0.14), in: .rect(cornerRadius: 6))
                    if state.isRefining {
                        ProgressView().controlSize(.small)
                        Text("Affinage avec le contexte…")
                    } else if state.gloss != nil, state.quickTranslation != nil {
                        Text("Traduction Apple affichée d'abord, puis affinée")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        } else if state.isWaiting {
            HStack(spacing: 8) {
                ProgressView()
                Text("Explication en cours…").foregroundStyle(.secondary)
            }
        }
    }

    private func toneCard(_ tone: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: "bubble.left")
                .foregroundStyle(.secondary)
                .accessibilityHidden(true)
            Text("\(Text("Ton :").bold()) \(tone)")
                .font(.subheadline)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.fill.tertiary, in: .rect(cornerRadius: 14))
    }

    private func list(_ expressions: [GloseCore.Expression]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Expressions")
                .font(.caption.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
                .padding(.bottom, 6)
            ForEach(expressions) { expression in
                VStack(alignment: .leading, spacing: 2) {
                    Text(expression.term).font(.subheadline.weight(.semibold))
                    Text(expression.meaning).font(.subheadline).foregroundStyle(.secondary)
                }
                .padding(.vertical, 8)
                .accessibilityElement(children: .combine)
                Divider()
            }
            if model.keepsExpressions {
                Label("Gardées dans ton lexique", systemImage: "bookmark.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(.top, 10)
            }
        }
    }

    private var actions: some View {
        HStack(spacing: 10) {
            Button(action: copy) {
                Label(copied ? "Copié" : "Copier", systemImage: copied ? "checkmark" : "doc.on.doc")
                    .frame(maxWidth: .infinity)
            }
            .disabled(state.translation == nil)
            Button(action: listen) {
                Label("Écouter", systemImage: "speaker.wave.2")
                    .frame(maxWidth: .infinity)
            }
            .disabled(model.passage.isEmpty)
        }
        .buttonStyle(.glass)
        .controlSize(.large)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }

    private func copy() {
        UIPasteboard.general.string = state.translation
        copied = true
        Task {
            try? await Task.sleep(for: .seconds(2))
            copied = false
        }
    }

    /// The passage said out loud, in its language: how it sounds is half of knowing an expression.
    private func listen() {
        speaker.stopSpeaking(at: .immediate)
        let utterance = AVSpeechUtterance(string: model.passage)
        // No voice for a language the detector can't tell, or iOS doesn't speak: the iPhone's own voice reads then.
        utterance.voice = AppleLanguageDetector().language(of: model.passage).flatMap(AVSpeechSynthesisVoice.init(language:))
        speaker.speak(utterance)
    }
}

import Foundation

/// What the panel is told while a passage is glossed, in the order it happens.
public enum GlossStep: Equatable, Sendable {
    /// Apple's translation, shown until the gloss comes. Never after the gloss.
    case quickTranslation(String)
    case gloss(Gloss)
    /// Apple gave no quick translation, and why. The gloss may still come: only said before it.
    case noQuickTranslation(GlossFailure)
    /// No gloss will come (in Apple mode: no translation). A quick translation already shown stays.
    case failed(GlossFailure)
}

/// Glosses a passage: Apple translates at once, the explainer gives the translation in context and the explanation.
public struct GlossEngine: Sendable {
    private let mode: TranslationMode
    private let translator: any Translator
    /// Tried in order until one answers.
    private let explainers: [any Explainer]
    /// The settings allow the iPhone's own explainer alone: its absence isn't fixed with a key.
    private let localOnly: Bool

    public init(mode: TranslationMode, translator: any Translator, explainers: [any Explainer], localOnly: Bool = false) {
        self.mode = mode
        self.translator = translator
        self.explainers = explainers
        self.localOnly = localOnly
    }

    /// The engine the settings ask for. `provider` is nil when none is set up (no key). The iPhone's own explainer is
    /// the fallback without network, and the only one with "Textes pro en local".
    public init(settings: GloseSettings, translator: any Translator, provider: (any Explainer)?, local: any Explainer) {
        let explainers: [any Explainer] = settings.localOnly ? [local] : [provider, local].compactMap(\.self)
        self.init(mode: settings.mode, translator: translator, explainers: explainers, localOnly: settings.localOnly)
    }

    /// The steps of a passage's gloss; the stream ends when nothing more will come. Dropping it cancels the calls.
    public func steps(for passage: String) -> AsyncStream<GlossStep> {
        let passage = passage.trimmingCharacters(in: .whitespacesAndNewlines)
        return AsyncStream { continuation in
            guard !passage.isEmpty else {
                continuation.yield(.failed(.emptyPassage))
                continuation.finish()
                return
            }
            let order = StepOrder(continuation)
            let work = Task {
                await withTaskGroup(of: Void.self) { group in
                    if mode != .llm { group.addTask { await translate(passage, into: order) } }
                    if mode != .apple { group.addTask { await explain(passage, into: order) } }
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in work.cancel() }
        }
    }

    private func translate(_ passage: String, into order: StepOrder) async {
        do {
            try await order.quick(translator.translate(passage))
        } catch {
            // With an explainer on its way, a missing quick translation is no failure yet: the gloss carries one.
            if mode == .apple { await order.failed(error) } else { await order.noQuick(error) }
        }
    }

    private func explain(_ passage: String, into order: StepOrder) async {
        var first: GlossFailure?
        for explainer in explainers {
            do {
                try await order.gloss(explainer.explain(passage))
                return
            } catch {
                first = first ?? error
            }
        }
        // The first explainer's reason is the one to fix: the provider's, when there is one.
        let failure = first ?? .explainerUnavailable
        await order.failed(localOnly && failure == .explainerUnavailable ? .localOnlyUnavailable : failure)
    }
}

/// The translator and the explainer answer in any order: a quick translation that comes after the gloss is dropped.
private actor StepOrder {
    private let continuation: AsyncStream<GlossStep>.Continuation
    private var glossed = false

    init(_ continuation: AsyncStream<GlossStep>.Continuation) {
        self.continuation = continuation
    }

    func quick(_ translation: String) {
        if !glossed { continuation.yield(.quickTranslation(translation)) }
    }

    func noQuick(_ failure: GlossFailure) {
        if !glossed { continuation.yield(.noQuickTranslation(failure)) }
    }

    func gloss(_ gloss: Gloss) {
        glossed = true
        continuation.yield(.gloss(gloss))
    }

    func failed(_ failure: GlossFailure) {
        continuation.yield(.failed(failure))
    }
}

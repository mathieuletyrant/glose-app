import Foundation
import GloseCore

/// The mock-ups' passage and its gloss, answered by fakes: the tests and the screenshots call no engine.
enum Sample {
    static let passage = "Can you take a stab at the onboarding flow? No rush, but let's circle back before EOD Thursday so we're not left holding the bag."
    static let quick = "Pouvez-vous essayer le flux d'intégration ? Pas de précipitation, mais revenons avant la fin de journée jeudi pour ne pas rester à tenir le sac."
    static let gloss = Gloss(
        translation: "Tu peux t'attaquer au parcours d'onboarding ? Pas d'urgence, mais refaisons le point avant jeudi soir pour ne pas nous retrouver avec le problème sur les bras.",
        tone: "amical et détendu, aucune pression. Une vraie deadline quand même : jeudi.",
        expressions: [
            Expression(term: "take a stab at", meaning: "Essayer, se lancer sur quelque chose. Familier."),
            Expression(term: "circle back", meaning: "Revenir sur un sujet plus tard. Jargon de bureau."),
            Expression(term: "EOD", meaning: "End of day : fin de journée de travail."),
            Expression(term: "left holding the bag", meaning: "Se retrouver seul avec le problème sur les bras."),
        ]
    )

    /// An engine in Auto mode. `after`: how long the explainer takes, for a panel caught while it refines. `answers`
    /// is told when each fake has answered.
    static func engine(explainer: Result<Gloss, GlossFailure> = .success(gloss), after delay: Duration = .zero, answers: Answers = Answers()) -> GlossEngine {
        GlossEngine(mode: .auto, translator: FixedTranslator(answers: answers), explainers: [FixedExplainer(answer: explainer, delay: delay, answers: answers)])
    }

    /// Which fakes have answered so far: a screenshot waits for the one it shows, not for a fixed time.
    final class Answers: @unchecked Sendable {
        private let lock = NSLock()
        private var done: Set<String> = []

        var translated: Bool { lock.withLock { done.contains("translator") } }
        var explained: Bool { lock.withLock { done.contains("explainer") } }

        fileprivate func mark(_ fake: String) {
            lock.withLock { _ = done.insert(fake) }
        }
    }

    /// OpenRouter's answer about the key, for the Settings' "Ce mois-ci".
    struct KeyTransport: HTTPTransport {
        func send(_: URLRequest) async throws -> (body: Data, status: Int) {
            (Data(#"{"data": {"usage_monthly": 0.42}}"#.utf8), 200)
        }
    }

    private struct FixedTranslator: Translator {
        let answers: Answers

        func translate(_: String) async throws(GlossFailure) -> String {
            defer { answers.mark("translator") }
            return quick
        }
    }

    private struct FixedExplainer: Explainer {
        let answer: Result<Gloss, GlossFailure>
        let delay: Duration
        let answers: Answers

        func explain(_: String) async throws(GlossFailure) -> Gloss {
            // At least a beat, so Apple's translation always comes first, as on an iPhone.
            try? await Task.sleep(for: max(delay, .milliseconds(50)))
            defer { answers.mark("explainer") }
            return try answer.get()
        }
    }
}

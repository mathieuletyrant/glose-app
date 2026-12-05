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

    /// OpenRouter's answers to the Settings: the key's month for "Ce mois-ci", and a few models to choose from.
    struct KeyTransport: HTTPTransport {
        func send(_ request: URLRequest) async throws -> (body: Data, status: Int) {
            let body = request.url?.lastPathComponent == "models" ? Sample.models : #"{"data": {"usage_monthly": 0.42}}"#
            return (Data(body.utf8), 200)
        }
    }

    private static let models = """
    {"data": [
      {"id": "anthropic/claude-haiku-5.5", "name": "Anthropic: Claude Haiku 5.5", "pricing": {"prompt": "0.0000001", "completion": "0.0000005"},
       "benchmarks": {"artificial_analysis": {"intelligence_index": 37}}},
      {"id": "deepseek/deepseek-v4.1-flash-1017", "name": "DeepSeek: DeepSeek V4.1 Flash 1017", "pricing": {"prompt": "0.00000004", "completion": "0.00000015"},
       "benchmarks": {"artificial_analysis": {"intelligence_index": 32}}},
      {"id": "google/gemini-3.5-flash-lite", "name": "Google: Gemini 3.5 Flash Lite", "pricing": {"prompt": "0.0000003", "completion": "0.0000025"},
       "benchmarks": {"artificial_analysis": {"intelligence_index": 12}}},
      {"id": "anthropic/claude-fable-5.1", "name": "Anthropic: Claude Fable 5.1", "pricing": {"prompt": "0.00001", "completion": "0.00005"},
       "benchmarks": {"artificial_analysis": {"intelligence_index": 50}}},
      {"id": "~recursive/flint-latest:free", "name": "Recursive: Flint (free)", "pricing": {"prompt": "0", "completion": "0"}}
    ]}
    """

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

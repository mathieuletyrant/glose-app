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

    /// An engine in Auto mode. `after`: how long the explainer takes, for a panel caught while it refines.
    static func engine(explainer: Result<Gloss, GlossFailure> = .success(gloss), after delay: Duration = .zero) -> GlossEngine {
        GlossEngine(mode: .auto, translator: FixedTranslator(), explainers: [FixedExplainer(answer: explainer, delay: delay)])
    }

    private struct FixedTranslator: Translator {
        func translate(_: String) async throws(GlossFailure) -> String { quick }
    }

    private struct FixedExplainer: Explainer {
        let answer: Result<Gloss, GlossFailure>
        let delay: Duration

        func explain(_: String) async throws(GlossFailure) -> Gloss {
            // At least a beat, so Apple's translation always comes first, as on an iPhone.
            try? await Task.sleep(for: max(delay, .milliseconds(50)))
            return try answer.get()
        }
    }
}

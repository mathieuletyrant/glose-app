import GloseCore
import Observation

/// One passage's panel: asks the engine for its gloss and keeps what came so far.
@MainActor
@Observable
final class PanelModel {
    let passage: String
    private(set) var state = PanelState()
    private let engine: GlossEngine
    private let keep: Keep?

    init(passage: String, engine: GlossEngine, keep: Keep? = nil) {
        self.passage = passage
        self.engine = engine
        self.keep = keep
    }

    /// Whether this panel's expressions join the lexicon.
    var keepsExpressions: Bool { keep != nil }

    /// Runs until the engine has nothing more to say. A panel closed meanwhile cancels the calls.
    func run() async {
        for await step in engine.steps(for: passage) {
            state.apply(step)
            if case let .gloss(gloss) = step { await keep?(gloss.expressions, passage) }
        }
        state.finish()
    }
}

/// Keeps a gloss's expressions in the lexicon, with the passage they come from.
typealias Keep = @Sendable ([GloseCore.Expression], String) async -> Void

extension LexiconStore {
    /// Keeps in this lexicon, on the iPhone alone when the settings say local only.
    func keeper(settings store: SettingsStore = .shared) -> Keep {
        { expressions, passage in
            await keep(expressions, from: passage, localOnly: store.settings.localOnly)
        }
    }
}

extension GlossFailure {
    /// What the panel says, with what to do about it.
    var message: String {
        switch self {
        case .emptyPassage: "Aucun texte à expliquer."
        case .offline: "Pas de réseau : l'explication n'a pas pu être demandée."
        case .keyRefused: "Le fournisseur refuse la clé d'API. Vérifie-la dans les réglages de Glose."
        case let .providerFailed(status): "Le fournisseur a répondu par une erreur (\(status)). Réessaie dans un instant."
        case .unreadableAnswer: "La réponse du modèle est illisible. Réessaie, ou change de modèle dans les réglages."
        case .translatorUnavailable: "La traduction d'Apple n'a pas la langue de ce texte : télécharge l'anglais depuis les réglages de Glose, une autre dans l'app Traduire."
        case .explainerUnavailable: "Pas d'explication possible : ajoute une clé d'API dans les réglages de Glose, ou active Apple Intelligence sur l'iPhone."
        case .unreadableCapture: "Aucun texte lisible sur cette image."
        case .localOnlyUnavailable: "Pas d'explication possible : « Textes pro en local » est activé et Apple Intelligence n'est pas disponible sur cet iPhone. Désactive l'option dans les réglages de Glose pour passer par ton fournisseur."
        }
    }
}

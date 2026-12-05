import GloseCore
import SwiftUI

/// The home: what Glose does and how to call it, a passage to try, and the way to the settings.
struct HomeView: View {
    private let store: SettingsStore
    private let secrets: any SecretStore
    private let transport: any HTTPTransport
    @State private var isShowingSettings = false
    @State private var isTrying = false
    @State private var needsKey: Bool

    init(store: SettingsStore = .shared, secrets: any SecretStore = Keychain(), transport: any HTTPTransport = URLSessionTransport()) {
        self.store = store
        self.secrets = secrets
        self.transport = transport
        _needsKey = State(initialValue: store.settings.needsKey(secrets.apiKey))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                header
                example
                if needsKey { keyCard }
                steps
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 24)
        }
        .background(Color(.systemGroupedBackground))
        .safeAreaInset(edge: .bottom) { tryButton }
        .sheet(isPresented: $isShowingSettings, onDismiss: { needsKey = store.settings.needsKey(secrets.apiKey) }, content: {
            SettingsView(store: store, secrets: secrets, transport: transport, onClose: { isShowingSettings = false })
        })
        .sheet(isPresented: $isTrying) {
            GlossPanel(passage: SettingsView.trialPassage, engine: .live(store: store, secrets: secrets)) { isTrying = false }
                .presentationDetents([.medium, .large])
        }
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Glose")
                    .font(.largeTitle.bold())
                    .accessibilityAddTraits(.isHeader)
                Text("Comprendre un texte dans une autre langue, d'un geste.")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button { isShowingSettings = true } label: {
                Image(systemName: "gearshape")
                    .font(.title3)
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.glass)
            .accessibilityLabel("Réglages")
        }
    }

    /// What a gloss looks like, before the first one: a sentence, what it means, one of its expressions.
    private var example: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("« Can you take a stab at the onboarding flow? »")
                .font(.callout)
                .italic()
                .opacity(0.85)
            Text("Tu peux t'attaquer au parcours d'onboarding ?")
                .font(.title2.weight(.semibold))
            VStack(alignment: .leading, spacing: 2) {
                Text("take a stab at").font(.subheadline.weight(.semibold))
                Text("Essayer, se lancer sur quelque chose. Familier.").font(.subheadline).opacity(0.85)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(.white.opacity(0.16), in: .rect(cornerRadius: 14))
        }
        .foregroundStyle(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [Self.blue, Self.violet], startPoint: .topLeading, endPoint: .bottomTrailing), in: .rect(cornerRadius: 26))
        .accessibilityElement(children: .combine)
    }

    // The logo's blue in both appearances: white text is laid over it.
    private static let blue = Color(red: 0.294, green: 0.294, blue: 0.784)
    private static let violet = Color(red: 0.47, green: 0.31, blue: 0.82)

    private var keyCard: some View {
        Button { isShowingSettings = true } label: {
            HStack(spacing: 12) {
                Image(systemName: "key")
                    .foregroundStyle(Color.glose)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Ajoute ta clé OpenRouter").font(.subheadline.weight(.semibold))
                    Text("Sans elle, Glose traduit mais n'explique pas.").font(.footnote).foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
            .padding(16)
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Comment ça marche")
                .font(.footnote.weight(.semibold))
                .textCase(.uppercase)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
            VStack(spacing: 0) {
                ForEach(Way.all) { way in
                    row(way)
                    if way.id != Way.all.last?.id { Divider().padding(.leading, 74) }
                }
            }
            .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 22))
        }
    }

    private func row(_ way: Way) -> some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: way.symbol)
                .font(.title3)
                .foregroundStyle(Color.glose)
                .frame(width: 44, height: 44)
                .background(Color.glose.opacity(0.12), in: .rect(cornerRadius: 12))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(way.title).font(.headline)
                    if way.isComing {
                        Text("Bientôt")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(.fill.tertiary, in: .capsule)
                    }
                }
                Text(way.text)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .accessibilityElement(children: .combine)
    }

    private var tryButton: some View {
        Button { isTrying = true } label: {
            Text("Essayer sur une phrase")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        // The home scrolls under the button: a ground keeps both readable.
        .background(.bar)
    }
}

/// One of the things Glose does, as the home tells it. What isn't built yet says so.
private struct Way: Identifiable {
    let symbol: String
    let title: String
    let text: String
    var isComing = false

    var id: String { title }

    static let all = [
        Way(symbol: "square.and.arrow.up", title: "Partager → Glose", text: "Dans n'importe quelle app, sélectionne un texte, touche Partager, puis Glose. La traduction arrive tout de suite, puis le ton et les expressions."),
        Way(symbol: "button.programmable", title: "Le bouton Action", text: "Une pression pour expliquer ce qui est à l'écran, sans rien sélectionner.", isComing: true),
        Way(symbol: "bookmark", title: "Tout est gardé", text: "Chaque expression expliquée rejoint ton lexique, avec la phrase où tu l'as croisée.", isComing: true),
        Way(symbol: "graduationcap", title: "Tu t'entraînes dessus", text: "Quelques minutes par jour pour retenir ce que tu as vraiment rencontré.", isComing: true),
    ]
}

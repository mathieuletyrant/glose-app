import GloseCore
import SwiftUI

/// The home: what Glose does and how to call it, a passage to try, the lexicon, and the way to the settings.
struct HomeView: View {
    private let store: SettingsStore
    private let secrets: any SecretStore
    private let transport: any HTTPTransport
    private let lexicon: LexiconStore
    @Bindable private var inbox = CaptureInbox.shared
    @State private var isShowingSettings = false
    @State private var isShowingActionGuide = false
    @State private var isShowingLexicon = false
    @State private var isTrying = false
    @State private var needsKey: Bool

    init(store: SettingsStore = .shared, secrets: any SecretStore = Keychain(), transport: any HTTPTransport = URLSessionTransport(), lexicon: LexiconStore = .live) {
        self.lexicon = lexicon
        self.store = store
        self.secrets = secrets
        self.transport = transport
        _needsKey = State(initialValue: store.settings.needsKey(secrets.apiKey))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("Comprendre un texte dans une autre langue, d'un geste.")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    example
                    if needsKey { keyCard }
                    steps
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 24)
            }
            .background(Color(.systemGroupedBackground))
            .safeAreaInset(edge: .bottom) { tryButton }
            // The system's own title and bar button: nothing drawn by hand.
            .navigationTitle("Glose")
            .navigationDestination(isPresented: $isShowingLexicon) { LexiconView(store: lexicon) }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Réglages", systemImage: "gearshape") { isShowingSettings = true }
                }
            }
        }
        .sheet(isPresented: $isShowingSettings, onDismiss: { needsKey = store.settings.needsKey(secrets.apiKey) }, content: {
            SettingsView(store: store, secrets: secrets, transport: transport, onClose: { isShowingSettings = false })
        })
        .sheet(isPresented: $isShowingActionGuide) {
            ActionGuideView { isShowingActionGuide = false }
        }
        // The capture the Action button's shortcut just took.
        .fullScreenCover(item: $inbox.captured) { captured in
            CaptureView(image: captured.image, engine: { .live(store: store, secrets: secrets) }, keep: lexicon.keeper(settings: store), onClose: { inbox.captured = nil })
        }
        .sheet(isPresented: $isTrying) {
            GlossPanel(passage: SettingsView.trialPassage, engine: .live(store: store, secrets: secrets)) { isTrying = false }
                .presentationDetents([.medium, .large])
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

    /// A way that leads somewhere is a button to it.
    @ViewBuilder private func row(_ way: Way) -> some View {
        switch way.opens {
        case .actionGuide: Button { isShowingActionGuide = true } label: { label(way) }.buttonStyle(.plain)
        case .lexicon: Button { isShowingLexicon = true } label: { label(way) }.buttonStyle(.plain)
        case nil: label(way)
        }
    }

    private func label(_ way: Way) -> some View {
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
            if way.opens != nil {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .padding(.top, 4)
                    .accessibilityHidden(true)
            }
        }
        .padding(16)
        .contentShape(.rect)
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
    var opens: Destination?
    var isComing = false

    var id: String { title }

    enum Destination {
        case actionGuide, lexicon
    }

    static let all = [
        Way(symbol: "square.and.arrow.up", title: "Partager → Glose", text: "Dans n'importe quelle app, sélectionne un texte, touche Partager, puis Glose. La traduction arrive tout de suite, puis le ton et les expressions."),
        Way(symbol: "photo", title: "Une capture, une photo", text: "Partage une image à Glose : il lit son texte sur l'iPhone, tu touches la phrase à expliquer."),
        Way(symbol: "button.programmable", title: "Le bouton Action", text: "Une pression pour expliquer ce qui est à l'écran, sans rien sélectionner. À régler une fois.", opens: .actionGuide),
        Way(symbol: "bookmark", title: "Tout est gardé", text: "Chaque expression expliquée rejoint ton lexique, avec la phrase où tu l'as croisée.", opens: .lexicon),
        Way(symbol: "graduationcap", title: "Tu t'entraînes dessus", text: "Quelques minutes par jour pour retenir ce que tu as vraiment rencontré.", isComing: true),
    ]
}

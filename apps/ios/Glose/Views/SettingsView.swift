import GloseCore
import SwiftUI
import Translation

/// The settings: who translates, the provider and its key, the explanations, and a passage to try them on.
struct SettingsView: View {
    private let store: SettingsStore
    private let secrets: any SecretStore
    private let transport: any HTTPTransport
    private let translatorInstalled: @Sendable () async -> Bool
    /// Closes the settings when they are shown over the home. Nil when they are the whole screen.
    private let onClose: (() -> Void)?
    @State private var settings: GloseSettings
    @State private var key: String
    /// False when the Keychain refused the key: the provider won't be called, and the screen says so.
    @State private var isKeyKept = true
    @State private var isTrying = false
    @State private var isChoosingModel = false
    /// What the key spent this month. Nil until OpenRouter said, and when it couldn't.
    @State private var spent: Double?
    /// Apple's languages aren't on the iPhone: their download is offered.
    @State private var needsLanguages = false
    /// Set, and set again, to ask iOS for the languages' download.
    @State private var download: TranslationSession.Configuration?

    init(
        store: SettingsStore = .shared,
        secrets: any SecretStore = Keychain(),
        transport: any HTTPTransport = URLSessionTransport(),
        translatorInstalled: @escaping @Sendable () async -> Bool = AppleTranslator.isInstalled,
        onClose: (() -> Void)? = nil
    ) {
        self.onClose = onClose
        self.store = store
        self.secrets = secrets
        self.transport = transport
        self.translatorInstalled = translatorInstalled
        _settings = State(initialValue: store.settings)
        _key = State(initialValue: secrets.apiKey ?? "")
    }

    var body: some View {
        // An inline title: a large one leaves an empty band above it.
        NavigationStack {
            Form {
                translation
                provider
                explanations
                trial
            }
            .navigationTitle("Réglages")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if let onClose {
                    ToolbarItem(placement: .confirmationAction) { Button("OK", action: onClose) }
                }
            }
        }
        .task { await checkLanguages() }
        // iOS shows its own sheet for the download; asked from here, never from the panel. The session isn't
        // Sendable: the closure stays off the main actor, so that it is never sent from it.
        .translationTask(download) { @Sendable session in
            try? await session.prepareTranslation()
            await checkLanguages()
        }
        .onChange(of: settings) { store.settings = settings }
        .onChange(of: key) { isKeyKept = secrets.keep(apiKey: key) }
        .task(id: SpendingAsk(provider: settings.provider, key: key, isTrying: isTrying)) { await readSpending() }
        .sheet(isPresented: $isChoosingModel) {
            ModelPicker(provider: settings.provider, key: key, transport: transport, model: $settings.provider.model) { isChoosingModel = false }
        }
        .sheet(isPresented: $isTrying) {
            GlossPanel(passage: Self.trialPassage, engine: .live(store: store, secrets: secrets)) { isTrying = false }
                .presentationDetents([.medium, .large])
        }
    }

    private var translation: some View {
        Section {
            Picker("Moteur de traduction", selection: $settings.mode) {
                Text("Auto").tag(TranslationMode.auto)
                Text("Apple").tag(TranslationMode.apple)
                Text("LLM").tag(TranslationMode.llm)
            }
            .pickerStyle(.segmented)
            if needsLanguages, settings.mode != .llm {
                Button("Télécharger les langues d'Apple", action: askForLanguages)
            }
        } header: {
            Text("Traduction")
        } footer: {
            Text(needsLanguages && settings.mode != .llm ? "\(modeHelp) La traduction d'Apple attend ses langues : l'anglais et le français." : modeHelp)
        }
    }

    private func checkLanguages() async {
        needsLanguages = await !translatorInstalled()
    }

    private func askForLanguages() {
        if download == nil {
            download = TranslationSession.Configuration(source: AppleTranslator.english, target: AppleTranslator.french)
        } else {
            download?.invalidate()
        }
    }

    private var modeHelp: String {
        switch settings.mode {
        case .auto: "Apple traduit tout de suite, le LLM affine avec le contexte."
        case .apple: "Gratuit et hors ligne, sans explication du contexte."
        case .llm: "Attend la réponse du LLM pour tout afficher."
        }
    }

    private var provider: some View {
        Section {
            LabeledContent("Clé d'API") {
                SecureField(settings.provider.isOpenRouter ? "sk-or-v1-…" : "Facultative", text: $key)
                    .multilineTextAlignment(.trailing)
            }
            Button { isChoosingModel = true } label: {
                LabeledContent("Modèle") {
                    HStack(spacing: 6) {
                        Text(settings.provider.model.isEmpty ? "Choisir" : settings.provider.model).lineLimit(1)
                        Image(systemName: "chevron.right").font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                    }
                }
            }
            .tint(.primary)
            LabeledContent("Adresse") {
                code(TextField(Provider.openRouter.baseURL, text: $settings.provider.baseURL))
                    .keyboardType(.URL)
            }
            // Only OpenRouter says what a call cost.
            if settings.provider.isOpenRouter {
                LabeledContent("Ce mois-ci", value: spent?.formatted(.currency(code: "USD").precision(.fractionLength(2))) ?? "–")
            }
        } header: {
            Text(settings.provider.isOpenRouter ? "OpenRouter" : "Fournisseur")
        } footer: {
            if isKeyKept {
                Text("OpenRouter par défaut. Toute adresse compatible OpenAI convient aussi, comme Ollama sur ton serveur.")
            } else {
                Label("La clé n'a pas pu être gardée dans le trousseau de l'iPhone : le fournisseur ne sera pas appelé.", systemImage: "exclamationmark.triangle")
            }
        }
    }

    /// Asked again when the key or the address changes, and when the trial's panel closes: it just spent.
    private struct SpendingAsk: Equatable {
        let provider: Provider
        let key: String
        let isTrying: Bool
    }

    private func readSpending() async {
        // A key being typed changes at each letter: only the one that stays is asked about.
        try? await Task.sleep(for: .milliseconds(600))
        guard !Task.isCancelled else { return }
        spent = try? await Spending(provider: settings.provider, key: key, transport: transport).thisMonth()
    }

    /// A field for an identifier: typed as it is, never corrected.
    private func code(_ field: TextField<Text>) -> some View {
        field
            .multilineTextAlignment(.trailing)
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
    }

    private var explanations: some View {
        Section {
            Picker("Langue", selection: $settings.language) {
                Text("Français").tag(ExplanationLanguage.french)
                Text("Anglais simple").tag(ExplanationLanguage.simpleEnglish)
            }
            Toggle(isOn: $settings.localOnly) {
                Text("Textes pro en local")
                Text("Rien ne quitte l'iPhone")
            }
        } header: {
            Text("Explications")
        } footer: {
            if settings.localOnly, settings.mode != .apple {
                Text("Ton fournisseur n'est jamais appelé : seul Apple Intelligence explique, s'il est disponible sur cet iPhone.")
            }
        }
    }

    private var trial: some View {
        Section {
            Button("Essayer sur une phrase") { isTrying = true }
        } footer: {
            Text("Dans n'importe quelle app : sélectionne un texte dans une autre langue, touche Partager, puis Glose.")
        }
    }

    static let trialPassage = "Can you take a stab at the onboarding flow? No rush, but let's circle back before EOD Thursday so we're not left holding the bag."
}

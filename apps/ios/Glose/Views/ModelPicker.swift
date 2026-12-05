import GloseCore
import SwiftUI

/// The provider's models to choose from: the recommended ones first, each with what a thousand glosses cost.
struct ModelPicker: View {
    private let provider: Provider
    private let key: String
    private let transport: any HTTPTransport
    @Binding private var model: String
    private let onClose: () -> Void
    /// Nil until the provider answered.
    @State private var models: [ProviderModel]?
    @State private var failed = false
    @State private var search = ""

    init(provider: Provider, key: String, transport: any HTTPTransport, model: Binding<String>, onClose: @escaping () -> Void) {
        self.provider = provider
        self.key = key
        self.transport = transport
        _model = model
        self.onClose = onClose
    }

    var body: some View {
        NavigationStack {
            List {
                if failed {
                    Label("La liste des modèles n'a pas pu être lue. Saisis un identifiant ci-dessous.", systemImage: "exclamationmark.triangle")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else if models == nil {
                    HStack(spacing: 8) {
                        ProgressView()
                        Text("Lecture des modèles…").foregroundStyle(.secondary)
                    }
                }
                section("Recommandés pour Glose", shown.filter(\.isRecommended), footer: "Les meilleurs modèles à moins de 1 $ les 1000 explications.")
                section(shown.contains(where: \.isRecommended) ? "Tous les autres" : "Modèles", shown.filter { !$0.isRecommended })
                Section("Autre modèle") {
                    TextField("Identifiant du modèle", text: $model)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                }
            }
            .searchable(text: $search, prompt: "Chercher un modèle")
            .navigationTitle("Modèle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) { Button("OK", action: onClose) }
            }
        }
        .task { await read() }
    }

    private var shown: [ProviderModel] {
        let words = search.trimmingCharacters(in: .whitespaces)
        guard !words.isEmpty else { return models ?? [] }
        return (models ?? []).filter { $0.name.localizedCaseInsensitiveContains(words) || $0.id.localizedCaseInsensitiveContains(words) }
    }

    @ViewBuilder
    private func section(_ title: String, _ models: [ProviderModel], footer: String? = nil) -> some View {
        if !models.isEmpty {
            Section {
                ForEach(models) { row($0) }
            } header: {
                Text(title)
            } footer: {
                if let footer { Text(footer) }
            }
        }
    }

    private func row(_ listed: ProviderModel) -> some View {
        Button {
            model = listed.id
            onClose()
        } label: {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(listed.name).foregroundStyle(Color.primary)
                    if listed.name != listed.id {
                        Text(listed.id).font(.caption).foregroundStyle(Color.secondary)
                    }
                }
                Spacer()
                if let cost = Self.cost(listed) {
                    Text(cost).font(.footnote).foregroundStyle(Color.secondary)
                }
                if listed.id == model {
                    Image(systemName: "checkmark")
                        .fontWeight(.semibold)
                        .accessibilityLabel("Choisi")
                }
            }
        }
    }

    /// "0,19 $ / 1000", what a thousand glosses cost. Nothing when the provider gives no price.
    static func cost(_ model: ProviderModel) -> String? {
        guard let cost = model.costPerThousandGlosses else { return nil }
        guard cost > 0 else { return "Gratuit" }
        return "\(cost.formatted(.currency(code: "USD").precision(.fractionLength(2)))) / 1000"
    }

    private func read() async {
        do {
            models = try await ModelList(provider: provider, key: key, transport: transport).models()
        } catch {
            models = []
            failed = true
        }
    }
}

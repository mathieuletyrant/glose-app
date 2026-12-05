import GloseCore
import SwiftUI

/// The lexicon: every expression Glose explained, with the passage it was met in. Searched, and removed by a swipe.
struct LexiconView: View {
    private let store: LexiconStore
    @State private var lexicon: Lexicon?
    @State private var isOnCloud = true
    @State private var search = ""

    init(store: LexiconStore = .live) {
        self.store = store
    }

    var body: some View {
        List {
            if let lexicon, !lexicon.entries.isEmpty {
                Section {
                    ForEach(lexicon.matching(search)) { entry in
                        row(entry)
                            .swipeActions {
                                Button("Retirer", systemImage: "trash", role: .destructive) { remove(entry) }
                            }
                    }
                } header: {
                    Text(lexicon.entries.count == 1 ? "1 expression" : "\(lexicon.entries.count) expressions")
                } footer: {
                    Text(isOnCloud
                        ? "Gardé dans iCloud Drive › Glose › lexique.md : un fichier que tu peux lire et compléter. Ce qui est expliqué avec « Textes pro en local » reste sur l'iPhone."
                        : "Gardé sur cet iPhone : iCloud Drive n'est pas disponible.")
                }
            }
        }
        .overlay {
            if lexicon?.entries.isEmpty == true {
                ContentUnavailableView("Rien encore", systemImage: "bookmark", description: Text("Chaque expression que Glose t'explique arrive ici, avec la phrase où tu l'as croisée."))
            } else if lexicon == nil {
                ProgressView()
            }
        }
        .searchable(text: $search, prompt: "Rechercher")
        .navigationTitle("Lexique")
        .task { await load() }
        .refreshable { await load() }
    }

    private func row(_ entry: LexiconEntry) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(entry.term).font(.headline)
                Spacer()
                if let day = entry.added.map(Self.said) {
                    Text(day).font(.caption).foregroundStyle(.secondary)
                }
            }
            if !entry.meaning.isEmpty { Text(entry.meaning).font(.subheadline) }
            if let context = entry.context {
                Text("« \(context) »")
                    .font(.footnote)
                    .italic()
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
    }

    /// "Aujourd'hui", "Hier", or the day as the file writes it.
    private static func said(_ day: String) -> String {
        let now = Date()
        if day == LexiconStore.day(now) { return "Aujourd'hui" }
        if day == LexiconStore.day(now.addingTimeInterval(-86_400)) { return "Hier" }
        return day
    }

    private func load() async {
        isOnCloud = await store.isOnCloud()
        lexicon = await store.read()
    }

    private func remove(_ entry: LexiconEntry) {
        lexicon?.remove(entry.term)
        Task {
            await store.remove(entry.term)
            await load()
        }
    }
}

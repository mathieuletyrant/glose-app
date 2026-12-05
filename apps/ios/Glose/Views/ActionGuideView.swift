import SwiftUI

/// How to put "Expliquer l'écran" under the Action button: iOS lets a shortcut take the capture, not an app.
struct ActionGuideView: View {
    let onClose: () -> Void
    @Environment(\.openURL) private var openURL

    private static let steps = [
        "Ouvre l'app Raccourcis et crée un raccourci avec le bouton +.",
        "Ajoute l'action « Prendre une capture d'écran ».",
        "Ajoute ensuite l'action « Expliquer l'écran » de Glose : elle reçoit la capture. Si « Capture » reste vide, fais un appui long dessus et choisis la capture d'écran.",
        "Dans Réglages › Bouton Action, choisis Raccourci, puis celui que tu viens de créer.",
    ]

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .firstTextBaseline, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(Color.glose)
                                .frame(width: 26, height: 26)
                                .background(Color.glose.opacity(0.12), in: .circle)
                            Text(step)
                        }
                        .accessibilityElement(children: .combine)
                    }
                } header: {
                    Text("À faire une fois")
                } footer: {
                    Text("Ensuite : une pression sur le bouton Action, Glose s'ouvre sur ton écran figé, tu touches la phrase à expliquer. Le texte est lu sur l'iPhone.")
                }
                Section {
                    Button("Ouvrir Raccourcis", systemImage: "square.2.layers.3d") {
                        if let shortcuts = URL(string: "shortcuts://") { openURL(shortcuts) }
                    }
                } footer: {
                    Text("Le même raccourci se lance aussi en touchant deux fois le dos de l'iPhone (Réglages › Accessibilité › Toucher › Toucher le dos) ou depuis le Centre de contrôle.")
                }
            }
            .navigationTitle("Le bouton Action")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("OK", action: onClose)
                }
            }
        }
    }
}

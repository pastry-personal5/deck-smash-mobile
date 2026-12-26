import Domain
import SwiftUI

struct HomeView: View {
    let decks: [Deck]
    let importDecks: () -> Void

    var body: some View {
        List(decks, id: \.name) { deck in
            Text(deck.name)
                .lineLimit(2)
                .truncationMode(.middle)
        }
        .listStyle(.plain)
        .overlay {
            if decks.isEmpty { EmptyHome(importDecks: importDecks) }
        }
        .navigationTitle("Deck Smash")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct EmptyHome: View {
    let importDecks: () -> Void

    var body: some View {
        ContentUnavailableView {
            Text("No decks yet")
        } description: {
            Text("Import Anki decks, or choose the folder you already use on another device.")
        } actions: {
            Button("Import Decks", action: importDecks)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
            // Comes with sync.
            Button("Choose Sync Folder") {}
                .controlSize(.large)
                .disabled(true)
        }
    }
}

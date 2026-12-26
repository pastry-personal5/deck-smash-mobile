import Application
import Domain
import SwiftUI

struct HomeView: View {
    let decks: [BrowseLibrary.Entry]
    let open: (BrowseLibrary.Entry) -> Void
    let importDecks: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        List(decks, id: \.deck.name) { entry in
            Button {
                open(entry)
            } label: {
                DeckRow(entry: entry)
            }
            .buttonStyle(RowStyle())
            .listRowInsets(EdgeInsets())
            // The headings have their own line.
            .listSectionSeparator(.hidden, edges: .top)
        }
        .listStyle(.plain)
        // Above the list, so that the headings stay while it scrolls.
        .safeAreaInset(edge: .top, spacing: 0) {
            if !decks.isEmpty, !textSize.isAccessibilitySize { Headings() }
        }
        .overlay {
            if decks.isEmpty { EmptyHome(importDecks: importDecks) }
        }
        .navigationTitle("Deck Smash")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct Headings: View {
    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Name").frame(maxWidth: .infinity, alignment: .leading)
                NumberColumns(numbers: nil)
            }
            .font(.caption2.weight(.medium))
            .foregroundStyle(Color.zero)
            .dynamicTypeSize(...NumberColumns.largestText)
            .padding(.horizontal)
            .padding(.vertical, 8)
            Divider()
        }
        .background(.background)
    }
}

private struct DeckRow: View {
    let entry: BrowseLibrary.Entry
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // At the accessibility sizes, columns would leave no room for the name.
        if textSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) {
                name
                LabelledNumbers(numbers: entry.numbers)
            }
        } else {
            HStack {
                name
                NumberColumns(numbers: entry.numbers)
                    .dynamicTypeSize(...NumberColumns.largestText)
            }
        }
    }

    private var name: some View {
        Text(entry.deck.name)
            .lineLimit(2)
            .truncationMode(.middle)
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// On the usual grey of a tapped row, the numbers would be too pale.
private struct RowStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal)
            .padding(.vertical, 11)
            .frame(minHeight: 44)
            .background(configuration.isPressed ? Color(light: 0xF2F2F7, dark: 0x2C2C2E) : .clear)
            .contentShape(.rect)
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

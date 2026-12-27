import Application
import Domain
import SwiftUI

struct HomeView: View {
    let model: AppModel
    /// Highlighted beside its card.
    let openDeck: String?
    let chooseFolder: () -> Void
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        List {
            // Large text would not fit below the notices, so there everything scrolls together.
            if textSize.isAccessibilitySize {
                Group {
                    notices
                    if model.decks.isEmpty { emptyHome }
                }
                .listRowSeparator(.hidden)
            }
            ForEach(model.decks, id: \.deck.name) { entry in
                Button {
                    model.open(entry)
                } label: {
                    DeckRow(entry: entry)
                }
                .buttonStyle(RowStyle(isOpen: entry.deck.name == openDeck))
                .accessibilityAddTraits(entry.deck.name == openDeck ? .isSelected : [])
                .listRowInsets(EdgeInsets())
                // The headings have their own line.
                .listSectionSeparator(.hidden, edges: .top)
            }
        }
        .listStyle(.plain)
        // Beside the card, iOS would show glass, on which the numbers are harder to read.
        .scrollContentBackground(.hidden)
        .background(Color(.systemBackground))
        // Above the list, so that the headings stay while it scrolls.
        .safeAreaInset(edge: .top, spacing: 0) {
            VStack(spacing: 0) {
                if !textSize.isAccessibilitySize {
                    notices.padding(.horizontal).padding(.bottom, 8)
                    if !model.decks.isEmpty { Headings() }
                }
            }
        }
        .overlay {
            if model.decks.isEmpty, !textSize.isAccessibilitySize { emptyHome }
        }
        .navigationTitle("Deck Smash")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var emptyHome: some View {
        EmptyHome(
            status: model.syncing.status, importDecks: { model.screen = .importing },
            chooseFolder: chooseFolder)
    }

    private var notices: some View {
        Group {
            ForEach(visibleNotices, id: \.self) { notice in
                NoticeView(notice: notice, chooseFolder: chooseFolder)
            }
            if showsSyncPanel {
                StudySyncPanel(syncing: model.syncing, chooseFolder: chooseFolder)
            }
        }
    }

    private var detailHasSyncPanel: Bool {
        openDeck != nil && (model.ready?.isDeckDeleted == false || model.study?.isDone == true)
    }

    private var visibleNotices: [AppModel.Notice] {
        if detailHasSyncPanel, model.syncing.studyStatus == .chooseFolder {
            return model.notices.filter { $0 == .needsNewerApp }
        }
        return model.notices
    }

    private var showsSyncPanel: Bool {
        guard !model.decks.isEmpty, let status = model.syncing.studyStatus, status != .chooseFolder
        else { return false }
        return openDeck == nil || (!detailHasSyncPanel && status == .retry)
    }
}

private struct NoticeView: View {
    let notice: AppModel.Notice
    let chooseFolder: () -> Void

    var body: some View {
        let words = Words.notice(notice)
        VStack(alignment: .leading, spacing: 4) {
            Text(words.title).font(.subheadline.bold())
            Text(words.text).font(.subheadline)
            if notice != .needsNewerApp {
                Button(action: chooseFolder) {
                    Text("Choose Sync Folder").multilineTextAlignment(.leading)
                }
                .font(.subheadline.bold())
                .frame(minHeight: 44)
                // Only this button, also inside a row of the list.
                .buttonStyle(.borderless)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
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

/// On the usual grey of a tapped or selected row, the numbers would be too pale.
private struct RowStyle: ButtonStyle {
    let isOpen: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal)
            .padding(.vertical, 11)
            .frame(minHeight: 44)
            .background(
                configuration.isPressed || isOpen
                    ? Color(light: 0xF2F2F7, dark: 0x2C2C2E) : .clear
            )
            .contentShape(.rect)
    }
}

private struct EmptyHome: View {
    let status: SyncStatus
    let importDecks: () -> Void
    let chooseFolder: () -> Void

    var body: some View {
        if status.waiting > 0 {
            ContentUnavailableView {
                Text("Waiting for your decks")
            } description: {
                Text(Words.waitingForDecks(status.waiting))
            }
        } else {
            ContentUnavailableView {
                Text("No decks yet")
            } description: {
                if status.access == .notSetUp {
                    Text(
                        "Import Anki decks, or choose the folder you already use on another device."
                    )
                }
            } actions: {
                Button("Import Decks", action: importDecks)
                    .buttonStyle(.borderedProminent)
                    .controlSize(.large)
                if status.access == .notSetUp {
                    Button("Choose Sync Folder", action: chooseFolder)
                        .buttonStyle(.borderless)
                        .controlSize(.large)
                }
            }
        }
    }
}

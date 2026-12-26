import Application
import SwiftUI
import UniformTypeIdentifiers

/// All decks, to look one up or to delete some, and the files that are not ready.
struct ManageDecksView: View {
    let model: ManageModel
    let status: SyncStatus
    let importDecks: () -> Void
    let importFiles: ([URL]) -> Void
    @State private var isChoosing = false

    private var isDetailOpen: Binding<Bool> {
        Binding(get: { model.openDeck != nil }, set: { if !$0 { model.closeDetails() } })
    }

    var body: some View {
        let decks = model.contents?.decks ?? []
        let files = model.contents?.notReady ?? []
        List {
            ForEach(decks, id: \.deck) { row($0) }
            if !files.isEmpty {
                Section("Files not ready") {
                    ForEach(files, id: \.hash) { fileRow($0) }
                }
            }
        }
        .listStyle(.plain)
        .disabled(model.isDeleting)
        .overlay {
            if model.contents != nil, decks.isEmpty, files.isEmpty {
                NoDecks(importDecks: importDecks)
            }
        }
        .safeAreaInset(edge: .bottom) {
            if let selection = model.selection {
                StudyButton(title: Words.deleteButton(selection.count)) {
                    model.askAboutSelection()
                }
                .tint(.red)
                .disabled(selection.isEmpty || model.isDeleting)
                .padding(.horizontal)
                .padding(.bottom, 8)
                .readableWidth()
            }
        }
        .navigationTitle(model.selection.map { "\($0.count) selected" } ?? "Manage Decks")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if model.selection == nil, !decks.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Select") { model.select() }
                }
            }
        }
        .navigationDestination(isPresented: isDetailOpen) { DeckDetailsView(model: model) }
        .fileImporter(
            isPresented: $isChoosing, allowedContentTypes: ImportView.fileTypes,
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result { importFiles(urls) }
        }
        .task { await model.load() }
    }

    private func row(_ item: BrowseLibrary.DeckSize) -> some View {
        let isSelected = model.selection?.contains(item.deck) == true
        return Button {
            if model.selection == nil {
                Task { await model.open(item.deck) }
            } else {
                model.toggle(item.deck)
            }
        } label: {
            HStack(spacing: 12) {
                if model.selection != nil {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(
                            isSelected ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                }
                VStack(alignment: .leading, spacing: 4) {
                    Text(item.deck)
                    Text(Words.count(item.cards, "card"))
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if model.selection == nil {
                    Image(systemName: "chevron.forward")
                        .font(.footnote.weight(.semibold)).foregroundStyle(.tertiary)
                }
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func fileRow(_ file: PackageStatus) -> some View {
        Menu {
            Button("Import Again") { isChoosing = true }
            Button("Delete", role: .destructive) { model.ask(about: file) }
        } label: {
            Text(Words.notReady(file, status: status))
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
        }
        .foregroundStyle(.primary)
    }
}

struct NoDecks: View {
    let importDecks: () -> Void

    var body: some View {
        ContentUnavailableView {
            Text("No decks yet")
        } actions: {
            Button("Import Decks", action: importDecks)
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
        }
    }
}

/// One deck: its cards, its files and what is deleted with it.
struct DeckDetailsView: View {
    let model: ManageModel

    var body: some View {
        List {
            // Empty while it closes, or until it is loaded.
            if let details = model.details {
                Section {
                    LabeledContent("Cards", value: details.cards.formatted())
                    LabeledContent("Started", value: details.started.formatted())
                    LabeledContent("Imported", value: Words.importDate(details.imported))
                    LabeledContent(details.files.count == 1 ? "File" : "Files") {
                        VStack(alignment: .trailing) {
                            // Two files can have the same name.
                            ForEach(Array(details.files.enumerated()), id: \.offset) {
                                Text($0.element)
                            }
                        }
                    }
                } header: {
                    Text(details.deck)
                        .font(.title2.bold()).foregroundStyle(Color.primary).textCase(nil)
                        .padding(.bottom, 8)
                }
                names(
                    details.files.count == 1 ? "Also in this file" : "Also in these files",
                    details.alsoInFiles)
                names("Also deleted with it", details.alsoDeleted)
                Section {
                    Button("Delete Deck", role: .destructive) { model.askAboutDetails() }
                        .disabled(model.isDeleting)
                }
            }
        }
        .navigationTitle("Deck Details")
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder private func names(_ title: LocalizedStringKey, _ names: [String]) -> some View {
        if !names.isEmpty {
            Section(title) { ForEach(names, id: \.self) { Text($0) } }
        }
    }
}

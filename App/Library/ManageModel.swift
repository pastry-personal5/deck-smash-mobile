import Application
import Domain
import Observation

/// The decks in Manage Decks, which of them are selected, and the question before they are deleted.
@MainActor @Observable
final class ManageModel {
    struct Question: Equatable {
        let group: DeckGroups.Group
        /// If the user chose a file that is not ready.
        var file: String?
    }

    /// Nothing until they were loaded.
    private(set) var contents: BrowseLibrary.Contents?
    /// Nothing unless the user is selecting.
    private(set) var selection: Set<String>?
    /// The deck of Deck Details.
    private(set) var openDeck: String?
    private(set) var details: BrowseLibrary.Details?
    var question: Question?
    private(set) var isDeleting = false

    @ObservationIgnored var browse: BrowseLibrary?
    @ObservationIgnored var removeDeck: RemoveDeck?
    /// Gets the names of the deleted decks, before anything is loaded again.
    @ObservationIgnored var onDeleted: (Set<String>) async -> Void = { _ in }
    @ObservationIgnored var onNotDeleted: () -> Void = {}
    @ObservationIgnored var onFailure: (any Error) -> Void = { _ in }

    /// Also after a sync, which can bring or delete decks.
    func load() async {
        guard let browse else { return }
        do {
            let new = try await browse.contents()
            contents = new
            // Decks that are gone are left out, and a new file can link more of them.
            selection = selection.map { new.groups.group(of: $0).decks }
            if new.decks.isEmpty { selection = nil }
            if let deck = openDeck {
                let new = try await browse.details(of: deck)
                guard openDeck == deck else { return }
                details = new
                if new == nil { openDeck = nil }
            }
        } catch {
            onFailure(error)
        }
    }

    func open(_ deck: String) async {
        openDeck = deck
        details = nil
        await load()
    }

    func closeDetails() {
        openDeck = nil
        details = nil
    }

    /// The user has left the screen.
    func close() {
        closeDetails()
        selection = nil
        question = nil
    }

    // MARK: Selecting

    func select() { selection = [] }
    func cancelSelecting() { selection = nil }

    /// Decks that share a file are selected together, and deselected together.
    func toggle(_ deck: String) {
        guard let selection, let group = contents?.groups.group(of: [deck]).decks else { return }
        self.selection =
            selection.contains(deck) ? selection.subtracting(group) : selection.union(group)
    }

    // MARK: Deleting

    func askAboutSelection() {
        guard let selection, !selection.isEmpty, let contents else { return }
        question = Question(group: contents.groups.group(of: selection))
    }

    func askAboutDetails() {
        if let details { question = Question(group: details.group) }
    }

    /// Selects the decks that go with the file, so that their names are behind the question.
    func ask(about file: PackageStatus) {
        guard let group = contents?.groups.group(of: [], files: [file.hash]) else { return }
        if !group.decks.isEmpty { selection = group.decks }
        question = Question(group: group, file: file.file)
    }

    /// Asks again if more decks or files have joined since the question.
    func delete(_ asked: Question, at moment: Moment = .now) async {
        guard let removeDeck, !isDeleting else { return }
        question = nil
        isDeleting = true
        defer { isDeleting = false }
        do {
            if let grown = try await removeDeck.remove(asked.group, at: moment) {
                await load()
                if selection != nil { selection = grown.decks }
                question = Question(group: grown, file: asked.file)
                return
            }
        } catch {
            onNotDeleted()
            return
        }
        await onDeleted(asked.group.decks)
        closeDetails()
        selection = nil
        await load()
    }
}

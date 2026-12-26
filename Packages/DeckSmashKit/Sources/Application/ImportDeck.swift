import Domain
import Foundation

public struct ImportDeck: Sendable {
    /// A deck file under the name that the user knows.
    public struct ChosenFile: Sendable {
        public let name: String
        public let file: DeckFile
        /// What is unsupported in each card, by its place in the file.
        let features: [Int: Set<CardFeature>]

        public init(name: String, file: DeckFile) {
            self.name = name
            self.file = file
            features = Self.features(of: file.contents)
        }

        private static func features(of contents: PackageContents) -> [Int: Set<CardFeature>] {
            let notes = Dictionary(uniqueKeysWithValues: contents.notes.map { ($0.id, $0) })
            let types = Dictionary(uniqueKeysWithValues: contents.noteTypes.map { ($0.id, $0) })
            var features: [Int: Set<CardFeature>] = [:]
            for (index, card) in contents.cards.enumerated() {
                // The user cancelled. Nobody will see the result.
                if Task.isCancelled { break }
                guard let note = notes[card.noteID], let type = types[note.noteTypeID] else {
                    continue
                }
                let id = CardID(deck: card.deck, guid: note.guid, number: card.number)
                let found = CardRenderer(note: note, type: type, card: id).features
                if !found.isEmpty { features[index] = found }
            }
            return features
        }
    }

    private let store: any Store
    private let library: any PackageLibrary
    private let journal: Journal

    public init(store: any Store, library: any PackageLibrary, journal: Journal) {
        self.store = store
        self.library = library
        self.journal = journal
    }

    /// Throws `DeckFileError` if the file is refused.
    @concurrent
    public func read(_ url: URL) async throws -> ChosenFile {
        ChosenFile(name: url.lastPathComponent, file: try await library.open(url))
    }

    @concurrent
    public func preview(
        _ files: [ChosenFile], answers: [ImportPreview.Question: ImportPreview.Answer] = [:]
    ) async throws -> ImportPreview {
        try store.read { tables in
            let present = try Present(tables)
            let decks = try tables.decks().map { deck in
                (deck.name, Set(try tables.cards(in: deck.name).map(\.id.guid)))
            }
            return ImportPreview(
                files.map { file in
                    ImportPreview.File(
                        contents: file.file.contents, status: present.status(of: file.file.hash),
                        deckNames: present.deckNames(of: file.file), features: file.features)
                },
                existing: Dictionary(uniqueKeysWithValues: decks),
                graded: try tables.gradedCards(), answers: answers)
        }
    }

    /// Saves all files or none.
    @concurrent
    public func save(
        _ files: [ChosenFile], renames: [String: String], at moment: Moment
    ) async throws {
        let present = try store.read { try Present($0) }
        let files = files.filter { present.status(of: $0.file.hash) != .imported }
        // A missing file already has its entry.
        let events = files.filter { present.status(of: $0.file.hash) == .new }
            .map { file in
                LogEntry.Event.importPackage(
                    hash: file.file.hash, file: file.name, renamed: renames)
            }
        try await journal.record(events, files: files.map(\.file), at: moment)
    }

    /// What is imported already.
    private struct Present {
        let state: LogState
        let complete: Set<String>

        init(_ tables: any StoreTables) throws {
            state = LogState(try tables.changes())
            complete = Set(
                try tables.packages().filter { $0.isOnDevice && $0.hasCards }.map(\.hash))
        }

        func status(of hash: String) -> ImportPreview.Status {
            guard state.inUse.contains(where: { $0.hash == hash }) else { return .new }
            return complete.contains(hash) ? .imported : .missing
        }

        func deckNames(of file: DeckFile) -> [String: String] {
            // A new import is dated after every other change.
            let stamp =
                state.inUse.first { $0.hash == file.hash }?.stamp ?? Stamp(time: .max, id: "")
            return Dictionary(
                uniqueKeysWithValues: file.contents.decks.map {
                    ($0.name, state.name(of: $0.name, at: stamp))
                })
        }
    }
}

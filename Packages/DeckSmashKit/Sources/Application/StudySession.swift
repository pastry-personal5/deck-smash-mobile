import Domain
import Foundation

/// One deck being studied: gives its next card, and records the grade.
public actor StudySession {
    private let store: any Store
    private let library: any PackageLibrary
    private let journal: Journal
    private let deck: String
    /// The renames when it was first read. Nothing before that.
    private var knownRenames: [LogState.Rename]?
    /// The card that waits for its grade.
    private var open: DeckCard?
    /// Cards of one deck can come from several files.
    private var media: [String: PackageMedia] = [:]

    public init(
        deck: String, store: any Store, library: any PackageLibrary, journal: Journal
    ) {
        self.deck = deck
        self.store = store
        self.library = library
        self.journal = journal
    }

    /// Nothing when the deck is done for today, or when `deckState` is not `here`.
    public func next(at now: Moment) throws -> StudyCard? {
        try store.read { tables in
            let state = LogState(try tables.changes())
            open = nil
            // Before the queue, because another deck can have this name now.
            guard try deckState(tables, state) == .here else { return nil }
            let queue = StudyQueue(
                try tables.cards(in: deck), at: now, settings: state.settings,
                studied: try tables.studied(on: StudyDay.counted(at: now)))
            guard let card = queue.next, let (note, type) = try tables.note(of: card) else {
                return nil
            }
            // Looked up first, and not remembered without its file, which sync can still bring.
            let isKept = (try? library.kept())?.contains(card.package) == true
            let media = media[card.package] ?? library.media(of: card.package)
            if isKept { self.media[card.package] = media }
            open = card
            return StudyCard(
                id: card.id, numbers: queue.numbers,
                autoplay: try tables.decks().first { $0.name == deck }?.autoplay ?? true,
                note: note, type: type, media: media)
        }
    }

    /// Grades the open card, once. If this throws, the card is still open.
    public func grade(_ grade: Grade, at now: Moment) async throws {
        _ = try await saveGrade(grade, at: now)
    }

    /// Also returns the journal entry ID so the app can confirm it reached the sync folder.
    public func saveGrade(_ grade: Grade, at now: Moment) async throws -> UUID? {
        guard let card = open else { return nil }
        // Before waiting, so that a second grade finds no card.
        open = nil
        do {
            return try await journal.record([.review(card.id, grade)], at: now).first?.id
        } catch {
            open = card
            throw error
        }
    }

    public enum DeckState: Sendable {
        case here
        /// It has another name, or was gone before this session read anything.
        case moved
        case deleted
    }

    /// Whether the deck is still the one that was opened.
    public func deckState() throws -> DeckState {
        try store.read { try deckState($0, LogState(try $0.changes())) }
    }

    /// Its present name, which another device can have changed.
    public func deckName() throws -> String {
        let state = try store.read { LogState(try $0.changes()) }
        return state.newName(of: deck, since: knownRenames ?? state.renames) ?? deck
    }

    private func deckState(_ tables: any StoreTables, _ state: LogState) throws -> DeckState {
        let decks = Set(try tables.decks().map(\.name))
        guard let known = knownRenames else {
            guard decks.contains(deck) else { return .moved }
            knownRenames = state.renames
            return .here
        }
        if let name = state.newName(of: deck, since: known) {
            return decks.contains(name) ? .moved : .deleted
        }
        return decks.contains(deck) ? .here : .deleted
    }

    public func summary(at now: Moment) throws -> DeckSummary {
        try store.read { tables in
            let state = LogState(try tables.changes())
            _ = try deckState(tables, state)
            return DeckSummary(
                try tables.cards(in: deck), at: now, settings: state.settings,
                studiedToday: try tables.studied(on: StudyDay.counted(at: now)),
                studiedTomorrow: try tables.studied(on: StudyDay.counted(at: now.nextDay)))
        }
    }
}

/// A card with all that is needed to show it.
public struct StudyCard: Sendable {
    public struct Missing: Equatable, Sendable {
        public let clips: [String]
        public let images: [String]

        public init(clips: [String], images: [String]) {
            self.clips = clips
            self.images = images
        }
    }

    public let id: CardID
    /// What the deck would give today, with this card.
    public let numbers: StudyNumbers
    /// Whether the deck plays sound by itself.
    public let autoplay: Bool
    public let media: PackageMedia
    private let note: Note
    private let type: NoteType
    private let renderer: CardRenderer

    init(
        id: CardID, numbers: StudyNumbers, autoplay: Bool, note: Note, type: NoteType,
        media: PackageMedia
    ) {
        self.id = id
        self.numbers = numbers
        self.autoplay = autoplay
        self.note = note
        self.type = type
        renderer = CardRenderer(note: note, type: type, card: id)
        self.media = media
    }

    public func word(fields: [Int64: String]) -> String? {
        CardWord.read(note, type: type, field: fields[type.id])
    }

    @concurrent
    public func render(_ side: CardSide.Kind, look: CardLook) async -> CardSide {
        renderer.render(side, look: look)
    }

    /// The media of a side that cannot be read, each once. Ends early if cancelled, because the
    /// images of the next card wait for the same file.
    @concurrent
    public func missing(in side: CardSide) async -> Missing {
        var clips: [String] = []
        for sound in side.sounds where !clips.contains(sound.file) && !Task.isCancelled {
            if await media.data(sound.file) == nil { clips.append(sound.file) }
        }
        var images: [String] = []
        for image in side.images where !Task.isCancelled {
            if await media.data(image) == nil { images.append(image) }
        }
        return Missing(clips: clips, images: images)
    }
}

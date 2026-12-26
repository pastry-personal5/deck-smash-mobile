import Domain

public enum StoreError: Error, Equatable {
    /// Only a fresh start helps.
    case damaged
    /// Only updating the app helps.
    case madeByNewerApp
    case full
    /// Anything else, such as a file that iOS has locked. Trying again may help.
    case unavailable(String)
}

/// The local database. Throws `StoreError`, and whatever `body` throws.
public protocol Store: Sendable {
    func read<T>(_ body: (any StoreTables) throws -> T) throws -> T
    /// Saves everything or nothing.
    func write<T>(_ body: (any StoreTables) throws -> T) throws -> T
}

/// The tables, inside one transaction.
public protocol StoreTables {
    // MARK: The log

    /// Returns false, and changes nothing, if the log has an entry with this ID.
    func add(_ line: LogLine) throws -> Bool
    /// Every import, removal and setting that can be applied.
    func changes() throws -> [LogEntry]
    /// Every review that can be applied.
    func reviews() throws -> [LogEntry]

    // MARK: Tables made from the log and the packages

    /// Whether these tables are missing, or were made by another version of the app.
    func needRebuild() throws -> Bool
    /// Empties these tables. The log stays.
    func reset() throws
    func save(_ contents: PackageContents, of package: String) throws
    func packagesWithCards() throws -> Set<String>
    /// Every note of a package, once for each deck that has a card of it.
    func notes(in package: String) throws -> [DeckNote]
    func save(_ review: Review) throws
    func deleteReviews() throws
    /// Makes the decks and cards from the saved contents of these packages, and deletes the
    /// contents of all others.
    func show(_ packages: [LogState.Package], onDevice: Set<String>, state: LogState) throws

    // MARK: Reading

    func packages() throws -> [PackageStatus]
    /// Sorted by name.
    func decks() throws -> [Deck]
    /// In deck order.
    func cards(in deck: String) throws -> [DeckCard]
    func note(of card: DeckCard) throws -> (note: Note, type: NoteType)?
    /// In time order.
    func reviews(of card: CardID) throws -> [Review]
}

/// A card, and the package its note comes from.
public struct DeckCard: Hashable, Sendable {
    public let id: CardID
    public let package: String
    public let noteID: Int64

    public init(id: CardID, package: String, noteID: Int64) {
        self.id = id
        self.package = package
        self.noteID = noteID
    }
}

/// A package in use. It is waiting unless both are true.
public struct PackageStatus: Hashable, Sendable {
    public let hash: String
    public let file: String
    public let isOnDevice: Bool
    /// True without the file after a backup is restored, because backups leave files out.
    public let hasCards: Bool

    public init(hash: String, file: String, isOnDevice: Bool, hasCards: Bool) {
        self.hash = hash
        self.file = file
        self.isOnDevice = isOnDevice
        self.hasCards = hasCards
    }
}

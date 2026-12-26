/// A card, and the package its note comes from.
public struct DeckCard: Hashable, Sendable {
    public let id: CardID
    public let package: String
    public let noteID: Int64
    /// Made by `Sibling`.
    public let sibling: String
    /// Nothing for a new card.
    public var schedule: Schedule?

    public init(
        id: CardID, package: String, noteID: Int64, sibling: String, schedule: Schedule?
    ) {
        self.id = id
        self.package = package
        self.noteID = noteID
        self.sibling = sibling
        self.schedule = schedule
    }
}

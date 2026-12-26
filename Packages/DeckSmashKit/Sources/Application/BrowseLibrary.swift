import Domain

public struct BrowseLibrary: Sendable {
    private let store: any Store

    public init(store: any Store) { self.store = store }

    /// In the order that Home shows them.
    @concurrent
    public func decks() async throws -> [Deck] {
        try store.read { try $0.decks() }.sorted { Deck.isOrdered($0.name, before: $1.name) }
    }
}

import Domain

public struct BrowseLibrary: Sendable {
    /// A deck with its three numbers.
    public struct Entry: Equatable, Sendable {
        public let deck: Deck
        public let numbers: StudyNumbers
    }

    private let store: any Store

    public init(store: any Store) { self.store = store }

    /// In the order that Home shows them.
    @concurrent
    public func decks(at now: Moment) async throws -> [Entry] {
        try store.read { tables in
            let newPerDay = LogState(try tables.changes()).settings.newCardsPerDay
            let studied = try tables.studied(on: StudyDay.counted(at: now))
            return try tables.decks().map { deck in
                let queue = StudyQueue(
                    try tables.cards(in: deck.name), at: now, newPerDay: newPerDay,
                    studied: studied)
                return Entry(deck: deck, numbers: queue.numbers)
            }
        }.sorted { Deck.isOrdered($0.deck.name, before: $1.deck.name) }
    }
}

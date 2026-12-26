import Domain

/// Deletes decks on every device. Their reviews stay in the log.
public struct RemoveDeck: Sendable {
    private let journal: Journal

    public init(journal: Journal) { self.journal = journal }

    /// Deletes all of the group or nothing. If more belongs to it by now than the user saw, returns
    /// the new group instead, to ask again.
    @concurrent
    public func remove(
        _ group: DeckGroups.Group, at moment: Moment
    ) async throws -> DeckGroups.Group? {
        try await journal.remove(group, at: moment)
    }
}

extension DeckGroups {
    init(_ tables: any StoreTables) throws {
        let state = LogState(try tables.changes())
        let saved = try tables.packagesWithCards()
        let inUse = Set(state.inUse.map(\.hash))
        let names = try tables.deckNames()
        var decks: [String: Set<String>] = [:]
        var awaited: [String: Set<String>] = [:]
        for package in try tables.packages() {
            decks[package.hash] = names[package.hash] ?? []
            if !inUse.contains(package.hash) {
                awaited[package.hash] = state.awaited(by: package.hash, withCards: saved)
            }
        }
        self.init(decks: decks, awaited: awaited)
    }
}

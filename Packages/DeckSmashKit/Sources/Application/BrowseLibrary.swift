import Domain

public struct BrowseLibrary: Sendable {
    /// A deck with its three numbers.
    public struct Entry: Equatable, Sendable {
        public let deck: Deck
        public let numbers: StudyNumbers
    }

    public struct DeckSize: Equatable, Sendable {
        public let deck: String
        public let cards: Int
    }

    /// What Manage Decks shows.
    public struct Contents: Sendable {
        /// In the order of Home.
        public let decks: [DeckSize]
        /// Files in use that are not on this device, or whose cards are not.
        public let notReady: [PackageStatus]
        public let groups: DeckGroups
    }

    public struct Details: Equatable, Sendable {
        public let deck: String
        public let cards: Int
        /// How many cards were ever graded.
        public let started: Int
        /// The latest import, in milliseconds since 1970.
        public let imported: Int64
        /// The names of its files, in the order of their import.
        public let files: [String]
        /// The other decks in these files.
        public let alsoInFiles: [String]
        /// Decks in none of these files that are deleted with it.
        public let alsoDeleted: [String]
        public let group: DeckGroups.Group
    }

    public struct WordFields: Equatable, Identifiable, Sendable {
        public let id: Int64
        public let name: String
        public let deck: String
        public let fields: [String]

        public func field(chosen: String?) -> String? {
            if let chosen, fields.contains(chosen) { return chosen }
            return fields.first
        }
    }

    private let store: any Store

    public init(store: any Store) { self.store = store }

    /// In the order that Home shows them.
    @concurrent
    public func decks(at now: Moment) async throws -> [Entry] {
        try store.read { tables in
            let settings = LogState(try tables.changes()).settings
            let studied = try tables.studied(on: StudyDay.counted(at: now))
            return try sortedDecks(tables).map { deck in
                let queue = StudyQueue(
                    try tables.cards(in: deck.name), at: now, settings: settings,
                    studied: studied)
                return Entry(deck: deck, numbers: queue.numbers)
            }
        }
    }

    /// What is left in all decks together. A pair of directions counts once, and so does a
    /// daily limit that all decks share.
    @concurrent
    public func today(at now: Moment) async throws -> StudyNumbers {
        try store.read { tables in
            StudyQueue(
                try sortedDecks(tables).flatMap { try tables.cards(in: $0.name) }, at: now,
                settings: LogState(try tables.changes()).settings,
                studied: try tables.studied(on: StudyDay.counted(at: now))
            ).numbers
        }
    }

    /// The first study day with cards in any deck, if nothing is studied until then. Later days
    /// have cards too, because cards stay due.
    @concurrent
    public func firstStudyDay(at now: Moment) async throws -> StudyDay? {
        try store.read { tables in
            let summary = DeckSummary(
                try sortedDecks(tables).flatMap { try tables.cards(in: $0.name) }, at: now,
                settings: LogState(try tables.changes()).settings,
                studiedToday: try tables.studied(on: StudyDay.counted(at: now)),
                studiedTomorrow: try tables.studied(on: StudyDay.counted(at: now.nextDay)))
            if summary.numbers != StudyNumbers(new: 0, learning: 0, due: 0) {
                return StudyDay(now)
            }
            return switch summary.nextCards {
            case .tomorrow: StudyDay(now).advanced(by: 1)
            case .later(let day): day
            case nil: nil
            }
        }
    }

    @concurrent
    public func contents() async throws -> Contents {
        try store.read { tables in
            // The table also has replaced files, which no one can import again.
            let inUse = Set(LogState(try tables.changes()).inUse.map(\.hash))
            return Contents(
                decks: try sortedDecks(tables).map {
                    .init(deck: $0.name, cards: try tables.cards(in: $0.name).count)
                },
                notReady: try tables.packages().filter {
                    inUse.contains($0.hash) && !($0.isOnDevice && $0.hasCards)
                },
                groups: try DeckGroups(tables))
        }
    }

    /// Nothing if the deck is gone.
    @concurrent
    public func details(of deck: String) async throws -> Details? {
        try store.read { tables in
            let names = try tables.deckNames().filter { $0.value.contains(deck) }
            let packages = LogState(try tables.changes())
                .packages(withCards: try tables.packagesWithCards())
                .filter { names[$0.hash] != nil }.sorted { $0.stamp < $1.stamp }
            guard let latest = packages.last else { return nil }
            let cards = try tables.cards(in: deck)
            let group = try DeckGroups(tables).group(of: [deck])
            let inFiles = names.values.reduce(into: Set()) { $0.formUnion($1) }
            func sorted(_ names: Set<String>) -> [String] {
                names.subtracting([deck]).sorted { Deck.isOrdered($0, before: $1) }
            }
            return Details(
                deck: deck, cards: cards.count, started: cards.count { $0.schedule != nil },
                imported: latest.stamp.time, files: packages.map(\.file),
                alsoInFiles: sorted(inFiles),
                alsoDeleted: sorted(group.decks.subtracting(inFiles)), group: group)
        }
    }

    @concurrent
    public func noteTypes() async throws -> [WordFields] {
        try store.read { tables in
            var types: [Int64: WordFields] = [:]
            for (type, deck) in try tables.noteTypesInUse() {
                let earlier = types[type.id]
                var fields = earlier?.fields ?? []
                var seen = Set(fields)
                fields += type.fields.filter { seen.insert($0).inserted }
                types[type.id] = WordFields(
                    id: type.id, name: earlier?.name ?? type.name, deck: earlier?.deck ?? deck,
                    fields: fields)
            }
            return types.values.sorted { lhs, rhs in
                lhs.name == rhs.name ? lhs.id < rhs.id : lhs.name < rhs.name
            }
        }
    }

    private func sortedDecks(_ tables: any StoreTables) throws -> [Deck] {
        try tables.decks().sorted { Deck.isOrdered($0.name, before: $1.name) }
    }
}

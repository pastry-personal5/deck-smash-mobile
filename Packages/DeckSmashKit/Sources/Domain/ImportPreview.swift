/// What importing some deck files would do. Nothing is saved yet.
public struct ImportPreview: Sendable {
    public enum Status: Sendable {
        /// Needs an import entry.
        case new
        /// Imported before, but the file or its cards are gone from this device.
        case missing
        /// Imported before. Nothing would change.
        case imported
    }

    public struct File: Sendable {
        public let contents: PackageContents
        public let status: Status
        /// The present names of its decks, by the names in the file.
        public let deckNames: [String: String]
        /// What is unsupported in each card, by its place in `contents.cards`.
        public let features: [Int: Set<CardFeature>]

        public init(
            contents: PackageContents, status: Status, deckNames: [String: String],
            features: [Int: Set<CardFeature>] = [:]
        ) {
            self.contents = contents
            self.features = features
            self.status = status
            self.deckNames = deckNames
        }
    }

    /// Whether `new` is the existing deck `old` under another name.
    public struct Question: Hashable, Sendable {
        public let old: String
        public let new: String
    }

    public enum Answer: Sendable { case sameDeck, differentDeck }

    public enum Effect: Int, Sendable {
        case new
        /// Deleted earlier. Its grades are still there.
        case returning
        case update, restore, nothing
    }

    public struct Row: Hashable, Sendable {
        public let deck: String
        public let effect: Effect
        public let cards: Int
        /// Names this deck has in the files, if they are not its present one.
        public let otherNames: [String]
        public let hasProgress: Bool
        /// How many cards use each unsupported feature.
        public let features: [CardFeature: Int]
    }

    /// A deck in the files, with everything they hold of it.
    private struct FileDeck {
        var names: Set<String> = []
        var notes: Set<String> = []
        var cards: Set<CardID> = []
        var hasProgress = false
        var features: [CardFeature: Set<CardID>] = [:]
    }

    private struct Match {
        let question: Question
        let shared: Int
    }

    public var answers: [Question: Answer]
    private let fileDecks: [Status: [String: FileDeck]]
    private let existing: Set<String>
    /// Decks of the files that are not here, but have grades.
    private let returning: Set<String>
    /// The best match of each deck, as if every answer were Same Deck.
    private let matches: [Match]

    /// `existing` holds the notes of each deck, by `guid`. `graded` are all cards with a grade,
    /// also those of deleted decks.
    public init(
        _ files: [File], existing: [String: Set<String>], graded: Set<CardID> = [],
        answers: [Question: Answer] = [:]
    ) {
        self.answers = answers
        self.existing = Set(existing.keys)
        var fileDecks: [Status: [String: FileDeck]] = [:]
        for file in files {
            let guids = Dictionary(
                uniqueKeysWithValues: file.contents.notes.map { ($0.id, $0.guid) })
            let decks = Dictionary(grouping: file.contents.cards.enumerated(), by: \.element.deck)
            for (name, cards) in decks {
                let present = file.deckNames[name] ?? name
                var deck = fileDecks[file.status]?[present] ?? FileDeck()
                deck.names.insert(name)
                deck.hasProgress = deck.hasProgress || file.contents.hasProgress
                for (index, card) in cards {
                    guard let guid = guids[card.noteID] else { continue }
                    let id = CardID(deck: present, guid: guid, number: card.number)
                    deck.notes.insert(guid)
                    deck.cards.insert(id)
                    for feature in file.features[index] ?? [] {
                        deck.features[feature, default: []].insert(id)
                    }
                }
                fileDecks[file.status, default: [:]][present] = deck
            }
        }
        self.fileDecks = fileDecks
        returning = Set(
            (fileDecks[.new] ?? [:]).filter { name, deck in
                existing[name] == nil && !deck.cards.isDisjoint(with: graded)
            }.keys)
        matches = Self.matches(for: fileDecks[.new] ?? [:], existing: existing)
    }

    private static func matches(
        for decks: [String: FileDeck], existing: [String: Set<String>]
    ) -> [Match] {
        var candidates: [Match] = []
        // A name that already leads to a renamed deck needs no question.
        for (new, deck) in decks where deck.names.contains(new) {
            let shared = existing.mapValues { deck.notes.intersection($0).count }
                .filter { $0.value * 2 > deck.notes.count }
            guard shared[new] == nil else { continue }
            candidates += shared.map { Match(question: Question(old: $0, new: new), shared: $1) }
        }
        candidates.sort {
            ($1.shared, $0.question.new, $0.question.old)
                < ($0.shared, $1.question.new, $1.question.old)
        }
        while true {
            var old: Set<String> = []
            var new: Set<String> = []
            var best: [Match] = []
            for match in candidates
            where !old.contains(match.question.old) && !new.contains(match.question.new) {
                old.insert(match.question.old)
                new.insert(match.question.new)
                best.append(match)
            }
            // The files still use the old name, and no other deck takes it over.
            let impossible = Set(
                best.map(\.question).filter { decks[$0.old] != nil && !new.contains($0.old) })
            if impossible.isEmpty { return best }
            candidates.removeAll { impossible.contains($0.question) }
        }
    }

    /// Those that the answers so far leave possible.
    private var possible: [Match] {
        var matches = matches
        while true {
            let taken = Set(
                matches.filter { answers[$0.question] != .differentDeck }.map(\.question.new))
            let left = matches.filter { match in
                answers[match.question] == .differentDeck
                    || fileDecks[.new]?[match.question.old] == nil
                    || taken.contains(match.question.old)
            }
            if left.count == matches.count { return matches }
            matches = left
        }
    }

    /// Sorted by the name of the new deck.
    public var questions: [Question] {
        possible.map(\.question).sorted { Deck.isOrdered($0.new, before: $1.new) }
    }

    /// How many notes the new deck has, and how many of them the old one has too.
    public func notes(of question: Question) -> (shared: Int, total: Int) {
        (
            matches.first { $0.question == question }?.shared ?? 0,
            fileDecks[.new]?[question.new]?.notes.count ?? 0
        )
    }

    /// Whether the new deck was deleted earlier and gets its grades back.
    public func isReturning(_ question: Question) -> Bool { returning.contains(question.new) }

    /// The decks without a question, sorted by name.
    public var rows: [Row] {
        let asked = Set(possible.map(\.question.new))
        var rows: [Row] = []
        for (status, decks) in fileDecks {
            for (name, deck) in decks where status != .new || !asked.contains(name) {
                let effect: Effect =
                    switch status {
                    case .new:
                        existing.contains(name)
                            ? .update : returning.contains(name) ? .returning : .new
                    case .missing: .restore
                    case .imported: .nothing
                    }
                rows.append(
                    Row(
                        deck: name, effect: effect, cards: deck.cards.count,
                        otherNames: deck.names.subtracting([name]).sorted(),
                        hasProgress: deck.hasProgress && status != .imported,
                        features: status == .imported ? [:] : deck.features.mapValues(\.count)))
            }
        }
        return rows.sorted {
            $0.deck == $1.deck
                ? $0.effect.rawValue < $1.effect.rawValue
                : Deck.isOrdered($0.deck, before: $1.deck)
        }
    }

    /// Without what is already imported.
    public var totals: (decks: Int, cards: Int) {
        let decks = [Status.new, .missing].compactMap { fileDecks[$0] }
        let cards = decks.flatMap(\.values).reduce(into: Set()) { $0.formUnion($1.cards) }
        return (Set(decks.flatMap(\.keys)).count, cards.count)
    }

    public var hasChanges: Bool { fileDecks[.new] != nil || fileDecks[.missing] != nil }

    public var isAnswered: Bool { questions.allSatisfy { answers[$0] != nil } }

    /// New deck names by old ones, for the import entry.
    public var renames: [String: String] {
        possible.map(\.question).filter { answers[$0] == .sameDeck }
            .reduce(into: [:]) { $0[$1.old] = $1.new }
    }
}

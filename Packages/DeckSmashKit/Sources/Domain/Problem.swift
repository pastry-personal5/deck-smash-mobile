/// One reason why cards are not shown or heard as their author meant them, over all decks.
public struct Problem: Equatable, Sendable {
    /// In the order they are listed.
    public enum Kind: Hashable, Sendable {
        /// The deck's file is not on this device, so none of its media are.
        case missingFile
        case unplayableClips, missingClips, missingImages
        /// Cards may not contact the internet.
        case webImages
        case feature(CardFeature)
    }

    public let kind: Kind
    /// What it is about, each once and sorted. Empty for a feature.
    public let files: [String]
    /// In the order of Home. Empty if a missing file hides its cards too.
    public let decks: [String]
    public let cards: Int
}

/// Collects problems, so that each reason is listed once.
public struct ProblemList {
    private struct Entry {
        var files: Set<String> = []
        var cards: Set<CardID> = []
    }

    private var entries: [Problem.Kind: Entry] = [:]

    public init() {}

    public mutating func add(_ kind: Problem.Kind, file: String? = nil, card: CardID?) {
        var entry = entries[kind] ?? Entry()
        if let card { entry.cards.insert(card) }
        if let file { entry.files.insert(file) }
        entries[kind] = entry
    }

    public var problems: [Problem] {
        let kinds: [Problem.Kind] =
            [.missingFile, .unplayableClips, .missingClips, .missingImages, .webImages]
            + CardFeature.allCases.map(Problem.Kind.feature)
        return kinds.compactMap { kind in
            entries[kind].map { entry in
                Problem(
                    kind: kind, files: entry.files.sorted(),
                    decks: Set(entry.cards.map(\.deck)).sorted(by: Deck.isOrdered),
                    cards: entry.cards.count)
            }
        }
    }
}

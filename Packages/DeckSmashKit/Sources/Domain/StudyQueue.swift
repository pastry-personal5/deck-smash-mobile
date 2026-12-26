/// How many cards a deck would give today.
public struct StudyNumbers: Hashable, Sendable {
    public let new, learning, due: Int

    public init(new: Int, learning: Int, due: Int) {
        self.new = new
        self.learning = learning
        self.due = due
    }
}

/// What was studied today in all decks.
public struct StudiedToday: Equatable, Sendable {
    /// How many cards were graded for the first time, by deck.
    public var started: [String: Int]
    /// The sibling keys of all graded cards.
    public var siblings: Set<String>

    public init(started: [String: Int], siblings: Set<String>) {
        self.started = started
        self.siblings = siblings
    }

    /// How many of them count for the daily limit of this deck.
    func started(for deck: String, _ limit: NewCardsLimit) -> Int {
        switch limit {
        case .perDeck: started[deck, default: 0]
        case .allDecks: started.values.reduce(0, +)
        }
    }
}

/// Today's cards of one deck. The numbers and the next card come from the same lists, so they
/// always match.
public struct StudyQueue: Sendable {
    /// How early a learning card may come, as in Anki. No step is longer than 15 minutes.
    private static let learnAhead: Int64 = 20 * 60_000

    /// Nothing if the deck is done for today.
    public let next: DeckCard?
    public let numbers: StudyNumbers

    /// `cards` are all cards of one or more decks, in deck order.
    public init(_ cards: [DeckCard], at now: Moment, settings: Settings, studied: StudiedToday) {
        let today = StudyDay(now)
        var learning: [(card: DeckCard, until: Int64)] = []
        var due: [(card: DeckCard, day: StudyDay)] = []
        var new: [DeckCard] = []
        for card in cards {
            switch card.schedule?.state {
            case .learning(let until):
                if until <= now.time + Self.learnAhead { learning.append((card, until)) }
            case .review(let day): if day <= today { due.append((card, day)) }
            case nil: new.append(card)
            }
        }
        // Sorting keeps the deck order of equal cards.
        learning.sort { $0.until < $1.until }
        due.sort { $0.day < $1.day }

        // A started card must be finished, so learning cards block others but are never blocked.
        var blocked = studied.siblings.union(learning.map(\.card.sibling))
        due = due.filter { blocked.insert($0.card.sibling).inserted }
        var counted = studied
        new = new.filter { card in
            let deck = card.id.deck
            guard counted.started(for: deck, settings.newCardsLimit) < settings.newCardsPerDay,
                blocked.insert(card.sibling).inserted
            else { return false }
            counted.started[deck, default: 0] += 1
            return true
        }

        numbers = StudyNumbers(new: new.count, learning: learning.count, due: due.count)
        let first = learning.first
        let isWaiting = first.map { $0.until > now.time } ?? true
        next = (isWaiting ? due.first?.card ?? new.first : nil) ?? first?.card
    }
}

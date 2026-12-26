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
    /// How many cards were graded for the first time.
    public var started: Int
    /// The sibling keys of all graded cards.
    public var siblings: Set<String>

    public init(started: Int, siblings: Set<String>) {
        self.started = started
        self.siblings = siblings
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

    /// `cards` are all cards of the deck, in deck order.
    public init(_ cards: [DeckCard], at now: Moment, newPerDay: Int, studied: StudiedToday) {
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
        var left = max(0, newPerDay - studied.started)
        new = new.filter { card in
            guard left > 0, blocked.insert(card.sibling).inserted else { return false }
            left -= 1
            return true
        }

        numbers = StudyNumbers(new: new.count, learning: learning.count, due: due.count)
        let first = learning.first
        let isWaiting = first.map { $0.until > now.time } ?? true
        next = (isWaiting ? due.first?.card ?? new.first : nil) ?? first?.card
    }
}

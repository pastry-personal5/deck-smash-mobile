import Domain
import Testing

@Suite struct StudyQueueTests {
    private let minute: Int64 = 60_000
    /// Noon in Seoul.
    private let now = Moment(time: 1_798_254_000_000, offset: 540)
    private var today: StudyDay { StudyDay(now) }

    private func card(
        _ name: String, _ state: Schedule.State? = nil, sibling: String? = nil, deck: String = "A"
    ) -> DeckCard {
        DeckCard(
            id: CardID(deck: deck, guid: name, number: 0), package: "p", noteID: 0,
            sibling: sibling ?? name,
            schedule: state.map {
                Schedule(
                    state: $0, started: today.advanced(by: -9), studied: today.advanced(by: -9))
            })
    }

    private func learning(_ name: String, in minutes: Int64, sibling: String? = nil) -> DeckCard {
        card(name, .learning(until: now.time + minutes * minute), sibling: sibling)
    }

    private func due(_ name: String, in days: Int, sibling: String? = nil) -> DeckCard {
        card(name, .review(due: today.advanced(by: days)), sibling: sibling)
    }

    private func queue(
        _ cards: [DeckCard], newPerDay: Int = 20, limit: NewCardsLimit = .perDeck,
        started: [String: Int] = [:], siblings: Set<String> = []
    ) -> StudyQueue {
        StudyQueue(
            cards, at: now,
            settings: Settings().applying(.newCardsPerDay(newPerDay))
                .applying(.newCardsLimit(limit)),
            studied: StudiedToday(started: started, siblings: siblings))
    }

    @Test func order() {
        var cards = [
            card("new 1"), learning("soon", in: 5), due("today", in: 0), card("new 2"),
            due("late 1", in: -3), learning("now 1", in: 0), due("late 2", in: -3),
            learning("now 2", in: 0), learning("first", in: -1), due("tomorrow", in: 1),
        ]
        var names: [String] = []
        while let next = queue(cards).next {
            names.append(next.id.guid)
            cards.removeAll { $0 == next }
        }
        #expect(
            names == [
                "first", "now 1", "now 2", "late 1", "late 2", "today", "new 1", "new 2", "soon",
            ])
    }

    @Test func numbers() {
        let queue = queue([
            card("a"), card("b"), learning("c", in: 1), due("d", in: 0), due("e", in: -1),
            due("f", in: 0), due("g", in: 1),
        ])
        #expect(queue.numbers == StudyNumbers(new: 2, learning: 1, due: 3))
    }

    @Test func dailyLimit() {
        let cards = (1...30).map { card("\($0)") }
        #expect(queue(cards).numbers.new == 20)
        #expect(queue(cards, started: ["A": 15]).numbers.new == 5)
        #expect(queue(cards, started: ["A": 20]).next == nil)
        // Lowered after studying.
        #expect(queue(cards, newPerDay: 5, started: ["A": 20]).numbers.new == 0)
        #expect(queue(cards, newPerDay: 0).next == nil)
        #expect(queue([due("a", in: 0)], newPerDay: 0, started: ["A": 9]).numbers.due == 1)
    }

    @Test func whatTheLimitCounts() {
        let one = (1...30).map { card("\($0)") }
        let both = one + (31...60).map { card("\($0)", deck: "B") }
        // A used-up deck beside a fresh one.
        let started = ["A": 20, "gone": 5]
        #expect(queue(both, started: started).numbers.new == 20)
        #expect(queue(both, started: started).next?.id.deck == "B")
        #expect(queue(both, limit: .allDecks, started: started).next == nil)
        #expect(queue(both, started: ["A": 5]).numbers.new == 35)
        #expect(queue(both, limit: .allDecks, started: ["A": 5]).numbers.new == 15)
        #expect(queue(one, limit: .allDecks, started: ["B": 5]).numbers.new == 15)
        #expect(queue(both, newPerDay: 0).next == nil)
        // A pair counts for the deck that comes first.
        let pair = [card("a", sibling: "x"), card("b", sibling: "x", deck: "B")]
        #expect(queue(pair + [card("c", deck: "B")], newPerDay: 1).numbers.new == 2)
    }

    @Test func siblings() {
        let studied = queue(
            [card("a", sibling: "x"), due("b", in: 0, sibling: "x"), card("c")], siblings: ["x"])
        #expect(studied.numbers == StudyNumbers(new: 1, learning: 0, due: 0))

        // Both in this deck. The one that comes first stays.
        let both = queue([card("a", sibling: "x"), due("b", in: 0, sibling: "x")])
        #expect(both.numbers == StudyNumbers(new: 0, learning: 0, due: 1))
        // The limit skips a blocked card.
        let limited = queue(
            [card("a", sibling: "x"), card("b", sibling: "x"), card("c"), card("d")], newPerDay: 2)
        #expect(limited.numbers.new == 2)

        // A learning card blocks others, but is never blocked.
        let learning = queue(
            [learning("a", in: 5, sibling: "x"), due("b", in: 0, sibling: "x")], siblings: ["x"])
        #expect(learning.numbers == StudyNumbers(new: 0, learning: 1, due: 0))
        #expect(learning.next?.id.guid == "a")
    }

    @Test func twentyMinutesAhead() {
        #expect(queue([learning("a", in: 20)]).next != nil)
        // Only a wrong clock does this.
        #expect(queue([learning("a", in: 21)]).next == nil)
        #expect(queue([learning("a", in: 21)]).numbers.learning == 0)
    }

    /// Goes through a deck of random cards to its end, with random grades.
    @Test(arguments: 0..<50)
    func numbersMatchTheCards(seed: UInt64) {
        var random = SeededRandom(state: seed)
        var time = now.time
        var studied = StudiedToday(started: [:], siblings: [])
        var cards = (0..<40).map { index in
            let sibling = "\(Int.random(in: 0..<30, using: &random))"
            return switch Int.random(in: 0..<4, using: &random) {
            case 0: learning("\(index)", in: .random(in: -5...15, using: &random), sibling: sibling)
            case 1: due("\(index)", in: .random(in: -3...2, using: &random), sibling: sibling)
            default: card("\(index)", sibling: sibling)
            }
        }
        let onlyEasy = seed.isMultiple(of: 2)
        let settings = Settings().applying(.newCardsPerDay(8))
        var steps = 0
        while steps < 1_000 {
            let moment = Moment(time: time, offset: now.offset)
            let queue = StudyQueue(cards, at: moment, settings: settings, studied: studied)
            let numbers = queue.numbers
            let sum = numbers.new + numbers.learning + numbers.due
            guard let next = queue.next else {
                #expect(sum == 0)
                break
            }
            switch next.schedule?.state {
            case .learning: #expect(numbers.learning > 0)
            case .review: #expect(numbers.due > 0)
            case nil: #expect(numbers.new > 0)
            }

            time += 1_000
            let isEasy = onlyEasy || Bool.random(using: &random)
            let state: Schedule.State =
                isEasy ? .review(due: today.advanced(by: 1)) : .learning(until: time + 10 * minute)
            if next.schedule == nil { studied.started["A", default: 0] += 1 }
            studied.siblings.insert(next.sibling)
            cards[cards.firstIndex(of: next)!].schedule = Schedule(
                state: state, started: next.schedule?.started ?? today, studied: today)
            let after = StudyQueue(
                cards, at: Moment(time: time, offset: now.offset), settings: settings,
                studied: studied
            ).numbers
            #expect(after.new + after.learning + after.due == (isEasy ? sum - 1 : sum))
            steps += 1
        }
        #expect(steps > 0 && steps < 1_000)
    }
}

/// SplitMix64. Repeats the same numbers for the same seed, so that a failure can be repeated.
struct SeededRandom: RandomNumberGenerator {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}

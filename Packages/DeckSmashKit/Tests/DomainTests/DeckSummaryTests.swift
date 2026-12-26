import Domain
import Testing

@Suite struct DeckSummaryTests {
    /// Noon in Seoul.
    private let now = Moment(time: 1_798_254_000_000, offset: 540)
    private var today: StudyDay { StudyDay(now) }
    private let nobody = StudiedToday(started: [:], siblings: [])

    private func card(
        _ name: String, due days: Int? = nil, studied: Int = -9, sibling: String? = nil
    ) -> DeckCard {
        DeckCard(
            id: CardID(deck: "A", guid: name, number: 0), package: "p", noteID: 0,
            sibling: sibling ?? name,
            schedule: days.map {
                Schedule(
                    state: .review(due: today.advanced(by: $0)), started: today.advanced(by: -9),
                    studied: today.advanced(by: studied))
            })
    }

    private func summary(
        _ cards: [DeckCard], newPerDay: Int = 20, limit: NewCardsLimit = .perDeck,
        today: StudiedToday? = nil, tomorrow: StudiedToday? = nil
    ) -> DeckSummary {
        DeckSummary(
            cards, at: now,
            settings: Settings().applying(.newCardsPerDay(newPerDay))
                .applying(.newCardsLimit(limit)),
            studiedToday: today ?? nobody,
            studiedTomorrow: tomorrow ?? nobody)
    }

    @Test func tomorrow() {
        let both = summary([card("a", due: 1), card("b", due: 1), card("c")])
        #expect(both.nextCards == .tomorrow(due: 2, new: 1))
        let due = summary([card("a", due: 1), card("b", due: 2)])
        #expect(due.nextCards == .tomorrow(due: 1, new: 0))
        let new = summary([card("a"), card("b")], newPerDay: 1)
        #expect(new.nextCards == .tomorrow(due: 0, new: 1))
    }

    @Test func later() {
        let due = summary([card("a", due: 9), card("b", due: 7)])
        #expect(due.nextCards == .later(today.advanced(by: 7)))
        #expect(summary([card("a")], newPerDay: 0).nextCards == nil)
        #expect(summary([]).nextCards == nil)
    }

    @Test func siblingsWaitAnotherDay() {
        // Held back today, so both directions wait for tomorrow, which takes only one of them.
        let pair = [card("a", due: 0, sibling: "word"), card("b", due: 0, sibling: "word")]
        let held = StudiedToday(started: [:], siblings: ["word"])
        let waiting = summary(pair, today: held)
        #expect(waiting.numbers == StudyNumbers(new: 0, learning: 0, due: 0))
        #expect(waiting.nextCards == .tomorrow(due: 1, new: 0))
        // Studied before a flight west, on what is tomorrow here.
        let flown = summary(pair, today: held, tomorrow: held)
        #expect(flown.nextCards == .later(today.advanced(by: 2)))
    }

    @Test func newCards() {
        let used = StudiedToday(started: ["A": 20], siblings: [])
        #expect(summary([card("a")], today: used).newCards == .usedUp(20))
        #expect(summary([card("a")]).newCards == .available)
        #expect(summary([card("a")], newPerDay: 0).newCards == .off)
        let other = StudiedToday(started: ["B": 20], siblings: [])
        #expect(summary([card("a")], today: other).newCards == .available)
        #expect(summary([card("a")], limit: .allDecks, today: other).newCards == .usedUp(20))
        // Without new cards, the limit does not matter.
        #expect(summary([card("a", due: 3)], newPerDay: 0, today: used).newCards == .available)
    }

    @Test func cardsStudiedToday() {
        let cards = [
            card("a", due: 5, studied: 0), card("b", due: 5, studied: 1),
            card("c", due: 5, studied: -1), card("d", due: 5, studied: 2), card("e"),
        ]
        #expect(summary(cards).studied == 2)
    }

    /// A wrong clock can leave a card in a step that ends much later.
    @Test func learningFarAway() {
        let until = now.time + 5 * 86_400_000
        let card = DeckCard(
            id: CardID(deck: "A", guid: "a", number: 0), package: "p", noteID: 0, sibling: "a",
            schedule: Schedule(state: .learning(until: until), started: today, studied: today))
        #expect(summary([card]).nextCards == .later(today.advanced(by: 5)))
    }
}

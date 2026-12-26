import Domain
import Testing

@Suite struct DeckOrderTests {
    @Test func sortsByNumbersThenByName() {
        let sorted = [
            "Animals", "Zebras", "unit 2", "book-unit11-a", "book-unit11-b", "unit-011-c",
            "unit11 part 2", "unit-31", "unit 99999999999999999999999",
            "unit 100000000000000000000000",
        ]
        #expect(sorted.shuffled().sorted { Deck.isOrdered($0, before: $1) } == sorted)
    }
}

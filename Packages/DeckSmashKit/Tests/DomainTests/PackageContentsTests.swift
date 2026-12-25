import Domain
import Testing

@Suite struct PackageContentsTests {
    @Test func cardOrderMatters() {
        let cards = [0, 1].map { Card(deck: "A", noteID: 1, number: $0) }
        func contents(_ cards: [Card]) -> PackageContents {
            PackageContents(decks: [], noteTypes: [], notes: [], cards: cards, hasProgress: false)
        }
        #expect(contents(cards) != contents(cards.reversed()))
    }
}

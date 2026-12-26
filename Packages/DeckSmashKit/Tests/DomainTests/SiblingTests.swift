import Domain
import Testing

@Suite struct SiblingTests {
    private func key(_ deck: String, _ field: String = "lantern", guid: String = "g") -> String {
        Sibling(deck: deck).key(guid: guid, firstField: field)
    }

    @Test func bothDirectionsOfAWord() {
        let key = key("book-unit11-english-to-korean", guid: "1")
        #expect(key == self.key("book-unit11-korean-to-english", guid: "2"))
        #expect(key != self.key("book-unit11-korean-to-english", "door"))
        // A repeated word has its own progress in each unit.
        #expect(key != self.key("book-unit12-korean-to-english"))
        #expect(self.key("korean-to-english") == self.key("english-to-korean"))
        #expect(self.key("Korean-to-English (new)") == self.key("English-to-Korean (new)"))
    }

    @Test func onlyTheLastDirectionCounts() {
        #expect(
            key("how-to-talk-english-to-korean") == key("how-to-talk-korean-to-english"))
        #expect(key("how-to-talk-english-to-korean") != key("talk-to-how-english-to-korean"))
    }

    @Test func otherwiseTheNote() {
        #expect(key("Words", guid: "1") == key("More words", "door", guid: "1"))
        #expect(key("Words", guid: "1") != key("Words", guid: "2"))
        #expect(key("english-to-korean", "", guid: "1") == "1")
        #expect(key("unit-1-to-2", guid: "1") == "1")
    }
}

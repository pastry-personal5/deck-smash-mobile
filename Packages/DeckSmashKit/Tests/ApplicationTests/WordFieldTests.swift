import Application
import Domain
import Testing

@Suite struct WordFieldTests {
    private let library: TestLibrary

    init() throws { library = try TestLibrary() }

    @Test func listsOnlyNoteTypesUsedByCurrentCards() async throws {
        let files = [
            try await library.deckFile(
                [Word(guid: "a")], noteType: 9, typeName: "Replaced"),
            try await library.deckFile(
                [Word(guid: "a", modified: 2, text: "front\u{1F}back")],
                typeName: "Older name", fields: ["Front", "Back"]),
            try await library.deckFile(
                [Word(guid: "b", text: "word\u{1F}definition", deck: "B")],
                typeName: "Vocabulary", fields: ["Word", "Back"]),
            try await library.deckFile(
                [Word(guid: "c", deck: "C")], noteType: 2, typeName: "Vocabulary"),
            try await library.deckFile(
                [Word(guid: "d", deck: "D")], noteType: 3, typeName: "Basic"),
        ]
        let journal = try await library.openJournal()
        for (index, file) in files.enumerated() {
            try await journal.record([file.imported()], files: [file], at: moment(Int64(index)))
        }
        let types = try await BrowseLibrary(store: library.store).noteTypes()
        #expect(types.map(\.id) == [3, 1, 2])
        #expect(types.map(\.name) == ["Basic", "Vocabulary", "Vocabulary"])
        #expect(types.map(\.deck) == ["D", "B", "C"])
        #expect(types.map(\.fields) == [["W"], ["Word", "Back", "Front"], ["W"]])
    }

    @Test func readsAChangedFieldOnAnOpenCard() async throws {
        let file = try await library.deckFile(
            [Word(guid: "a", text: "first\u{1F}second")], fields: ["Front", "Back"])
        let journal = try await library.openJournal()
        try await journal.record([file.imported()], files: [file], at: moment(0))
        let session = StudySession(
            deck: "A", store: library.store, library: library.packages, journal: journal)
        let card = try #require(try await session.next(at: moment(1)))
        let change = ChangeSetting(store: library.store, journal: journal)
        #expect(card.word(fields: try await change.settings().wordFields) == "first")
        try await change.change(.wordField(noteType: 1, "Back"), at: moment(2))
        #expect(card.word(fields: try await change.settings().wordFields) == "second")
    }
}

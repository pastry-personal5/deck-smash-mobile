import Application
import Domain
import Foundation
import Testing

@testable import Infrastructure

@Suite struct ImportDeckTests {
    private let library: TestLibrary

    init() throws { library = try TestLibrary() }

    private func open() async throws -> (ImportDeck, Journal) {
        let journal = try await library.openJournal()
        return (
            ImportDeck(store: library.store, library: library.packages, journal: journal), journal
        )
    }

    private func chosen(
        _ words: [Word], name: String = "f.apkg"
    ) async throws -> ImportDeck.ChosenFile {
        .init(name: name, file: try await library.deckFile(words))
    }

    private func entries() throws -> [LogEntry] {
        try library.store.read { try $0.changes() }.sorted { $0.stamp < $1.stamp }
    }

    @Test func previewSavesNothing() async throws {
        let (importDeck, _) = try await open()
        let file = try await chosen([Word(guid: "a")])
        let preview = try await importDeck.preview([file])
        #expect(preview.rows.map(\.effect) == [.new])
        #expect(preview.rows.map(\.cards) == [2])
        #expect(try entries().isEmpty)
        #expect(try library.packages.kept().isEmpty)
    }

    @Test func savesAllFilesUnderTheirNames() async throws {
        let (importDeck, _) = try await open()
        let files = [
            try await chosen([Word(guid: "a", deck: "unit-31")], name: "31.apkg"),
            try await chosen([Word(guid: "b", deck: "unit11")], name: "11.apkg"),
        ]
        try await importDeck.save(files, renames: [:], at: moment(5))
        #expect(try library.snapshot().packages.map(\.file) == ["31.apkg", "11.apkg"])
        let decks = try await BrowseLibrary(store: library.store).decks(at: moment(5))
        #expect(decks.map(\.deck.name) == ["unit11", "unit-31"])

        // Again, nothing is left to do.
        #expect(try await !importDeck.preview(files).hasChanges)
        try await importDeck.save(files, renames: [:], at: moment(6))
        #expect(try entries().count == 2)
    }

    @Test func renamedDeckMovesAndItsFileIsReplaced() async throws {
        let (importDeck, journal) = try await open()
        let old = try await chosen([Word(guid: "a"), Word(guid: "b")])
        try await importDeck.save([old], renames: [:], at: moment(1))
        let card = CardID(deck: "A", guid: "a", number: 0)
        try await journal.record([.review(card, .easy)], at: moment(2))

        let new = try await chosen(["a", "b", "c"].map { Word(guid: $0, modified: 2, deck: "B") })
        var preview = try await importDeck.preview([new])
        #expect(preview.questions.map(\.old) == ["A"])
        preview.answers[preview.questions[0]] = .sameDeck
        try await importDeck.save([new], renames: preview.renames, at: moment(3))

        let now = try library.snapshot()
        #expect(now.decks.map(\.name) == ["B"])
        #expect(now.cards.count == 6)
        #expect(now.reviews[0].map(\.grade) == [.easy])
        #expect(try library.packages.kept() == [new.file.hash])

        // The old file under its old name goes to the renamed deck.
        let again = try await importDeck.preview([old])
        #expect(again.rows.map(\.deck) == ["B"])
        #expect(again.rows.map(\.otherNames) == [["A"]])
    }

    @Test func missingFileIsRestoredWithoutANewEntry() async throws {
        let (importDeck, _) = try await open()
        let file = try await chosen([Word(guid: "a")])
        try await importDeck.save([file], renames: [:], at: moment(1))
        try library.packages.delete(file.file.hash)

        let (restored, _) = try await open()
        #expect(try await restored.preview([file]).rows.map(\.effect) == [.restore])
        try await restored.save([file], renames: [:], at: moment(2))
        #expect(try library.snapshot().packages.map(\.isOnDevice) == [true])
        #expect(try entries().count == 1)
    }

    // MARK: Replaced files

    private func hashesAfterImporting(_ imports: [[Word]]) async throws -> [String] {
        let (importDeck, _) = try await open()
        var names: [String: String] = [:]
        for (index, words) in imports.enumerated() {
            let file = try await chosen(words)
            names[file.file.hash] = "\(index)"
            try await importDeck.save([file], renames: [:], at: moment(Int64(index)))
        }
        let kept = try library.snapshot().packages.compactMap { names[$0.hash] }
        #expect(try library.packages.kept().count == kept.count)
        return kept
    }

    @Test func fileIsReplacedOnlyIfEveryNoteIs() async throws {
        let both = [Word(guid: "a", text: "1"), Word(guid: "b", text: "1")]
        let same = [Word(guid: "a", text: "2"), Word(guid: "b", text: "2")]
        #expect(try await hashesAfterImporting([both, same]) == ["1"])
    }

    @Test func fileWithADroppedNoteStays() async throws {
        #expect(
            try await hashesAfterImporting([
                [Word(guid: "a", text: "1"), Word(guid: "b", text: "1")],
                [Word(guid: "a", modified: 2, text: "2")],
            ]) == ["0", "1"])
    }

    @Test func fileWithANewerNoteStays() async throws {
        #expect(
            try await hashesAfterImporting([[Word(guid: "a", modified: 2)], [Word(guid: "a")]])
                == ["0", "1"])
    }

    /// Some deck makers give a word the same guid in every unit.
    @Test func sameWordInAnotherDeckReplacesNothing() async throws {
        #expect(
            try await hashesAfterImporting([[Word(guid: "a")], [Word(guid: "a", deck: "B")]])
                == ["0", "1"])
    }

    @Test func severalFilesTogetherReplaceOne() async throws {
        let (importDeck, _) = try await open()
        let old = try await chosen([Word(guid: "a"), Word(guid: "b", deck: "B")])
        let new = [
            try await chosen([Word(guid: "a", modified: 2)]),
            try await chosen([Word(guid: "b", modified: 2, deck: "B")]),
            try await chosen([Word(guid: "c", deck: "C")]),
        ]
        try await importDeck.save([old], renames: [:], at: moment(1))
        try await importDeck.save(new, renames: [:], at: moment(2))
        // It waits only for the files that hold its notes.
        #expect(
            try entries().last?.event
                == .removePackage(
                    hash: old.file.hash, replacedBy: new.prefix(2).map(\.file.hash).sorted()))
        #expect(try library.packages.kept() == Set(new.map(\.file.hash)))
    }

    @Test func failedSaveChangesNothing() async throws {
        let (importDeck, _) = try await open()
        let old = try await chosen([Word(guid: "a")])
        try await importDeck.save([old], renames: [:], at: moment(1))
        let before = try library.snapshot()
        try await library.store.queue.write {
            try $0.execute(
                sql: """
                    CREATE TRIGGER fail BEFORE INSERT ON card
                    BEGIN SELECT RAISE(ABORT, 'test'); END
                    """)
        }
        let new = try await chosen([Word(guid: "a", modified: 2)])
        await #expect(throws: StoreError.self) {
            try await importDeck.save([new], renames: [:], at: moment(2))
        }
        #expect(try library.snapshot() == before)
        #expect(try entries().count == 1)
    }

    @Test func previewNamesUnsupportedFeatures() async throws {
        let (importDeck, _) = try await open()
        let words = [Word(guid: "a", text: "\\(x\\)"), Word(guid: "b"), Word(guid: "c", deck: "B")]
        let front = "{{W}}{{type:W}}"
        let file = ImportDeck.ChosenFile(
            name: "f.apkg", file: try await library.deckFile(words, front: front))
        let rows = try await importDeck.preview([file]).rows
        #expect(rows.map(\.features) == [[.typedAnswer: 2, .maths: 1], [.typedAnswer: 1]])
    }
}

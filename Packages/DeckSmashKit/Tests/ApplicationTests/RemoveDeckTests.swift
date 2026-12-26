import Application
import Domain
import Foundation
import GRDB
import Testing

@testable import Infrastructure

@Suite struct RemoveDeckTests {
    private let library: TestLibrary

    init() throws { library = try TestLibrary() }

    private var browse: BrowseLibrary { BrowseLibrary(store: library.store) }

    private func group(
        _ decks: Set<String>, files: Set<String> = []
    ) async throws -> DeckGroups.Group {
        try await browse.contents().groups.group(of: decks, files: files)
    }

    private func save(_ files: [DeckFile], in journal: Journal) async throws {
        for (index, file) in files.enumerated() {
            try await journal.record([file.imported()], files: [file], at: moment(Int64(index)))
        }
    }

    private func removals() throws -> Int {
        try library.store.read { try $0.changes() }.count {
            if case .removePackage = $0.event { true } else { false }
        }
    }

    @Test func deletesEveryFileAndKeepsProgress() async throws {
        let journal = try await library.openJournal()
        let one = try await library.deckFile([Word(guid: "a"), Word(guid: "b", deck: "B")])
        // Every note of this deck comes from the other file, because it is newer there.
        let two = try await library.deckFile([
            Word(guid: "b", modified: 0, deck: "B"), Word(guid: "c", modified: 0, deck: "C"),
        ])
        let other = try await library.deckFile([Word(guid: "d", deck: "D")])
        try await save([two, one, other], in: journal)
        try await journal.record([review("a", .easy)], at: moment(10))
        let group = try await group(["A"])
        #expect(group.decks == ["A", "B", "C"] && group.files == [one.hash, two.hash])
        #expect(try await RemoveDeck(journal: journal).remove(group, at: moment(20)) == nil)
        #expect(try library.snapshot().decks.map(\.name) == ["D"])
        #expect(try library.packages.kept() == [other.hash])
        #expect(try removals() == 2)
        // Another device was faster. Nothing is left to delete.
        #expect(try await RemoveDeck(journal: journal).remove(group, at: moment(21)) == nil)
        #expect(try removals() == 2)

        let importDeck = ImportDeck(
            store: library.store, library: library.packages, journal: journal)
        let chosen = ImportDeck.ChosenFile(name: "one.apkg", file: one)
        let rows = try await importDeck.preview([chosen]).rows
        #expect(rows.map(\.effect) == [.returning, .new])
        try await importDeck.save([chosen], renames: [:], at: moment(30))
        #expect(try library.snapshot().reviews.joined().count == 1)
        #expect(try await browse.details(of: "A")?.started == 1)
    }

    @Test func asksAgainIfTheGroupHasGrown() async throws {
        let journal = try await library.openJournal()
        let first = try await library.deckFile([Word(guid: "a")])
        let link = try await library.deckFile([Word(guid: "x"), Word(guid: "b", deck: "B")])
        try await save([first], in: journal)
        let seen = try await group(["A"])
        try await journal.record([link.imported()], files: [link], at: moment(5))
        let grown = try #require(
            try await RemoveDeck(journal: journal).remove(seen, at: moment(6)))
        #expect(grown.decks == ["A", "B"])
        #expect(try removals() == 0 && library.snapshot().decks.count == 2)
        #expect(try await RemoveDeck(journal: journal).remove(grown, at: moment(7)) == nil)
        #expect(try library.snapshot().decks.isEmpty)
    }

    @Test func aFileWithoutCards() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([Word(guid: "a")])
        try await journal.record([file.imported()], at: moment(1))
        #expect(try await browse.contents().notReady.map(\.hash) == [file.hash])
        let group = try await group([], files: [file.hash])
        #expect(group.decks.isEmpty && group.files == [file.hash] && !group.hasAwaitedFile)
        #expect(try await RemoveDeck(journal: journal).remove(group, at: moment(2)) == nil)
        #expect(try await browse.contents().notReady.isEmpty)
    }

    /// Deletes the deck, or only the file in Files not ready. The new file arrives afterwards.
    @Test(arguments: [true, false]) func aDeckThatWaitsForItsReplacement(
        startsAtDeck: Bool
    ) async throws {
        let old = try await library.deckFile([Word(guid: "a", text: "old")])
        let new = try await library.deckFile([
            Word(guid: "a", modified: 2, text: "new"), Word(guid: "z", deck: "Z"),
        ])
        let journal = try await library.openJournal()
        try await journal.record([old.imported()], files: [old], at: moment(1))
        try await journal.record(
            [new.imported(), .removePackage(hash: old.hash, replacedBy: [new.hash])],
            at: moment(2))
        let contents = try await browse.contents()
        #expect(contents.decks.map(\.deck) == ["A"])
        #expect(contents.notReady.map(\.hash) == [new.hash])

        let group = try await startsAtDeck ? group(["A"]) : group([], files: [new.hash])
        #expect(group.decks == ["A"] && group.files == [old.hash, new.hash])
        #expect(group.hasAwaitedFile)
        #expect(try await RemoveDeck(journal: journal).remove(group, at: moment(3)) == nil)
        try await journal.receive(new)
        #expect(try library.snapshot().decks.isEmpty)
        #expect(try library.packages.kept().isEmpty)
    }

    @Test func nothingIsDeletedIfSavingFails() async throws {
        let journal = try await library.openJournal()
        let files = [
            try await library.deckFile([Word(guid: "a")]),
            try await library.deckFile([Word(guid: "b", deck: "B")]),
        ]
        try await save(files, in: journal)
        let group = try await group(["A", "B"])
        // The second entry is refused.
        let last = try #require(files.map(\.hash).max())
        try await library.store.queue.write { database in
            try database.execute(
                sql: """
                    CREATE TRIGGER fail BEFORE INSERT ON log WHEN instr(NEW.line, '\(last)')
                    BEGIN SELECT RAISE(ABORT, 'no'); END
                    """)
        }
        await #expect(throws: StoreError.self) {
            try await RemoveDeck(journal: journal).remove(group, at: moment(9))
        }
        #expect(try removals() == 0 && library.snapshot().decks.count == 2)
        #expect(try library.packages.kept().count == 2)
    }
}

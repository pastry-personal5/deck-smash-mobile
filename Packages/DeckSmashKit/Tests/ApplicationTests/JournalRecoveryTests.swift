import Application
import Domain
import Foundation
import GRDB
import Testing

@testable import Infrastructure

/// Failed writes, restored backups and app updates.
@Suite struct JournalRecoveryTests {
    private let library: TestLibrary

    init() throws { library = try TestLibrary() }

    @Test func failedWriteChangesNothing() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([Word(guid: "a")])
        try await library.store.queue.write {
            try $0.execute(
                sql: """
                    CREATE TRIGGER fail BEFORE INSERT ON card
                    BEGIN SELECT RAISE(ABORT, 'test'); END
                    """)
        }
        await #expect(throws: StoreError.self) {
            try await journal.record([file.imported()], files: [file], at: moment(1))
        }
        #expect(try library.store.read { try $0.changes() }.isEmpty)
        #expect(try library.store.read { try $0.packagesWithCards() }.isEmpty)

        // The file was saved first. The next start deletes it.
        #expect(try library.packages.kept() == [file.hash])
        _ = try await library.openJournal()
        #expect(try library.packages.kept().isEmpty)
    }

    /// The backup holds the database, but no deck files.
    @Test func restoredBackupKeepsCardsAndMarksFilesAsWaiting() async throws {
        let journal = try await library.openJournal()
        let first = try await library.deckFile([Word(guid: "a")])
        let second = try await library.deckFile([Word(guid: "b", deck: "B")])
        let card = CardID(deck: "A", guid: "a", number: 0)
        try await journal.record(
            [first.imported(), second.imported()], files: [first, second], at: moment(1))
        try await journal.record([.review(card, .hard)], at: moment(2))
        let before = try library.snapshot()
        for hash in try library.packages.kept() { try library.packages.delete(hash) }

        let restored = try await library.openJournal()
        let after = try library.snapshot()
        #expect(after.cards == before.cards)
        #expect(after.reviews == before.reviews)
        #expect(after.packages.map(\.isOnDevice) == [false, false])

        // A deck can still be deleted, and a file can be given again.
        try await restored.record([.removePackage(hash: second.hash)], at: moment(3))
        #expect(try library.snapshot().decks.map(\.name) == ["A"])
        try await restored.receive(first)
        #expect(try library.snapshot().packages.map(\.isOnDevice) == [true])
    }

    /// The tables as P1-M9 left them, on the owner's iPhone.
    @Test func databaseWithoutSchedulesGetsThem() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([Word(guid: "a")])
        let card = CardID(deck: "A", guid: "a", number: 0)
        try await journal.record([file.imported()], files: [file], at: moment(1))
        try await journal.record([.review(card, .hard)], at: moment(2))
        let before = try library.snapshot()
        #expect(before.cards.first?.schedule != nil)
        func log() throws -> [String] {
            try library.store.queue.read {
                try String.fetchAll($0, sql: "SELECT line FROM log ORDER BY id")
            }
        }
        let lines = try log()
        try await library.store.queue.write {
            try $0.execute(
                sql: """
                    DROP TABLE schedule; ALTER TABLE card DROP COLUMN sibling;
                    PRAGMA user_version = 1;
                    """)
        }
        _ = try await library.openJournal()
        #expect(try library.snapshot() == before)
        #expect(try log() == lines)
    }

    @Test func appUpdateRebuildsTheTables() async throws {
        let journal = try await library.openJournal()
        let first = try await library.deckFile([Word(guid: "a")])
        let second = try await library.deckFile([Word(guid: "b", deck: "B")])
        let card = CardID(deck: "B", guid: "b", number: 1)
        try await journal.record(
            [first.imported(), second.imported()], files: [first, second], at: moment(1))
        try await journal.record([.review(card, .hard)], at: moment(2))
        let before = try library.snapshot()
        let outdate = "DROP TABLE card; PRAGMA user_version = 99"
        try await library.store.queue.write { try $0.execute(sql: outdate) }

        _ = try await library.openJournal()
        #expect(try library.snapshot() == before)

        // Cards whose file is damaged go, and return with their progress.
        try Data("x".utf8).write(to: library.file(for: second.hash))
        try await library.store.queue.write { try $0.execute(sql: outdate) }
        let updated = try await library.openJournal()
        #expect(try library.snapshot().decks.map(\.name) == ["A"])
        #expect(try library.snapshot().packages.map(\.hasCards) == [true, false])
        try await updated.receive(second)
        #expect(try library.snapshot() == before)
    }
}

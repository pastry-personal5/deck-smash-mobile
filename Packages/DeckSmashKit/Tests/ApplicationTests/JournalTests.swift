import Application
import Domain
import Foundation
import GRDB
import Testing

@testable import Infrastructure

@Suite struct JournalTests {
    private let library: TestLibrary

    init() throws { library = try TestLibrary() }

    // MARK: Importing and removing

    @Test func importShowsCardsInDeckOrder() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile(
            [Word(guid: "z", text: "one"), Word(guid: "a", text: "two")], autoplay: false)
        try await journal.record([file.imported()], files: [file], at: moment(1))

        let now = try library.snapshot()
        #expect(now.decks == [Deck(name: "A", autoplay: false)])
        #expect(now.names == ["A z 0", "A z 1", "A a 0", "A a 1"])
        #expect(now.words == ["one", "two"])
        #expect(now.packages.map(\.isOnDevice) == [true])
        #expect(try library.packages.kept() == [file.hash])
    }

    @Test func newerNoteWinsAndMissingNotesStay() async throws {
        let journal = try await library.openJournal()
        let first = try await library.deckFile(
            [
                Word(guid: "a", modified: 5, text: "a new"), Word(guid: "b", text: "b old"),
                Word(guid: "c", text: "c first"), Word(guid: "d", text: "d only"),
            ], autoplay: false)
        let second = try await library.deckFile([
            Word(guid: "c", text: "c second"), Word(guid: "b", modified: 2, text: "b new"),
            Word(guid: "a", text: "a old"),
        ])
        try await journal.record([first.imported()], files: [first], at: moment(1))
        try await journal.record([second.imported()], files: [second], at: moment(2))

        let now = try library.snapshot()
        // By position in the winner's own file, then by the time of its import.
        #expect(now.words == ["a new", "c second", "b new", "d only"])
        #expect(now.decks == [Deck(name: "A", autoplay: true)])

        // The older versions return without reading a file.
        try FileManager.default.removeItem(at: library.file(for: first.hash))
        try await journal.record([.removePackage(hash: second.hash)], at: moment(3))
        #expect(try library.snapshot().words == ["a new", "b old", "c first", "d only"])
        #expect(try library.snapshot().decks == [Deck(name: "A", autoplay: false)])
    }

    @Test func removingKeepsReviewsForTheNextImport() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([Word(guid: "a")])
        let card = CardID(deck: "A", guid: "a", number: 0)
        try await journal.record([file.imported()], files: [file], at: moment(1))
        try await journal.record([.review(card, .good)], at: moment(2))
        let before = try library.snapshot()

        try await journal.record([.removePackage(hash: file.hash)], at: moment(3))
        #expect(try library.snapshot().cards.isEmpty)
        #expect(try library.packages.kept().isEmpty)

        try await journal.record([file.imported()], files: [file], at: moment(4))
        #expect(try library.snapshot() == before)
        #expect(before.reviews[0].map(\.grade) == [.good])
    }

    @Test func renamedDeckTakesItsCardsAndReviewsAlong() async throws {
        let journal = try await library.openJournal()
        let old = try await library.deckFile([Word(guid: "a"), Word(guid: "b", text: "only old")])
        let new = try await library.deckFile([Word(guid: "a", modified: 2, deck: "B")])
        let card = CardID(deck: "A", guid: "a", number: 0)
        try await journal.record([old.imported()], files: [old], at: moment(1))
        try await journal.record([.review(card, .easy)], at: moment(2))
        try await journal.record(
            [new.imported(renamed: ["A": "B"])], files: [new], at: moment(3))

        let now = try library.snapshot()
        #expect(now.names == ["B a 0", "B a 1", "B b 0", "B b 1"])
        #expect(now.reviews[0].map(\.grade) == [.easy])
    }

    /// The user can import several files at once, each with its own renamed deck.
    @Test func renamesOfAllFilesInOneImportApplyAtOnce() async throws {
        let journal = try await library.openJournal()
        let old = try await library.deckFile([
            Word(guid: "x", deck: "11"), Word(guid: "y", deck: "12"),
        ])
        let new12 = try await library.deckFile([Word(guid: "x", modified: 2, deck: "12")])
        let new13 = try await library.deckFile([Word(guid: "y", modified: 2, deck: "13")])
        try await journal.record([old.imported()], files: [old], at: moment(1))
        let card = CardID(deck: "11", guid: "x", number: 0)
        try await journal.record([.review(card, .easy)], at: moment(2))
        try await journal.record(
            [new12.imported(renamed: ["11": "12"]), new13.imported(renamed: ["12": "13"])],
            files: [new12, new13], at: moment(3))

        let now = try library.snapshot()
        #expect(now.names == ["12 x 0", "12 x 1", "13 y 0", "13 y 1"])
        #expect(now.reviews.map(\.count) == [1, 0, 0, 0])
    }

    /// One note whose two cards are in different decks, which then become one deck.
    @Test func decksOfOneFileCanMerge() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([
            Word(guid: "a", deck: "A", backwardDeck: "B"), Word(guid: "b", deck: "B"),
        ])
        let later = try await library.deckFile([Word(guid: "c", deck: "B")])
        try await journal.record([file.imported()], files: [file], at: moment(1))
        try await journal.record(
            [later.imported(renamed: ["A": "B"])], files: [later], at: moment(2))
        #expect(
            Set(try library.snapshot().names)
                == ["B a 0", "B a 1", "B b 0", "B b 1", "B c 0", "B c 1"])
    }

    /// Some deck makers give a word the same guid in every unit.
    @Test func sameWordInTwoDecksOfOneFile() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([
            Word(guid: "a", text: "unit 11", deck: "11"),
            Word(guid: "a", text: "unit 12", deck: "12"),
        ])
        try await journal.record([file.imported()], files: [file], at: moment(1))
        let card = CardID(deck: "12", guid: "a", number: 0)
        try await journal.record([.review(card, .good)], at: moment(2))
        let now = try library.snapshot()
        #expect(now.names == ["11 a 0", "11 a 1", "12 a 0", "12 a 1"])
        #expect(now.words == ["unit 11", "unit 12"])
        #expect(now.reviews.map(\.count) == [0, 0, 1, 0])

        // If the decks become one, the note with the higher ID wins.
        let other = try await library.deckFile([Word(guid: "b", deck: "12")])
        try await journal.record(
            [other.imported(renamed: ["11": "12"])], files: [other], at: moment(3))
        #expect(Set(try library.snapshot().words) == ["text", "unit 12"])
        #expect(try library.snapshot().cards.count == 4)
    }

    @Test func removedDeckStaysUntilTheNewFileArrives() async throws {
        let journal = try await library.openJournal()
        let old = try await library.deckFile([Word(guid: "a", text: "old")])
        let new = try await library.deckFile([Word(guid: "a", modified: 2, text: "new")])
        try await journal.record([old.imported()], files: [old], at: moment(1))
        let entries = [new.imported(), .removePackage(hash: old.hash, replacedBy: [new.hash])]
        try await journal.merge(
            entries.map { try LogLine(LogEntry(moment: moment(2), event: $0)) })
        #expect(try library.snapshot().words == ["old"])
        #expect(try library.snapshot().packages.map(\.hasCards) == [true, false])

        try await journal.receive(new)
        #expect(try library.snapshot().words == ["new"])
        #expect(try library.packages.kept() == [new.hash])
    }

    /// A new device reads the whole log before any file arrives.
    @Test func removedPackageWithoutCardsIsNotWaiting() async throws {
        let journal = try await library.openJournal()
        let old = try await library.deckFile([Word(guid: "a", text: "old")])
        let new = try await library.deckFile([Word(guid: "a", modified: 2, text: "new")])
        let events = [old.imported(), new.imported(), .removePackage(hash: old.hash)]
        try await journal.merge(
            events.enumerated().map {
                try LogLine(LogEntry(moment: moment(Int64($0)), event: $1))
            })
        #expect(try library.snapshot().packages.map(\.hash) == [new.hash])
    }

    @Test func deletingADeckDoesNotWaitForAnother() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([Word(guid: "a")])
        let waiting = try await library.deckFile([Word(guid: "z", deck: "Z")])
        try await journal.record([file.imported()], files: [file], at: moment(1))
        try await journal.merge([
            LogLine(LogEntry(moment: moment(2), event: waiting.imported()))
        ])
        try await journal.record([.removePackage(hash: file.hash)], at: moment(3))
        #expect(try library.snapshot().decks.isEmpty)
        #expect(try library.snapshot().packages.map(\.hash) == [waiting.hash])
        #expect(try library.packages.kept().isEmpty)
    }

    // MARK: Schedules

    private func schedule(_ card: CardID) throws -> Schedule? {
        try library.store.read { try $0.cards(in: card.deck) }.first { $0.id == card }?.schedule
    }

    @Test func gradesMakeASchedule() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([Word(guid: "a")])
        let card = CardID(deck: "A", guid: "a", number: 0)
        // It arrives before its deck.
        try await journal.record([.review(card, .good)], at: moment(0))
        try await journal.record([file.imported()], files: [file], at: moment(1))
        let today = StudyDay(moment(0))
        #expect(
            try schedule(card)
                == Schedule(state: .learning(until: 600_000), started: today, studied: today))

        try await journal.record([.review(card, .good)], at: moment(600_000))
        #expect(try schedule(card)?.state == .review(due: today.advanced(by: 2)))
        // From another device, and older than the others.
        let late = LogEntry(moment: moment(300_000), event: .review(card, .again))
        try await journal.merge([LogLine(late)])
        let reviews = try library.store.read { try $0.reviews(of: card) }
        #expect(reviews.map(\.grade) == [.good, .again, .good])
        #expect(try schedule(card)?.state == .learning(until: 1_200_000))
        #expect(try schedule(CardID(deck: "A", guid: "a", number: 1)) == nil)
    }

    @Test func renamedDeckTakesItsSchedulesAndSiblingsAlong() async throws {
        let journal = try await library.openJournal()
        let old = try await library.deckFile([Word(guid: "a", deck: "english-to-korean")])
        let new = try await library.deckFile([Word(guid: "a", modified: 2, deck: "B")])
        let card = CardID(deck: "english-to-korean", guid: "a", number: 0)
        try await journal.record([old.imported()], files: [old], at: moment(1))
        try await journal.record([.review(card, .easy)], at: moment(2))
        let before = try schedule(card)
        #expect(before != nil)
        #expect(try library.snapshot().cards.map(\.sibling).contains("a") == false)
        try await journal.record(
            [new.imported(renamed: ["english-to-korean": "B"])], files: [new], at: moment(3))
        #expect(try schedule(CardID(deck: "B", guid: "a", number: 0)) == before)
        let now = try library.snapshot()
        #expect(now.cards.map(\.sibling) == ["a", "a"])
        // The old name has none left, which would count twice.
        #expect(now.studied == StudiedToday(started: ["B": 1], siblings: ["a"]))
    }

    // MARK: Time

    /// The entry it replaces came from a device whose clock is ahead.
    @Test func changesWorkWithASlowClock() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([Word(guid: "a")])
        try await journal.record(
            [file.imported(), .setting(.newCardsPerDay(9))], files: [file], at: moment(1_000))
        try await journal.record(
            [.setting(.newCardsPerDay(5)), .removePackage(hash: file.hash)], at: moment(10))
        #expect(try library.snapshot().settings.newCardsPerDay == 5)
        #expect(try library.snapshot().decks.isEmpty)
        // A review keeps its real time.
        let card = CardID(deck: "A", guid: "a", number: 0)
        try await journal.record([.review(card, .good)], at: moment(20))
        #expect(try library.store.read { try $0.reviews(of: card) }.map(\.moment) == [moment(20)])
    }

    /// The import is dated after a change from a device whose clock is ahead, so the real time of
    /// the grades lies before the new names.
    @Test func gradesWithASlowClockStayInTheirDeck() async throws {
        let journal = try await library.openJournal()
        let old = try await library.deckFile([
            Word(guid: "x", deck: "11"), Word(guid: "x2", deck: "12"),
        ])
        let new = try await library.deckFile([
            Word(guid: "x", modified: 2, deck: "12"), Word(guid: "x2", modified: 2, deck: "13"),
        ])
        try await journal.record([old.imported()], files: [old], at: moment(1_000))
        try await journal.record(
            [new.imported(renamed: ["11": "12", "12": "13"])], files: [new], at: moment(10))
        let shifted = CardID(deck: "12", guid: "x", number: 0)
        let unmoved = CardID(deck: "13", guid: "x2", number: 0)
        let grades: [Grade] = [.again, .hard, .good, .easy, .again, .good]
        for (index, grade) in grades.enumerated() {
            try await journal.record([.review(shifted, grade)], at: moment(20 + Int64(index)))
        }
        try await journal.record([.review(unmoved, .easy)], at: moment(30))

        let reviews = try library.store.read { try $0.reviews(of: shifted) }
        #expect(reviews.map(\.grade) == grades)
        // Only a grade that would go to the wrong deck gets another time.
        #expect(
            try library.store.read { try $0.reviews(of: unmoved) }.map(\.moment) == [moment(30)])
        try await journal.rebuild()
        #expect(try library.store.read { try $0.reviews(of: shifted) } == reviews)
    }

    /// The clock was ahead during study and is right again at the import, so the real time of the
    /// import lies before the grades.
    @Test func gradesWithAFastClockMoveWithTheirDeck() async throws {
        let journal = try await library.openJournal()
        let old = try await library.deckFile(["11", "12"].map { Word(guid: "x", deck: $0) })
        let new = try await library.deckFile(
            ["12", "13"].map { Word(guid: "x", modified: 2, deck: $0) })
        try await journal.record([old.imported()], files: [old], at: moment(1))
        let graded = CardID(deck: "12", guid: "x", number: 0)
        try await journal.record([.review(graded, .easy)], at: moment(1_000))
        try await journal.record(
            [new.imported(renamed: ["11": "12", "12": "13"])], files: [new], at: moment(500))

        let moved = CardID(deck: "13", guid: "x", number: 0)
        #expect(try library.store.read { try $0.reviews(of: moved) }.map(\.grade) == [.easy])
        #expect(try library.store.read { try $0.reviews(of: graded) }.isEmpty)
    }
}

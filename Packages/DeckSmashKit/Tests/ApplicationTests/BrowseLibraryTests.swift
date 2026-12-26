import Application
import Domain
import Foundation
import Testing

/// The numbers on Home, with real grades over several days.
@Suite struct BrowseLibraryTests {
    private static let day: Int64 = 86_400_000
    private let library: TestLibrary
    private let decks = ["unit1-english-to-korean", "unit1-korean-to-english"]

    init() throws { library = try TestLibrary() }

    /// As in the owner's decks: the same words in both, with another guid in each.
    private func start(
        words: Int, limit: NewCardsLimit = .allDecks
    ) async throws -> (Journal, [DeckFile]) {
        let journal = try await library.openJournal()
        var files: [DeckFile] = []
        for deck in decks {
            files.append(
                try await library.deckFile(
                    (0..<words).map { Word(guid: "\(deck) \($0)", text: "word \($0)", deck: deck) }
                ))
        }
        try await journal.record(
            files.map { $0.imported() } + [.setting(.newCardsLimit(limit))], files: files,
            at: moment(0))
        return (journal, files)
    }

    private func numbers(at time: Int64) async throws -> [StudyNumbers] {
        try await BrowseLibrary(store: library.store).decks(at: moment(time)).map(\.numbers)
    }

    /// Grades the first new cards of a deck.
    private func grade(
        _ count: Int, of deck: String, _ grade: Grade, in journal: Journal, at time: Int64
    ) async throws {
        for index in 0..<count {
            let card = CardID(deck: deck, guid: "\(deck) \(index)", number: 0)
            try await journal.record([.review(card, grade)], at: moment(time + Int64(index)))
        }
    }

    @Test func bothDirectionsOverSeveralDays() async throws {
        let (journal, _) = try await start(words: 30)
        func new(_ new: Int, learning: Int = 0, due: Int = 0) -> StudyNumbers {
            StudyNumbers(new: new, learning: learning, due: due)
        }
        #expect(try await numbers(at: 0) == [new(20), new(20)])

        // The limit is shared, and the same words are held back in the other direction.
        try await grade(12, of: decks[0], .easy, in: journal, at: 0)
        #expect(try await numbers(at: 100) == [new(8), new(8)])
        try await grade(5, of: decks[0], .again, in: journal, at: 200)
        #expect(try await numbers(at: 300) == [new(8, learning: 5), new(8)])

        // The next day, everything new is free again, and learning cards wait to be finished.
        #expect(try await numbers(at: Self.day) == [new(20, learning: 5), new(20)])
        let due = 8 * Self.day
        #expect(try await numbers(at: due) == [new(18, learning: 5, due: 7), new(20)])
        // A word studied in the other direction today is not due here.
        try await grade(7, of: decks[1], .easy, in: journal, at: due)
        #expect(try await numbers(at: due + 100) == [new(13, learning: 5, due: 5), new(13)])
    }

    @Test func limitCountsDeletedDecksAndFollowsTheSetting() async throws {
        let (journal, files) = try await start(words: 30)
        try await grade(12, of: decks[0], .easy, in: journal, at: 0)
        try await journal.record([.removePackage(hash: files[0].hash)], at: moment(100))
        #expect(try await numbers(at: 200).map(\.new) == [8])
        try await journal.record([.setting(.newCardsPerDay(15))], at: moment(300))
        #expect(try await numbers(at: 400).map(\.new) == [3])
        #expect(try await numbers(at: Self.day).map(\.new) == [15])
    }

    /// Studied in Seoul, then opened in Los Angeles, where it is still the day before.
    @Test func flightWest() async throws {
        let (journal, _) = try await start(words: 30)
        let noon = 3 * Self.day + 3 * 3_600_000
        try await grade(20, of: decks[0], .easy, in: journal, at: noon)
        let landed = Moment(time: noon + 3 * 3_600_000, offset: -480)
        #expect(StudyDay(landed) < StudyDay(moment(noon)))
        let entries = try await BrowseLibrary(store: library.store).decks(at: landed)
        #expect(entries.map(\.numbers.new) == [0, 0])

        try await journal.record([.setting(.newCardsLimit(.perDeck))], at: moment(noon + 1_000))
        let perDeck = try await BrowseLibrary(store: library.store).decks(at: landed)
        #expect(perDeck.map(\.numbers.new) == [0, 10])
    }

    @Test func aLimitForEachDeck() async throws {
        let (journal, files) = try await start(words: 50, limit: .perDeck)
        let browse = BrowseLibrary(store: library.store)
        let session = StudySession(
            deck: decks[1], store: library.store, library: library.packages, journal: journal)
        #expect(try await numbers(at: 0).map(\.new) == [20, 20])
        // Each deck gives other words, because the two directions are held apart.
        #expect(try await browse.today(at: moment(0)).new == 40)

        try await grade(12, of: decks[0], .easy, in: journal, at: 0)
        #expect(try await numbers(at: 100).map(\.new) == [8, 20])
        #expect(try await browse.today(at: moment(100)).new == 28)
        #expect(try await session.next(at: moment(100))?.numbers.new == 20)

        // Changed in the middle of a day, and back.
        try await journal.record([.setting(.newCardsLimit(.allDecks))], at: moment(200))
        #expect(try await numbers(at: 300).map(\.new) == [8, 8])
        #expect(try await browse.today(at: moment(300)).new == 8)
        #expect(try await session.next(at: moment(300))?.numbers.new == 8)
        try await journal.record([.setting(.newCardsLimit(.perDeck))], at: moment(400))
        #expect(try await numbers(at: 500).map(\.new) == [8, 20])

        try await journal.record([.removePackage(hash: files[0].hash)], at: moment(600))
        #expect(try await numbers(at: 700).map(\.new) == [20])
    }

    @Test func todayCountsPairsAndTheLimitOnce() async throws {
        let (journal, _) = try await start(words: 30)
        let browse = BrowseLibrary(store: library.store)
        #expect(try await browse.today(at: moment(0)) == StudyNumbers(new: 20, learning: 0, due: 0))
        try await grade(4, of: decks[0], .easy, in: journal, at: 0)
        try await grade(2, of: decks[1], .easy, in: journal, at: Self.day)
        // Both directions of two words are due now, and only one of each counts.
        let time = 20 * Self.day
        let sum = try await numbers(at: time).map(\.due).reduce(0, +)
        let today = try await browse.today(at: moment(time))
        #expect(sum == 6 && today == StudyNumbers(new: 20, learning: 0, due: 4))
    }

    // MARK: The first day with cards

    private func firstDay(at time: Int64) async throws -> Int? {
        try await BrowseLibrary(store: library.store).firstStudyDay(at: moment(time))
            .map { $0.number - StudyDay(moment(0)).number }
    }

    @Test func firstStudyDayOfAllDecks() async throws {
        // The same two words in both directions.
        let (journal, _) = try await start(words: 2)
        #expect(try await firstDay(at: 0) == 0)
        try await grade(2, of: decks[0], .easy, in: journal, at: 0)
        // The other direction waits for tomorrow.
        #expect(try await firstDay(at: 100) == 1)
        try await grade(2, of: decks[1], .easy, in: journal, at: Self.day)
        // Without the new backward cards, each deck has its own next day. The earlier one counts.
        try await journal.record([.setting(.newCardsPerDay(0))], at: moment(Self.day + 50))
        var next: [DeckSummary.NextCards?] = []
        for deck in decks {
            let session = StudySession(
                deck: deck, store: library.store, library: library.packages, journal: journal)
            next.append(try await session.summary(at: moment(Self.day + 100)).nextCards)
        }
        #expect(next[0] != next[1])
        #expect(try await firstDay(at: Self.day + 100) == 8)
        // Without study, the cards stay due.
        #expect(try await firstDay(at: 30 * Self.day) == 30)
    }

    @Test func firstStudyDayFollowsTheDailyLimit() async throws {
        _ = try await library.openJournal()
        #expect(try await firstDay(at: 0) == nil)
        let (journal, _) = try await start(words: 30)
        try await grade(20, of: decks[0], .easy, in: journal, at: 0)
        #expect(try await firstDay(at: 100) == 1)
        try await journal.record([.setting(.newCardsPerDay(0))], at: moment(200))
        #expect(try await firstDay(at: 300) == 8)
    }

    @Test func noStudyDayWhenNewCardsAreOff() async throws {
        let (journal, _) = try await start(words: 2)
        try await journal.record([.setting(.newCardsPerDay(0))], at: moment(100))
        #expect(try await firstDay(at: 200) == nil)
    }

    // MARK: Manage Decks

    @Test func detailsOfADeckFromTwoFiles() async throws {
        let journal = try await library.openJournal()
        let files = [
            try await library.deckFile([Word(guid: "a"), Word(guid: "b", deck: "B")]),
            try await library.deckFile([Word(guid: "c")]),
            try await library.deckFile([
                Word(guid: "b", modified: 0, deck: "B"), Word(guid: "d", deck: "C"),
            ]),
        ]
        for (file, time) in zip(files, [10, 30, 20]) {
            try await journal.record([file.imported()], files: [file], at: moment(Int64(time)))
        }
        try await journal.record([review("a")], at: moment(40))
        let browse = BrowseLibrary(store: library.store)
        let details = try #require(try await browse.details(of: "A"))
        #expect(details.cards == 4 && details.started == 1 && details.imported == 30)
        #expect(details.files == [files[0], files[1]].map { "\($0.hash.prefix(4)).apkg" })
        #expect(details.alsoInFiles == ["B"] && details.alsoDeleted == ["C"])
        #expect(details.group.files.count == 3)
        #expect(try await browse.details(of: "X") == nil)
        #expect(try await browse.contents().decks.map(\.cards) == [4, 2, 2])
    }

    @Test func filesNotReady() async throws {
        let (_, files) = try await start(words: 1)
        let browse = BrowseLibrary(store: library.store)
        #expect(try await browse.contents().notReady.isEmpty)
        // As after a restored backup: the cards are here, their file is not.
        try library.packages.delete(files[0].hash)
        _ = try await library.openJournal()
        let contents = try await browse.contents()
        #expect(contents.notReady.map(\.hash) == [files[0].hash])
        #expect(contents.decks.count == 2)
    }
}

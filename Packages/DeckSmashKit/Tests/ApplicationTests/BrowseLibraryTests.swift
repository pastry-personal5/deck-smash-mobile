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
    private func start(words: Int) async throws -> (Journal, [DeckFile]) {
        let journal = try await library.openJournal()
        var files: [DeckFile] = []
        for deck in decks {
            files.append(
                try await library.deckFile(
                    (0..<words).map { Word(guid: "\(deck) \($0)", text: "word \($0)", deck: deck) }
                ))
        }
        try await journal.record(files.map { $0.imported() }, files: files, at: moment(0))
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
    }
}

import Application
import Domain
import Foundation
import Infrastructure
import Synchronization
import Testing

@Suite struct StudySessionTests {
    private let library: TestLibrary

    init() throws { library = try TestLibrary() }

    private func session(_ deck: String) async throws -> StudySession {
        StudySession(
            deck: deck, store: library.store, library: library.packages,
            journal: try await library.openJournal())
    }

    private func save(_ files: [DeckFile]) async throws {
        let journal = try await library.openJournal()
        for (index, file) in files.enumerated() {
            try await journal.record([file.imported()], files: [file], at: moment(Int64(index)))
        }
    }

    /// Goes through the deck to its end, with Easy for each card.
    private func names(_ session: StudySession, at time: Int64 = 0) async throws -> [String] {
        var names: [String] = []
        var seen: Set<CardID> = []
        while let card = try await session.next(at: moment(time)) {
            try #require(seen.insert(card.id).inserted, "Easy returned the same card twice")
            names.append("\(card.id.deck) \(card.id.guid) \(card.id.number)")
            try await session.grade(.easy, at: moment(time))
        }
        return names
    }

    @Test func givesTheCardsOfOneDeckInOrder() async throws {
        let words = [Word(guid: "b"), Word(guid: "x", deck: "B"), Word(guid: "a")]
        try await save([try await library.deckFile(words)])
        // The second card of each note waits for another day.
        let session = try await session("A")
        #expect(try await names(session) == ["A b 0", "A a 0"])
        #expect(try await session.next(at: moment(0)) == nil)
        #expect(try await self.session("gone").next(at: moment(0)) == nil)
    }

    @Test func eachGradeIsSavedOnce() async throws {
        try await save([try await library.deckFile((0..<25).map { Word(guid: "\($0)") })])
        let session = try await session("A")
        // Without a card, there is nothing to grade.
        try await session.grade(.easy, at: moment(0))
        #expect(try library.snapshot().reviews.joined().isEmpty)

        let card = try #require(try await session.next(at: moment(0)))
        // Asking again gives the same card.
        #expect(try await session.next(at: moment(0))?.id == card.id)
        async let first: Void = session.grade(.hard, at: moment(5))
        async let second: Void = session.grade(.hard, at: moment(5))
        _ = try await (first, second)
        let reviews = try library.snapshot().reviews.joined()
        #expect(reviews.map(\.card) == [card.id] && reviews.map(\.grade) == [.hard])
        #expect(reviews.map(\.moment) == [moment(5)])

        // Opened again, the deck goes on where it was left.
        let next = try #require(try await self.session("A").next(at: moment(10)))
        #expect(next.id.guid == "1")
        #expect(next.numbers == StudyNumbers(new: 19, learning: 1, due: 0))
    }

    @Test func toTheEndOfTheDay() async throws {
        try await save([try await library.deckFile((0..<25).map { Word(guid: "\($0)") })])
        let session = try await session("A")
        _ = try await session.next(at: moment(0))
        try await session.grade(.again, at: moment(0))
        // Comes back when nothing else is left, although its minute is not over.
        #expect(try await names(session, at: 1).last == "A 0 0")
        let summary = try await session.summary(at: moment(2))
        #expect(summary.numbers == StudyNumbers(new: 0, learning: 0, due: 0))
        #expect(summary.studied == 20 && summary.newCards == .usedUp(20))
        #expect(summary.nextCards == .tomorrow(due: 1, new: 20))
    }

    @Test func aFailedGradeKeepsTheCard() async throws {
        try await save([try await library.deckFile([Word(guid: "a")])])
        let journal = try await Journal.open(
            store: library.store, library: library.packages, scheduler: BrokenOnce())
        let session = StudySession(
            deck: "A", store: library.store, library: library.packages, journal: journal)
        _ = try await session.next(at: moment(0))
        await #expect(throws: StoreError.full) { try await session.grade(.good, at: moment(0)) }
        #expect(try library.snapshot().reviews.joined().isEmpty)
        try await session.grade(.good, at: moment(1))
        #expect(try library.snapshot().reviews.joined().count == 1)
    }

    @Test func autoplayComesFromTheDeck() async throws {
        let silent = try await library.deckFile([Word(guid: "b", deck: "B")], autoplay: false)
        try await save([try await library.deckFile([Word(guid: "a")]), silent])
        #expect(try await session("A").next(at: moment(0))?.autoplay == true)
        #expect(try await session("B").next(at: moment(0))?.autoplay == false)
    }

    @Test func aGradeCountsFromTheNextCard() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([Word(guid: "a"), Word(guid: "b")])
        try await journal.record([file.imported()], files: [file], at: moment(0))
        let session = try await session("A")
        #expect(try await session.next(at: moment(0))?.id.guid == "a")
        let other = CardID(deck: "A", guid: "b", number: 1)
        try await journal.record([.review(other, .again)], at: moment(1))
        let next = try #require(try await session.next(at: moment(60_001)))
        #expect(next.id == other)
        #expect(next.numbers == StudyNumbers(new: 1, learning: 1, due: 0))
    }

    @Test func rendersWithItsMedia() async throws {
        try await save([try await library.packages.open(sample)])
        let card = try #require(try await session("Sample::Words").next(at: moment(0)))
        let answer = await card.render(.answer, look: CardLook())
        #expect(answer.sounds.map(\.file) == ["사과 소리.mp3"])
        #expect(await card.media.data("사과 소리.mp3") == Data("clip:apple".utf8))
        #expect(await card.missing(in: answer) == .init(clips: [], images: []))
    }

    /// For example after a backup is restored.
    @Test func cardsAreShownWithoutTheirFile() async throws {
        let file = try await library.packages.open(sample)
        try await save([file])
        try FileManager.default.removeItem(at: library.file(for: file.hash))
        let card = try #require(try await session("Sample::Words").next(at: moment(0)))
        let answer = await card.render(.answer, look: CardLook())
        #expect(await card.missing(in: answer).clips == ["사과 소리.mp3"])

        // A card that was left does not keep the next one waiting.
        let left = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return await card.missing(in: answer)
        }
        #expect(await left.value.clips.isEmpty)
    }

    /// As when sync brings the file during study.
    @Test func mediaReturnWithTheirFile() async throws {
        let file = try await library.packages.open(sample)
        try await save([file])
        try FileManager.default.removeItem(at: library.file(for: file.hash))
        let session = try await session("Sample::Words")
        let before = try #require(try await session.next(at: moment(0)))
        #expect(await before.media.data("사과 소리.mp3") == nil)
        try library.packages.keep(file)
        let after = try #require(try await session.next(at: moment(0)))
        #expect(await after.media.data("사과 소리.mp3") == Data("clip:apple".utf8))
    }

    // MARK: Renamed or deleted

    private func deck(_ name: String) async throws -> DeckFile {
        try await library.deckFile([Word(guid: name, deck: name)])
    }

    private func rename(_ names: [String: String], at time: Int64) async throws {
        let hash = String(repeating: "f", count: 64)
        let event = LogEntry.Event.importPackage(hash: hash, file: "f", renamed: names)
        try await library.openJournal().merge([
            try LogLine(LogEntry(moment: moment(time), event: event))
        ])
    }

    private func delete(_ file: DeckFile) async throws {
        try await library.openJournal()
            .record([.removePackage(hash: file.hash)], at: moment(100))
    }

    @Test func aDeletedDeck() async throws {
        let file = try await deck("A")
        try await save([file])
        let session = try await session("A")
        #expect(try await session.next(at: moment(5)) != nil)
        try await delete(file)
        #expect(try await session.deckState() == .deleted)
        #expect(try await session.next(at: moment(5)) == nil)
        // The list was old when this one was tapped.
        #expect(try await self.session("A").deckState() == .moved)
    }

    /// The other device made the rename before this session began.
    @Test func aRenamedDeck() async throws {
        let file = try await deck("A")
        try await save([file])
        let session = try await session("A")
        _ = try await session.summary(at: moment(5_000))
        try await rename(["A": "B"], at: 50)
        #expect(try await session.deckState() == .moved)
        try await delete(file)
        #expect(try await session.deckState() == .deleted)
    }

    @Test func anotherDeckTakesTheName() async throws {
        try await save([try await deck("11"), try await deck("12")])
        let session = try await session("12")
        #expect(try await session.next(at: moment(5))?.id.guid == "12")
        try await rename(["11": "12", "12": "13"], at: 50)
        #expect(try library.snapshot().decks.map(\.name) == ["12", "13"])
        #expect(try await session.next(at: moment(60)) == nil)
        #expect(try await session.deckState() == .moved)
        // Opened afterwards, the new 12 is the right one.
        #expect(try await self.session("12").next(at: moment(60))?.id.guid == "11")
    }

    private var sample: URL {
        URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "InfrastructureTests/Decks/latest.apkg")
    }
}

/// Refuses the first review, as a full disk would.
private final class BrokenOnce: Scheduler {
    private let hasFailed = Mutex(false)

    func schedule(_ reviews: [Review]) throws -> Schedule? {
        let isFirst = hasFailed.withLock { value in
            defer { value = true }
            return !value
        }
        if isFirst { throw StoreError.full }
        return try FSRSScheduler().schedule(reviews)
    }
}

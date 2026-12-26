import Application
import Domain
import Foundation
import Testing

@Suite struct StudySessionTests {
    private let library: TestLibrary

    init() throws { library = try TestLibrary() }

    private func session(_ deck: String) -> StudySession {
        StudySession(deck: deck, store: library.store, library: library.packages)
    }

    private func save(_ files: [DeckFile]) async throws {
        let journal = try await library.openJournal()
        for (index, file) in files.enumerated() {
            try await journal.record([file.imported()], files: [file], at: moment(Int64(index)))
        }
    }

    /// Goes through the deck to its end.
    private func names(_ session: StudySession, at time: Int64 = 0) async throws -> [String] {
        var names: [String] = []
        while let card = try await session.next(at: moment(time)) {
            names.append("\(card.id.deck) \(card.id.guid) \(card.id.number)")
        }
        return names
    }

    @Test func givesTheCardsOfOneDeckInOrder() async throws {
        let words = [Word(guid: "b"), Word(guid: "x", deck: "B"), Word(guid: "a")]
        try await save([try await library.deckFile(words)])
        // The second card of each note waits for another day.
        let session = session("A")
        #expect(try await names(session) == ["A b 0", "A a 0"])
        #expect(try await session.next(at: moment(0)) == nil)
        #expect(try await self.session("gone").next(at: moment(0)) == nil)
    }

    @Test func nextCardCountsAsEasyAndSavesNothing() async throws {
        let words = (0..<25).map { Word(guid: "\($0)") }
        try await save([try await library.deckFile(words)])
        let before = try library.snapshot()
        let session = session("A")
        var numbers: [StudyNumbers] = []
        while let card = try await session.next(at: moment(0)) { numbers.append(card.numbers) }
        #expect(
            numbers == (1...20).reversed().map { StudyNumbers(new: $0, learning: 0, due: 0) })
        #expect(try library.snapshot() == before)
        // Opened again, it starts again.
        #expect(try await names(self.session("A")).count == 20)
    }

    @Test func aGradeCountsFromTheNextCard() async throws {
        let journal = try await library.openJournal()
        let file = try await library.deckFile([Word(guid: "a"), Word(guid: "b")])
        try await journal.record([file.imported()], files: [file], at: moment(0))
        let session = session("A")
        #expect(try await session.next(at: moment(0))?.id.guid == "a")
        let other = CardID(deck: "A", guid: "b", number: 1)
        try await journal.record([.review(other, .again)], at: moment(1))
        let next = try #require(try await session.next(at: moment(60_001)))
        #expect(next.id == other)
        #expect(next.numbers == StudyNumbers(new: 0, learning: 1, due: 0))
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

    private var sample: URL {
        URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "InfrastructureTests/Decks/latest.apkg")
    }
}

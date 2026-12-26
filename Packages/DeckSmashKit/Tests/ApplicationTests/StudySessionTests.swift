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

    @Test func givesTheCardsOfOneDeckInOrder() async throws {
        let words = [Word(guid: "b"), Word(guid: "x", deck: "B"), Word(guid: "a")]
        try await save([try await library.deckFile(words)])
        let session = session("A")
        var names: [String] = []
        while let card = try await session.next() {
            names.append("\(card.id.deck) \(card.id.guid) \(card.id.number)")
        }
        #expect(names.sorted() == ["A a 0", "A a 1", "A b 0", "A b 1"])
        #expect(
            try names
                == library.store.read { try $0.cards(in: "A") }.map {
                    "\($0.id.deck) \($0.id.guid) \($0.id.number)"
                })
        #expect(try await session.next() == nil)
        #expect(try await self.session("gone").next() == nil)
    }

    @Test func rendersWithItsMedia() async throws {
        try await save([try await library.packages.open(sample)])
        let card = try #require(try await session("Sample::Words").next())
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
        let card = try #require(try await session("Sample::Words").next())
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

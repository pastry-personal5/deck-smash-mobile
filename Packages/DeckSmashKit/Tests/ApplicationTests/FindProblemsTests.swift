import Application
import Domain
import Foundation
import Testing

@Suite struct FindProblemsTests {
    private let library: TestLibrary

    init() throws { library = try TestLibrary() }

    private func save(_ files: [DeckFile]) async throws {
        try await library.openJournal().record(
            files.map { $0.imported() }, files: files, at: moment(0))
    }

    private func problems(canPlay: Bool = true) async throws -> [Problem] {
        try await FindProblems(store: library.store, library: library.packages)
            .problems { _ in canPlay }
    }

    private var sample: URL {
        URL(filePath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
            .appending(path: "InfrastructureTests/Decks/latest.apkg")
    }

    @Test func nothingWrong() async throws {
        _ = try await library.openJournal()
        #expect(try await problems().isEmpty)
        try await save([try await library.deckFile([Word(guid: "a")], front: "{{W}}")])
        #expect(try await problems().isEmpty)
    }

    /// The deck also has a clip and an image that are fine.
    @Test func onlyWhatIsWrongIsNamed() async throws {
        try await save([try await library.packages.open(sample)])
        let problems = try await problems()
        #expect(problems.map(\.kind) == [.missingClips])
        #expect(problems.first?.files == ["missing.mp3"])
        #expect(problems.first?.decks == ["Sample::Words"])
    }

    /// The same clip and the same feature on several cards of two decks.
    @Test func eachReasonIsListedOnce() async throws {
        let front = "[sound:gone.mp3][sound:gone.mp3]{{tts en_US:W}}<img src='gone.png'>"
        let words = ["B", "A"].flatMap { deck in
            (0..<3).map { Word(guid: "\(deck)\($0)", deck: deck) }
        }
        try await save([try await library.deckFile(words, front: front)])
        let problems = try await problems()
        #expect(
            problems.map(\.kind) == [.missingClips, .missingImages, .feature(.spokenText)])
        #expect(problems.map(\.files) == [["gone.mp3"], ["gone.png"], []])
        #expect(problems.allSatisfy { $0.decks == ["A", "B"] && $0.cards == 6 })
    }

    @Test func readsAFileThatIsFineOnlyOnce() async throws {
        try await save([try await library.packages.open(sample)])
        let find = FindProblems(store: library.store, library: library.packages)
        let first = try await find.problems { _ in true }
        // The clip that could be played is not tried again. The missing one is.
        #expect(try await find.problems { _ in false } == first)
        #expect(first.map(\.kind) == [.missingClips])
    }

    @Test func webImages() async throws {
        let front = "<img src='https://example.com/a.png'><img src='//example.com/b.png'>"
        try await save([try await library.deckFile([Word(guid: "a")], front: front)])
        let problems = try await problems()
        #expect(problems.map(\.kind) == [.webImages] && problems.first?.files.count == 2)
    }

    @Test func clipsThatCannotBePlayed() async throws {
        try await save([try await library.packages.open(sample)])
        let problem = try #require(try await problems(canPlay: false).first)
        #expect(problem.kind == .unplayableClips)
        #expect(problem.files.contains("사과 소리.mp3"))
        #expect(problem.files == problem.files.sorted())
    }

    /// As after a backup is restored. Its media are not listed one by one.
    @Test func missingDeckFile() async throws {
        let file = try await library.packages.open(sample)
        try await save([file])
        try FileManager.default.removeItem(at: library.file(for: file.hash))
        _ = try await library.openJournal()
        let problems = try await problems()
        #expect(problems.map(\.kind) == [.missingFile])
        #expect(problems.first?.files == ["\(file.hash.prefix(4)).apkg"])
    }

    /// As when an app update rebuilds the tables after that. Home then has no deck to name.
    @Test func missingDeckFileWithoutCards() async throws {
        let file = try await library.packages.open(sample)
        try await save([file])
        try FileManager.default.removeItem(at: library.file(for: file.hash))
        try await library.openJournal().rebuild()
        let problem = try #require(try await problems().first)
        #expect(problem.kind == .missingFile && problem.files == ["\(file.hash.prefix(4)).apkg"])
        #expect(problem.decks.isEmpty && problem.cards == 0)
    }

    /// As when a sync removes or updates a deck during a check. Whichever file is read first is
    /// still open, and the other one is gone.
    @Test func deckFileDeletedDuringTheCheck() async throws {
        let root = (0..<5).reduce(URL(filePath: #filePath)) { url, _ in
            url.deletingLastPathComponent()
        }
        let other = root.appending(path: "assets/sample-decks/card-features.apkg")
        let files = [
            try await library.packages.open(sample), try await library.packages.open(other),
        ]
        try await save(files)
        let known = Set(try await problems().flatMap(\.files))
        let packages = library.packages
        let problems = try await FindProblems(store: library.store, library: packages)
            .problems { _ in
                for file in files { try? packages.delete(file.hash) }
                return true
            }
        #expect(try packages.kept().isEmpty)
        #expect(known.isSuperset(of: problems.flatMap(\.files)))
    }

    @Test func stopsWhenCancelled() async throws {
        try await save([try await library.packages.open(sample)])
        let find = FindProblems(store: library.store, library: library.packages)
        let search = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return try await find.problems { _ in true }
        }
        await #expect(throws: CancellationError.self) { try await search.value }
    }
}

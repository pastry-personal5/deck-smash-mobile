import Application
import Foundation
import Testing

@testable import Infrastructure

@Suite struct PickedFolderTests {
    private let temporary: TestFolder
    private let url: URL
    private let hash = String(repeating: "a", count: 64)

    init() throws {
        temporary = try TestFolder()
        url = temporary.url.appending(path: "Sync")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    private func open() throws -> PickedFolder {
        try PickedFolder(bookmark: PickedFolder.bookmark(of: url))
    }

    @Test func writesReadsAndDeletes() throws {
        let folder = try open()
        #expect(folder.name == "Sync" && folder.newBookmark == nil && !folder.isInCloud)
        #expect(try folder.files().isEmpty)
        try folder.write(Data("one".utf8), to: "log/a/2026-12.jsonl")
        try folder.write(Data("one two".utf8), to: "log/a/2026-12.jsonl")
        let deck = temporary.url.appending(path: "deck")
        try Data("deck".utf8).write(to: deck)
        try folder.add(deck, as: "packages/\(hash).apkg")
        try folder.add(deck, as: "packages/\(hash).apkg")

        let files = try folder.files()
        #expect(files.map(\.path) == ["log/a/2026-12.jsonl", "packages/\(hash).apkg"])
        #expect(files.map(\.size) == [7, 4])
        #expect(files.map(\.isHere) == [true, true])
        let content = try folder.read(files[0].path)
        #expect(content.data == Data("one two".utf8))
        #expect(content.size == files[0].size && content.modified == files[0].modified)
        #expect(try Data(contentsOf: deck) == Data("deck".utf8))

        try folder.delete(files[1].path)
        try folder.delete(files[1].path)
        #expect(try folder.files() == [files[0]])
        let names = try FileManager.default.subpathsOfDirectory(atPath: url.path)
        #expect(names.sorted() == ["log", "log/a", "log/a/2026-12.jsonl", "packages"])
    }

    /// The user may pick all of iCloud Drive, and iCloud may make second copies.
    /// Older systems hide a file that is not downloaded behind another name. If it looked absent,
    /// this install would write its log file anew, without the earlier entries.
    @Test func placeholderIsAFileThatWaits() throws {
        let folder = try open()
        try folder.write(Data("x".utf8), to: "log/a/.2026-12.jsonl.icloud")
        try folder.write(Data("x".utf8), to: "packages/.\(hash).apkg.icloud")
        let files = try folder.files()
        #expect(files.map(\.path) == ["log/a/2026-12.jsonl", "packages/\(hash).apkg"])
        #expect(files.map(\.isHere) == [false, false])
    }

    @Test func findsOnlyFilesOfTheApp() throws {
        let folder = try open()
        let own = ["log 2/a/2026-12.jsonl", "log/b/2026-12 2.jsonl", "packages 2/x.apkg"]
        let others = [
            "Decks/unit.apkg", "logs/a/x.jsonl", "log/x.jsonl", "log/a/x.txt", "packages/x.zip",
            "log.jsonl",
        ]
        for path in own + others { try folder.write(Data("x".utf8), to: path) }
        #expect(try folder.files().map(\.path) == own)
    }

    @Test func movedTrashedAndDeletedFolder() throws {
        let bookmark = try PickedFolder.bookmark(of: url)
        let moved = temporary.url.appending(path: "Moved")
        try FileManager.default.moveItem(at: url, to: moved)
        let folder = try PickedFolder(bookmark: bookmark)
        #expect(folder.name == "Moved")
        let new = try #require(folder.newBookmark)
        #expect(try PickedFolder(bookmark: new).newBookmark == nil)

        let trash = temporary.url.appending(path: ".Trash")
        try FileManager.default.createDirectory(at: trash, withIntermediateDirectories: true)
        let trashed = trash.appending(path: "Moved")
        try FileManager.default.moveItem(at: moved, to: trashed)
        #expect(throws: CocoaError.self) { try PickedFolder(bookmark: new) }
        try FileManager.default.removeItem(at: trashed)
        #expect(throws: (any Error).self) { try PickedFolder(bookmark: new) }
    }
}

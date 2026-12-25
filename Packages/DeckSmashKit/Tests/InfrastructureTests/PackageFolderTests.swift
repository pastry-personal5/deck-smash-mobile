import Application
import Domain
import Foundation
import Infrastructure
import Testing

@Suite struct PackageFolderTests {
    private let root: TestFolder
    private let staging: TestFolder
    private let library: PackageFolder
    private var folder: URL { root.url.appending(path: "packages") }

    init() throws {
        root = try TestFolder()
        staging = try TestFolder()
        library = try PackageFolder(
            root.url.appending(path: "packages"), temporaryFolder: staging.url)
    }

    @Test func keepsReadsAndDeletes() async throws {
        let original = TestDecks.url("latest.apkg")
        let file = try await library.open(original)
        #expect(try library.kept().isEmpty)
        try library.keep(file)
        #expect(try library.kept() == [file.hash])
        #expect(try library.contents(of: file.hash) == file.contents)
        #expect(
            try Data(contentsOf: folder.appending(path: "\(file.hash).apkg"))
                == Data(contentsOf: original))
        try library.delete(file.hash)
        #expect(try library.kept().isEmpty)
    }

    @Test func keepsAReadOnlyFile() async throws {
        let original = root.url.appending(path: "read-only.apkg")
        try FileManager.default.copyItem(at: TestDecks.url("legacy1.apkg"), to: original)
        try FileManager.default.setAttributes(
            [.posixPermissions: 0o444], ofItemAtPath: original.path)
        let file = try await library.open(original)
        try library.keep(file)
        #expect(try library.kept() == [file.hash])
    }

    @Test func leavesNoTemporaryCopy() async throws {
        var file: DeckFile? = try await library.open(TestDecks.url("legacy1.apkg"))
        #expect(!staging.isEmpty)
        try library.keep(#require(file))
        file = nil
        #expect(staging.isEmpty)
    }

    @Test func staysOutOfTheBackup() throws {
        let values = try folder.resourceValues(forKeys: [.isExcludedFromBackupKey])
        #expect(values.isExcludedFromBackup == true)
    }

    /// The app stopped while a file was copied.
    @Test func halfCopiedFileIsNotKept() throws {
        let partial = folder.appending(path: "x.partial")
        try Data([1]).write(to: partial)
        #expect(try library.kept().isEmpty)
        _ = try PackageFolder(folder)
        #expect(!FileManager.default.fileExists(atPath: partial.path))
    }

    @Test func damagedFileIsNoticedAndCanBeReplaced() async throws {
        let file = try await library.open(TestDecks.url("legacy1.apkg"))
        try library.keep(file)
        // Another good deck, but not the one its name promises.
        let kept = folder.appending(path: "\(file.hash).apkg")
        try Data(contentsOf: TestDecks.url("latest.apkg")).write(to: kept)
        #expect(throws: DeckFileError.damaged) { try library.contents(of: file.hash) }
        try library.keep(file)
        #expect(try library.contents(of: file.hash) == file.contents)
    }

    @Test func failedCopyLeavesNothing() async throws {
        let file = try await library.open(TestDecks.url("legacy1.apkg"))
        try FileManager.default.removeItem(at: file.copy)
        #expect(throws: CocoaError.self) { try library.keep(file) }
        #expect(try FileManager.default.contentsOfDirectory(atPath: folder.path).isEmpty)
    }
}

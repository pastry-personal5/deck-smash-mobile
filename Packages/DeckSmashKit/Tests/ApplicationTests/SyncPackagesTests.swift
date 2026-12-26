import Application
import Domain
import Foundation
import Infrastructure
import Testing

@Suite struct SyncPackagesTests {
    private let folder: SharedFolder

    init() throws { folder = try SharedFolder() }

    private func devices() async throws -> (TestDevice, TestDevice) {
        let first = try await TestDevice()
        let second = try await TestDevice()
        for device in [first, second] { try await device.sync.choose(folder.url) }
        return (first, second)
    }

    private func decks(_ device: TestDevice) throws -> [String] {
        try device.library.snapshot().decks.map(\.name)
    }

    @Test func deckTravelsWithItsProgress() async throws {
        let (first, second) = try await devices()
        let file = try await first.library.deckFile([Word(guid: "a")])
        try await first.record(file.imported(), [file], at: 1)
        try await first.record(review("a"), at: 2)
        await first.syncNow()
        #expect(try folder.paths.last == "packages/\(file.hash).apkg")

        // The entries can arrive long before the file.
        second.control.waiting.withLock { $0 = [".apkg"] }
        #expect(await second.syncNow().waiting == 1)
        #expect(try decks(second).isEmpty)
        #expect(try folder.paths.contains("packages/\(file.hash).apkg"))
        second.control.waiting.withLock { $0 = [] }
        let outcome = await second.sync.sync(at: moment(9))
        #expect(outcome.hasChanges && outcome.status.lastSync == 9)
        #expect(try second.library.snapshot() == first.library.snapshot())
        // Its file comes back if it is missing, for example after a backup was restored.
        try second.library.packages.delete(file.hash)
        #expect(await second.syncNow().waiting == 0)
        #expect(try second.library.packages.kept() == [file.hash])
    }

    @Test func fileWithoutItsEntryIsLeftAlone() async throws {
        let (first, second) = try await devices()
        let file = try await first.library.deckFile([Word(guid: "a")])
        try await first.record(file.imported(), [file], at: 1)
        await first.syncNow()
        // Only the log is still on its way.
        second.control.waiting.withLock { $0 = [".jsonl"] }
        await second.syncNow()
        #expect(try folder.paths.contains("packages/\(file.hash).apkg"))
    }

    @Test func entryWithoutItsFileWaits() async throws {
        let (first, second) = try await devices()
        let file = try await first.library.deckFile([Word(guid: "a")])
        try await first.record(file.imported(), [file], at: 1)
        first.control.left.withLock { $0 = 1 }
        #expect(await first.syncNow().didFail)
        #expect(try folder.paths.count == 1)
        let status = await second.syncNow()
        #expect(status.waiting == 1 && !status.didFail)
    }

    @Test func damagedFileDoesNotStopTheOthers() async throws {
        let (first, second) = try await devices()
        let good = try await first.library.deckFile([Word(guid: "a")])
        let bad = try await first.library.deckFile([Word(guid: "b", deck: "B")])
        let swapped = try await first.library.deckFile([Word(guid: "c", deck: "C")])
        for (time, file) in [bad, swapped, good].enumerated() {
            try await first.record(file.imported(), [file], at: Int64(time))
        }
        await first.syncNow()
        try folder.write("x", to: "packages/\(bad.hash).apkg")
        // A whole deck file, but not the one that its name says.
        try Data(contentsOf: good.copy).write(
            to: folder.url.appending(path: "packages/\(swapped.hash).apkg"))
        let status = await second.syncNow()
        #expect(status.didFail && status.lastSync == nil)
        // Also the one that is too broken to compare its hash.
        #expect(status.damaged == [bad.hash, swapped.hash])
        #expect(try decks(second) == ["A"])
        #expect(try second.library.packages.kept() == [good.hash])
    }

    @Test func fileUnderAWrongNameIsNotASuccess() async throws {
        let (first, second) = try await devices()
        let file = try await first.library.deckFile([Word(guid: "a")])
        let other = try await first.library.deckFile([Word(guid: "b", deck: "B")])
        try await first.record(file.imported(), [file], at: 1)
        await first.syncNow()
        try Data(contentsOf: other.copy).write(
            to: folder.url.appending(path: "packages/\(file.hash).apkg"))
        let outcome = await second.sync.sync(at: moment(9))
        #expect(outcome.status.didFail && outcome.status.lastSync == nil)
        #expect(try second.library.packages.kept().isEmpty)
    }

    @Test func replacedFileGoesLast() async throws {
        let (first, second) = try await devices()
        let old = try await first.library.deckFile([Word(guid: "a", text: "old")])
        try await first.record(old.imported(), [old], at: 1)
        await first.syncNow()
        await second.syncNow()
        let new = try await first.library.deckFile([Word(guid: "a", modified: 2, text: "new")])
        try await first.record(new.imported(), [new], at: 2)

        // Its entry gets into the folder, after reading its log file twice and writing it. The new
        // file does not, so the old one stays there.
        first.control.left.withLock { $0 = 3 }
        #expect(await first.syncNow().didFail)
        #expect(try folder.paths.last == "packages/\(old.hash).apkg")
        // Nor does the other device delete it, which knows only the entries.
        #expect(await second.syncNow().waiting == 1)
        #expect(try folder.paths.last == "packages/\(old.hash).apkg")
        first.control.left.withLock { $0 = .max }
        await first.syncNow()
        #expect(try folder.paths.last == "packages/\(new.hash).apkg")
        #expect(try folder.paths.count == 2)

        // The other device keeps the old cards until the new ones are there.
        second.control.waiting.withLock { $0 = [new.hash] }
        #expect(await second.syncNow().waiting == 1)
        #expect(try second.library.snapshot().words == ["old"])
        second.control.waiting.withLock { $0 = [] }
        await second.syncNow()
        #expect(try second.library.snapshot().words == ["new"])
        #expect(try second.library.packages.kept() == [new.hash])
    }

    @Test func removedHereAndImportedAgainThere() async throws {
        let (first, second) = try await devices()
        let file = try await first.library.deckFile([Word(guid: "a")])
        try await first.record(file.imported(), [file], at: 1)
        await first.syncNow()
        await second.syncNow()
        try await first.record(.removePackage(hash: file.hash), at: 2)
        try await second.record(file.imported(), [file], at: 3)
        await first.syncNow()
        #expect(try folder.paths.allSatisfy { $0.hasSuffix(".jsonl") })
        await second.syncNow()
        await first.syncNow()
        #expect(try decks(first) == ["A"])
        #expect(try first.library.snapshot() == second.library.snapshot())
    }

    /// The entry that brings the file back can be in a log file that is still on its way.
    @Test func nothingIsDeletedBeforeEveryLogFileIsRead() async throws {
        let (first, second) = try await devices()
        let file = try await first.library.deckFile([Word(guid: "a")])
        try await first.record(file.imported(), [file], at: 1)
        await first.syncNow()
        await second.syncNow()
        try await first.record(.removePackage(hash: file.hash), at: 2)
        try await second.record(file.imported(), [file], at: 3)
        await second.syncNow()
        let other = try second.id.uuidString
        first.control.waiting.withLock { $0 = [other] }
        #expect(await first.syncNow().waiting == 1)
        #expect(try folder.paths.last == "packages/\(file.hash).apkg")
        first.control.waiting.withLock { $0 = [] }
        await first.syncNow()
        #expect(try decks(first) == ["A"])
    }

    /// As after a backup was restored, which holds the cards but not the files.
    @Test func replacedFileStaysWhileTheNewFileIsMissing() async throws {
        let (first, _) = try await devices()
        let old = try await first.library.deckFile([Word(guid: "a", text: "old")])
        try await first.record(old.imported(), [old], at: 1)
        await first.syncNow()
        let new = try await first.library.deckFile([Word(guid: "a", modified: 2, text: "new")])
        try await first.record(new.imported(), [new], at: 2)
        try first.library.packages.delete(new.hash)
        #expect(await first.syncNow().waiting == 1)
        #expect(try folder.paths.last == "packages/\(old.hash).apkg")
    }

    /// The rest works as in the real folder.
    private struct FullLibrary: PackageLibrary {
        let folder: PackageFolder

        func open(_ file: URL) async throws -> DeckFile {
            throw DeckFileError.notEnoughSpace(needed: 1)
        }
        func contents(of hash: String) throws -> PackageContents { try folder.contents(of: hash) }
        func media(of hash: String) -> PackageMedia { folder.media(of: hash) }
        func keep(_ file: DeckFile) throws { try folder.keep(file) }
        func url(of hash: String) -> URL { folder.url(of: hash) }
        func delete(_ hash: String) throws { try folder.delete(hash) }
        func kept() throws -> Set<String> { try folder.kept() }
    }

    @Test func noSpaceForADeckFile() async throws {
        let first = try await TestDevice()
        try await first.sync.choose(folder.url)
        let file = try await first.library.deckFile([Word(guid: "a")])
        try await first.record(file.imported(), [file], at: 1)
        await first.syncNow()
        let library = try TestLibrary()
        let full = try await TestDevice(
            library: library, packages: FullLibrary(folder: library.packages))
        try await full.sync.choose(folder.url)
        let status = await full.syncNow()
        #expect(status.withoutSpace == [file.hash] && !status.didFail && status.lastSync == nil)
    }
}

import Application
import Domain
import Foundation
import Synchronization

/// Stands between sync and a real folder, because a Mac folder cannot imitate a file that iCloud
/// has not delivered, or a sync that ends in the middle.
final class TestSyncFolder: SyncFolder {
    struct Interruption: Error {}

    final class Control: Sendable {
        /// Files whose path contains one of these are not on this device.
        let waiting = Mutex<[String]>([])
        let downloads = Mutex<[String]>([])
        /// How often the files were listed.
        let listings = Mutex(0)
        /// How many more files can be read, written or deleted.
        let left = Mutex(Int.max)
        let interruptAfterWrite = Mutex(false)
    }

    private let folder: any SyncFolder
    private let control: Control

    init(_ folder: any SyncFolder, _ control: Control) {
        self.folder = folder
        self.control = control
    }

    private func step() throws {
        try control.left.withLock {
            guard $0 > 0 else { throw Interruption() }
            $0 -= 1
        }
    }

    private func isHere(_ path: String) -> Bool {
        control.waiting.withLock { !$0.contains { path.contains($0) } }
    }

    var name: String { folder.name }
    var isInCloud: Bool { true }
    var newBookmark: Data? { folder.newBookmark }

    func files() throws -> [FolderFile] {
        let files = try folder.files()
        control.listings.withLock { $0 += 1 }
        return files.map {
            FolderFile(
                path: $0.path, size: $0.size, modified: $0.modified, isHere: isHere($0.path))
        }
    }

    func download(_ path: String) { control.downloads.withLock { $0.append(path) } }

    func read(_ path: String) throws -> FolderContent {
        precondition(isHere(path), "Would wait for the download of \(path)")
        try step()
        return try folder.read(path)
    }

    func write(_ data: Data, to path: String) throws {
        try step()
        try folder.write(data, to: path)
        if control.interruptAfterWrite.withLock({ $0 }) { throw Interruption() }
    }

    func add(_ file: URL, as path: String) throws {
        try step()
        try folder.add(file, as: path)
    }

    func delete(_ path: String) throws {
        try step()
        try folder.delete(path)
    }

    func url(of path: String) -> URL {
        precondition(isHere(path), "Would wait for the download of \(path)")
        return folder.url(of: path)
    }

    func cancel() { folder.cancel() }
}

/// A device with its own data, and the folder that it shares with others.
final class TestDevice {
    let library: TestLibrary
    let journal: Journal
    let sync: SyncWithFolder
    let control = TestSyncFolder.Control()

    init(library: TestLibrary? = nil, packages: (any PackageLibrary)? = nil) async throws {
        self.library = try library ?? TestLibrary()
        journal = try await self.library.openJournal()
        sync = try self.library.sync(journal, library: packages) { [control] in
            TestSyncFolder($0, control)
        }
    }

    var id: UUID { get throws { try library.store.read { try $0.install()!.id } } }

    func record(_ event: LogEntry.Event, _ files: [DeckFile] = [], at time: Int64) async throws {
        try await journal.record([event], files: files, at: moment(time))
    }

    @discardableResult
    func syncNow(at time: Int64 = 1_000) async -> SyncStatus {
        await sync.sync(at: moment(time)).status
    }
}

/// A temporary sync folder, which goes away with the test.
final class SharedFolder {
    let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory.appending(path: "sync-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: url) }

    var paths: [String] {
        get throws {
            try FileManager.default.subpathsOfDirectory(atPath: url.path)
                .filter { $0.hasSuffix(".jsonl") || $0.hasSuffix(".apkg") }.sorted()
        }
    }

    func text(_ path: String) throws -> String {
        try String(contentsOf: url.appending(path: path), encoding: .utf8)
    }

    func write(_ text: String, to path: String) throws {
        let file = url.appending(path: path)
        try FileManager.default.createDirectory(
            at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file)
    }

    /// Of all log files, without broken lines.
    var entries: [UUID] {
        get throws {
            try paths.filter { $0.hasSuffix(".jsonl") }.flatMap {
                try text($0).split(separator: "\n").compactMap { LogLine(String($0))?.id }
            }
        }
    }
}

func review(_ guid: String, _ grade: Grade = .good, deck: String = "A") -> LogEntry.Event {
    .review(CardID(deck: deck, guid: guid, number: 0), grade)
}

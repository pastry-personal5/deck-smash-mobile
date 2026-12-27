import Domain
import Foundation

/// Exchanges log entries and deck files with the sync folder. Everything it has to remember is in
/// the store, so a sync can stop anywhere and the next one repeats the rest.
///
/// Only one call may run at a time. Otherwise a sync with the old folder could mark entries as
/// published after a new one was chosen.
public struct SyncWithFolder: Sendable {
    public struct Outcome: Sendable {
        public let status: SyncStatus
        /// Whether decks, progress or settings may look different now.
        public let hasChanges: Bool
    }

    private let store: any Store
    private let library: any PackageLibrary
    private let journal: Journal
    private let bookmark: @Sendable (URL) throws -> Data
    private let open: @Sendable (_ bookmark: Data) throws -> any SyncFolder

    public init(
        store: any Store, library: any PackageLibrary, journal: Journal,
        bookmark: @escaping @Sendable (URL) throws -> Data,
        open: @escaping @Sendable (_ bookmark: Data) throws -> any SyncFolder
    ) {
        self.store = store
        self.library = library
        self.journal = journal
        self.bookmark = bookmark
        self.open = open
    }

    /// Makes a new install ID if there is none, or if a backup was restored to another device.
    /// iOS can be unable to name the device, which does not make it another one.
    public func prepare(device: UUID?) throws {
        try store.write { tables in
            var install = try tables.install() ?? Install(id: UUID(), device: device)
            if let old = install.device, let device, old != device { install.id = UUID() }
            install.device = device ?? install.device
            try tables.save(install)
        }
    }

    /// The status before the first sync.
    @concurrent
    public func status() async throws -> SyncStatus {
        try store.read { try status($0) }
    }

    /// Checks that these entries were written to or read from the selected folder.
    @concurrent
    public func arePublished(_ entries: Set<UUID>) async throws -> Bool {
        try store.read { try $0.arePublished(entries) }
    }

    private func status(_ tables: any StoreTables) throws -> SyncStatus {
        var status = SyncStatus()
        status.needsNewerApp = try tables.needNewerApp()
        guard let install = try tables.install(), install.folder != nil else { return status }
        status.access = .open
        status.folderName = install.folderName
        status.lastSync = install.lastSync
        status.broken = try tables.logFiles().map(\.broken).reduce(0, +)
        return status
    }

    /// Fills the folder with all that is known here, once its own entries were read.
    @concurrent
    public func choose(_ folder: URL) async throws {
        let bookmark = try bookmark(folder)
        try store.write { tables in
            guard var install = try tables.install() else { return }
            install.folder = bookmark
            install.folderName = folder.lastPathComponent
            install.isFolderRead = false
            install.lastSync = nil
            try tables.save(install)
            try tables.unpublishAll()
            try tables.save([LogFile]())
        }
    }

    @concurrent
    public func sync(at now: Moment) async -> Outcome {
        var status = SyncStatus()
        var hasChanges = false
        do {
            status = try store.read { try self.status($0) }
            guard var install = try store.read({ try $0.install() }), let bookmark = install.folder
            else { return Outcome(status: status, hasChanges: false) }

            let folder: any SyncFolder
            let files: [FolderFile]
            do {
                folder = try open(bookmark)
                files = try await list(folder)
            } catch  where !Task.isCancelled {
                status.access = .stopped
                return Outcome(status: status, hasChanges: false)
            }
            status.folderName = folder.name
            status.isInCloud = folder.isInCloud
            install.folderName = folder.name
            if let new = folder.newBookmark { install.folder = new }
            try store.write { [install] in try $0.save(install) }

            try await withTaskCancellationHandler {
                let logs = files.filter(\.isLog)
                let unread = try await read(
                    logs, in: folder, status: &status, hasChanges: &hasChanges)
                if !install.isFolderRead, unread.isEmpty {
                    install.isFolderRead = true
                    try store.write { [install] in try $0.save(install) }
                }
                if install.isFolderRead {
                    try publish(
                        as: install.id, to: folder, logs: logs, unread: unread, status: &status)
                }
                try await exchangePackages(
                    files, with: folder, isLogRead: unread.isEmpty, status: &status,
                    hasChanges: &hasChanges)
            } onCancel: {
                folder.cancel()
            }

            if !status.didFail, status.waiting == 0, status.withoutSpace.isEmpty {
                install.lastSync = now.time
                status.lastSync = now.time
                try store.write { [install] in try $0.save(install) }
            }
        } catch {
            // iOS ended the time in the background, or the user chose another folder.
            status.didFail = !Task.isCancelled
        }
        status.needsNewerApp =
            (try? store.read { try $0.needNewerApp() }) ?? status.needsNewerApp
        return Outcome(status: status, hasChanges: hasChanges)
    }

    /// Listing can wait for iCloud too, so cancelling must end it.
    private func list(_ folder: any SyncFolder) async throws -> [FolderFile] {
        try await withTaskCancellationHandler {
            try folder.files()
        } onCancel: {
            folder.cancel()
        }
    }

    // MARK: Log entries

    /// Reads the log files that changed. Returns the paths of those that could not be read.
    private func read(
        _ logs: [FolderFile], in folder: any SyncFolder, status: inout SyncStatus,
        hasChanges: inout Bool
    ) async throws -> Set<String> {
        let known = Dictionary(
            uniqueKeysWithValues: try store.read { try $0.logFiles() }.map { ($0.path, $0) })
        var files: [LogFile] = []
        var lines: [LogLine] = []
        var unread: Set<String> = []
        for log in logs {
            try Task.checkCancellation()
            let old = known[log.path]
            if let old, old.size == log.size, old.modified == log.modified {
                files.append(old)
                continue
            }
            guard log.isHere else {
                folder.download(log.path)
                status.waiting += 1
                unread.insert(log.path)
                if let old { files.append(old) }
                continue
            }
            do {
                let content = try folder.read(log.path)
                let parsed = content.data.split(separator: UInt8(ascii: "\n")).map {
                    String(bytes: $0, encoding: .utf8).flatMap(LogLine.init)
                }
                lines += parsed.compactMap(\.self)
                files.append(
                    LogFile(
                        path: log.path, size: content.size, modified: content.modified,
                        broken: parsed.count { $0 == nil }))
            } catch {
                status.didFail = true
                unread.insert(log.path)
                if let old { files.append(old) }
            }
        }
        try Task.checkCancellation()
        // All at once, because each merge with an import makes all decks again.
        if try await journal.merge(lines, from: files) { hasChanges = true }
        status.broken = files.map(\.broken).reduce(0, +)
        return unread
    }

    /// Adds the entries that the folder lacks to the log files of this install.
    private func publish(
        as install: UUID, to folder: any SyncFolder, logs: [FolderFile], unread: Set<String>,
        status: inout SyncStatus
    ) throws {
        let months = Dictionary(grouping: try store.read { try $0.unpublished() }) {
            Self.month(of: $0.time)
        }
        for (month, lines) in months.sorted(by: { $0.key < $1.key }) {
            try Task.checkCancellation()
            let old = logs.first { $0.isLog(of: install, month: month) }
            // Its entries wait for the next sync.
            if let old, unread.contains(old.path) { continue }
            // Read before, but iOS has removed it from this device since.
            if let old, !old.isHere {
                folder.download(old.path)
                status.waiting += 1
                continue
            }
            var data = try old.map { try folder.read($0.path).data } ?? Data()
            // A half-written last line must not swallow the next one.
            if let last = data.last, last != UInt8(ascii: "\n") { data.append(UInt8(ascii: "\n")) }
            for line in lines { data.append(contentsOf: Data("\(line.text)\n".utf8)) }
            try folder.write(data, to: old?.path ?? "log/\(install.uuidString)/\(month).jsonl")
            try store.write { try $0.setPublished(lines.map(\.id)) }
        }
    }

    /// In UTC, so that an entry has the same month on every device.
    private static func month(of time: Int64) -> String {
        let date = Date(timeIntervalSince1970: Double(time) / 1_000)
        return date.formatted(.iso8601.year().month())
    }

    // MARK: Deck files

    private func exchangePackages(
        _ files: [FolderFile], with folder: any SyncFolder, isLogRead: Bool,
        status: inout SyncStatus, hasChanges: inout Bool
    ) async throws {
        let inFolder = Dictionary(
            files.compactMap { file in file.hash.map { ($0, file) } }
        ) { first, _ in first }

        var present = try present()
        for package in present.state.inUse where !present.complete.contains(package.hash) {
            try Task.checkCancellation()
            guard let file = inFolder[package.hash] else {
                status.waiting += 1
                continue
            }
            guard file.isHere else {
                folder.download(file.path)
                status.waiting += 1
                continue
            }
            if await receive(file, as: package.hash, from: folder, status: &status) {
                hasChanges = true
            }
        }

        present = try self.present()
        for package in present.state.inUse
        where present.complete.contains(package.hash) && inFolder[package.hash] == nil {
            try Task.checkCancellation()
            try folder.add(
                library.url(of: package.hash), as: "packages/\(package.hash).apkg")
        }

        // An unread log file can hold an entry that brings a removed file back.
        guard isLogRead else { return }
        // Last, so that a replacement is in the folder before the old file goes.
        let unneeded = present.state.unneeded(withCards: present.complete)
        for file in files {
            guard let hash = file.hash, unneeded.contains(hash) else { continue }
            try Task.checkCancellation()
            try folder.delete(file.path)
        }
    }

    private struct Present {
        let state: LogState
        /// With their cards and their file.
        let complete: Set<String>
    }

    private func present() throws -> Present {
        let kept = try library.kept()
        return try store.read { tables in
            Present(
                state: LogState(try tables.changes()),
                complete: try tables.packagesWithCards().intersection(kept))
        }
    }
}

extension SyncWithFolder {
    /// Copies in one deck file. A bad one does not stop the others.
    fileprivate func receive(
        _ file: FolderFile, as hash: String, from folder: any SyncFolder, status: inout SyncStatus
    ) async -> Bool {
        do {
            let deckFile = try await library.open(folder.url(of: file.path))
            guard deckFile.hash == hash else { throw DeckFileError.damaged }
            try await journal.receive(deckFile)
            return true
        } catch DeckFileError.notEnoughSpace, StoreError.full {
            status.withoutSpace.insert(hash)
        } catch {
            // Anything but a refusal says nothing about the file.
            if error is DeckFileError { status.damaged.insert(hash) }
            status.didFail = true
        }
        return false
    }
}

import Application
import Foundation

/// A folder that the user picked, opened from its bookmark. Apple asks for file coordination here,
/// because iCloud works on the same files.
public final class PickedFolder: SyncFolder {
    public let newBookmark: Data?
    private let url: URL
    private let hasAccess: Bool
    /// Used by one thread at a time, except for `cancel`, which is allowed from any.
    private nonisolated(unsafe) let coordinator = NSFileCoordinator()

    public static func bookmark(of folder: URL) throws -> Data {
        let hasAccess = folder.startAccessingSecurityScopedResource()
        defer { if hasAccess { folder.stopAccessingSecurityScopedResource() } }
        return try folder.bookmarkData(options: .minimalBookmark)
    }

    public init(bookmark: Data) throws {
        var isStale = false
        url = try URL(resolvingBookmarkData: bookmark, bookmarkDataIsStale: &isStale)
        // A bookmark follows its folder into the trash.
        guard !url.pathComponents.contains(".Trash") else { throw CocoaError(.fileNoSuchFile) }
        hasAccess = url.startAccessingSecurityScopedResource()
        newBookmark = isStale ? try? url.bookmarkData(options: .minimalBookmark) : nil
    }

    deinit { if hasAccess { url.stopAccessingSecurityScopedResource() } }

    public var name: String { url.lastPathComponent }

    public var isInCloud: Bool { FileManager.default.isUbiquitousItem(at: url) }

    /// Looks only into folders of the app, because the user may have picked all of iCloud Drive.
    /// `log 2` counts too: iCloud makes it if two devices create `log` at the same moment.
    public func files() throws -> [FolderFile] {
        try coordinate(reading: url) { root in
            var files: [FolderFile] = []
            for folder in try Self.items(in: root) where folder.hasDirectoryPath {
                let name = folder.lastPathComponent
                if Self.isFolder(name, named: "packages") {
                    files += try Self.files(in: folder, path: name, type: ".apkg")
                } else if Self.isFolder(name, named: "log") {
                    for install in try Self.items(in: folder) where install.hasDirectoryPath {
                        let path = "\(name)/\(install.lastPathComponent)"
                        files += try Self.files(in: install, path: path, type: ".jsonl")
                    }
                }
            }
            return files.sorted { $0.path < $1.path }
        }
    }

    private static func isFolder(_ name: String, named original: String) -> Bool {
        name == original || name.hasPrefix("\(original) ")
    }

    private static func items(in folder: URL) throws -> [URL] {
        try FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.isDirectoryKey])
    }

    private static func files(in folder: URL, path: String, type: String) throws -> [FolderFile] {
        try items(in: folder).compactMap { url in
            var name = url.lastPathComponent
            // Older systems show `.name.icloud` for a file that is not downloaded. It must not look
            // absent, because this install would then write its log file anew.
            let isPlaceholder = name.hasPrefix(".") && name.hasSuffix(".icloud")
            if isPlaceholder { name = String(name.dropFirst().dropLast(".icloud".count)) }
            guard !name.hasPrefix("."), name.hasSuffix(type) else { return nil }
            let file = try Self.file(url, path: "\(path)/\(name)")
            guard isPlaceholder else { return file }
            return FolderFile(
                path: file.path, size: file.size, modified: file.modified, isHere: false)
        }
    }

    private static func file(_ url: URL, path: String) throws -> FolderFile {
        let values = try url.resourceValues(forKeys: [
            .fileSizeKey, .contentModificationDateKey, .ubiquitousItemDownloadingStatusKey,
        ])
        // Outside iCloud there is no status.
        let status = values.ubiquitousItemDownloadingStatus
        return FolderFile(
            path: path, size: values.fileSize ?? 0,
            modified: values.contentModificationDate ?? .distantPast,
            isHere: status == nil || status == .current)
    }

    public func download(_ path: String) {
        // If this fails, the file stays waiting and the next sync asks again.
        try? FileManager.default.startDownloadingUbiquitousItem(at: url(of: path))
    }

    public func read(_ path: String) throws -> FolderContent {
        try coordinate(reading: url(of: path)) { url in
            let file = try Self.file(url, path: path)
            return FolderContent(
                data: try Data(contentsOf: url), size: file.size, modified: file.modified)
        }
    }

    public func write(_ data: Data, to path: String) throws {
        try coordinate(writing: path, options: .forReplacing) { url in
            try data.write(to: url, options: .atomic)
        }
    }

    public func add(_ file: URL, as path: String) throws {
        // Copied elsewhere first, so that iCloud never sees half a file.
        let copy = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: copy) }
        try FileManager.default.copyItem(at: file, to: copy)
        try coordinate(writing: path, options: .forReplacing) { url in
            do {
                try FileManager.default.moveItem(at: copy, to: url)
            } catch CocoaError.fileWriteFileExists {
                // It has arrived meanwhile, and the same name means the same content.
            }
        }
    }

    public func delete(_ path: String) throws {
        try coordinate(writing: path, options: .forDeleting) { url in
            do {
                try FileManager.default.removeItem(at: url)
            } catch CocoaError.fileNoSuchFile {
                // Another device was faster.
            }
        }
    }

    public func url(of path: String) -> URL { url.appending(path: path) }

    public func cancel() { coordinator.cancel() }

    private func coordinate<T>(reading url: URL, _ body: (URL) throws -> T) throws -> T {
        var failure: NSError?
        var result: Result<T, any Error>?
        coordinator.coordinate(readingItemAt: url, error: &failure) { url in
            result = Result { try body(url) }
        }
        guard let result else { throw failure ?? CocoaError(.fileReadUnknown) }
        return try result.get()
    }

    private func coordinate(
        writing path: String, options: NSFileCoordinator.WritingOptions,
        _ body: (URL) throws -> Void
    ) throws {
        let url = url(of: path)
        if options != .forDeleting {
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        }
        var failure: NSError?
        var result: Result<Void, any Error>?
        coordinator.coordinate(writingItemAt: url, options: options, error: &failure) { url in
            result = Result { try body(url) }
        }
        guard let result else { throw failure ?? CocoaError(.fileWriteUnknown) }
        try result.get()
    }
}

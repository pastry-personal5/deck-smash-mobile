import CryptoKit
import Domain
import Foundation

/// An opened deck file. Its temporary copy is deleted when the reader is released.
public actor PackageReader {
    public nonisolated let contents: PackageContents
    /// SHA-256 of the file, in hexadecimal.
    public nonisolated let hash: String

    /// The temporary copy of the file.
    public nonisolated let copy: URL

    private let folder: TemporaryFolder
    private let archive: PackageArchive
    private let isLatest: Bool
    private let limits: PackageLimits
    /// Media name to name in the ZIP.
    private let media: [String: String]

    /// Throws `DeckFileError` if the file is refused.
    @concurrent
    public static func open(
        _ file: URL, limits: PackageLimits = PackageLimits(),
        temporaryFolder: URL = FileManager.default.temporaryDirectory
    ) async throws -> PackageReader {
        // Coordinated, so that iOS first downloads a file that is only in iCloud.
        nonisolated(unsafe) let coordinator = NSFileCoordinator()
        return try await withTaskCancellationHandler {
            var failure: NSError?
            var result: Result<PackageReader, any Error>?
            coordinator.coordinate(readingItemAt: file, error: &failure) { file in
                result = Result {
                    try read(file, limits: limits, temporaryFolder: temporaryFolder)
                }
            }
            guard let result else { throw failure ?? CocoaError(.fileReadUnknown) }
            return try result.get()
        } onCancel: {
            coordinator.cancel()  // Allowed from any thread.
        }
    }

    /// The same, but it blocks the caller until the file is read.
    static func read(
        _ file: URL, limits: PackageLimits = PackageLimits(), temporaryFolder: URL
    ) throws -> PackageReader {
        do {
            return try PackageReader(file, limits: limits, temporaryFolder: temporaryFolder)
        } catch let error as CocoaError where error.code == .fileWriteOutOfSpace {
            let size = try file.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
            throw DeckFileError.notEnoughSpace(needed: Int64(size + limits.database))
        }
    }

    private init(_ file: URL, limits: PackageLimits, temporaryFolder: URL) throws {
        folder = try TemporaryFolder(in: temporaryFolder)
        self.limits = limits
        copy = folder.url.appending(path: "package")
        try FileManager.default.copyItem(at: file, to: copy)
        hash = try Self.hash(of: copy)
        archive = try PackageArchive(url: copy, maxFiles: limits.files)

        let databaseName: String
        (databaseName, isLatest) = try Self.version(of: archive)
        media = try Self.media(in: archive, isLatest: isLatest, limits: limits)

        let database = folder.url.appending(path: "database")
        try Data().write(to: database)
        let output = try FileHandle(forWritingTo: database)
        defer { try? output.close() }
        try archive.unpack(databaseName, isZstd: isLatest, limit: limits.database) {
            try output.write(contentsOf: $0)
        }
        contents = try PackageDatabase.read(
            database, schema: isLatest ? .latest : .legacy, limits: limits)
        try FileManager.default.removeItem(at: database)
    }

    /// Nothing if the file is missing, damaged or over the size limit.
    public func media(named name: String) -> Data? {
        guard let entry = media[name] else { return nil }
        return try? archive.data(entry, isZstd: isLatest, limit: limits.mediaFile)
    }

    private static func hash(of file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hash = SHA256()
        while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty {
            hash.update(data: chunk)
        }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }

    /// Follows `meta`, because newer files also hold a decoy database for old apps.
    private static func version(
        of archive: PackageArchive
    ) throws -> (database: String, isLatest: Bool) {
        guard archive.contains("meta") else {
            if archive.contains("collection.anki21") { return ("collection.anki21", false) }
            guard archive.contains("collection.anki2") else { throw DeckFileError.notADeck }
            return ("collection.anki2", false)
        }
        switch try ProtobufMessage(archive.data("meta", isZstd: false, limit: 1_000)).number(1) {
        case 0: throw DeckFileError.damaged
        case 1: return ("collection.anki2", false)
        case 2: return ("collection.anki21", false)
        case 3: return ("collection.anki21b", true)
        default: throw DeckFileError.tooNew
        }
    }

    private static func media(
        in archive: PackageArchive, isLatest: Bool, limits: PackageLimits
    ) throws -> [String: String] {
        let data = try archive.data("media", isZstd: isLatest, limit: limits.mediaList)
        struct File {
            let entry, name: String
            var size: UInt64 = 0
        }
        let list: [File]
        if isLatest {
            list = try ProtobufMessage(data).all(1).enumerated().map { index, data in
                let file = try ProtobufMessage(data)
                return File(entry: String(index), name: try file.text(1), size: file.number(2))
            }
        } else {
            guard let names = try? JSONDecoder().decode([String: String].self, from: data) else {
                throw DeckFileError.damaged
            }
            list = names.sorted { $0.key < $1.key }.map { File(entry: $0.key, name: $0.value) }
        }
        var media: [String: String] = [:]
        for file in list where isPlainName(file.name) && media[file.name] == nil {
            guard file.size <= UInt64(limits.mediaFile),
                archive.fits(file.entry, isZstd: isLatest, limit: limits.mediaFile)
            else { throw DeckFileError.tooLarge }
            media[file.name] = file.entry
        }
        return media
    }

    private static func isPlainName(_ name: String) -> Bool {
        !["", ".", ".."].contains(name) && !name.contains { "/\\\0".contains($0) }
    }
}

private final class TemporaryFolder: Sendable {
    let url: URL

    init(in parent: URL) throws {
        url = parent.appending(path: "package-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    deinit { try? FileManager.default.removeItem(at: url) }
}

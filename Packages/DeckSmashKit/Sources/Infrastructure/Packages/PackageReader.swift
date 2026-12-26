import CryptoKit
import Domain
import Foundation

/// An opened deck file. Its temporary copy is deleted when the reader is released.
public final class PackageReader: Sendable {
    public let contents: PackageContents
    /// SHA-256 of the file, in hexadecimal.
    public let hash: String

    /// The temporary copy of the file.
    public let copy: URL

    private let folder: TemporaryFolder
    let media: MediaReader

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
        copy = folder.url.appending(path: "package")
        try FileManager.default.copyItem(at: file, to: copy)
        hash = try Self.hash(of: copy)
        media = try MediaReader(copy, limits: limits)
        let archive = try PackageArchive(url: copy, maxFiles: limits.files)
        let (databaseName, isLatest) = try archive.version()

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

    private static func hash(of file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        var hash = SHA256()
        while let chunk = try handle.read(upToCount: 1 << 20), !chunk.isEmpty {
            hash.update(data: chunk)
        }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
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

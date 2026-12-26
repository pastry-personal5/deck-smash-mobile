import Application
import Domain
import Foundation

/// Deck files, named by their hash. Left out of the iPhone's backup, because of their size.
public struct PackageFolder: PackageLibrary {
    private static let partial = "partial"
    private let folder: URL
    private let temporaryFolder: URL

    public init(
        _ folder: URL, temporaryFolder: URL = FileManager.default.temporaryDirectory
    ) throws {
        self.temporaryFolder = temporaryFolder
        var folder = folder
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try folder.setResourceValues(values)
        self.folder = folder
        for file in try files() where file.pathExtension == Self.partial {
            try FileManager.default.removeItem(at: file)
        }
    }

    public func open(_ file: URL) async throws -> DeckFile {
        let reader = try await PackageReader.open(file, temporaryFolder: temporaryFolder)
        return DeckFile(
            hash: reader.hash, contents: reader.contents, copy: reader.copy, owner: reader)
    }

    public func contents(of hash: String) throws -> PackageContents {
        let reader = try PackageReader.read(url(of: hash), temporaryFolder: temporaryFolder)
        guard reader.hash == hash else { throw DeckFileError.damaged }
        return reader.contents
    }

    public func media(of hash: String) -> PackageMedia {
        let reader = try? MediaReader(url(of: hash))
        return PackageMedia { await reader?.data(named: $0) }
    }

    /// Replaces a file with the same hash, which may be damaged.
    public func keep(_ file: DeckFile) throws {
        let partial = folder.appending(path: "\(UUID().uuidString).\(Self.partial)")
        do {
            try FileManager.default.copyItem(at: file.copy, to: partial)
            let handle = try FileHandle(forReadingFrom: partial)
            // On the disk before the log says that it is here. Opened for reading, because the copy
            // of a read-only file is read-only too.
            try handle.synchronize()
            try handle.close()
            // Replaces in one step, which `moveItem` cannot.
            guard rename(partial.path, url(of: file.hash).path) == 0 else {
                throw CocoaError(.fileWriteUnknown)
            }
        } catch {
            try? FileManager.default.removeItem(at: partial)
            if let error = error as? CocoaError, error.code == .fileWriteOutOfSpace {
                let size = try file.copy.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
                throw DeckFileError.notEnoughSpace(needed: Int64(size))
            }
            throw error
        }
    }

    public func delete(_ hash: String) throws {
        try FileManager.default.removeItem(at: url(of: hash))
    }

    public func kept() throws -> Set<String> {
        Set(
            try files().filter { $0.pathExtension == "apkg" }
                .map { $0.deletingPathExtension().lastPathComponent })
    }

    public func url(of hash: String) -> URL { folder.appending(path: "\(hash).apkg") }

    private func files() throws -> [URL] {
        try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)
    }
}

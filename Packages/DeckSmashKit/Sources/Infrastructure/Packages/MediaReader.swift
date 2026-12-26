import Domain
import Foundation

/// The media of a deck file, read one at a time when needed. An actor, because threads cannot share
/// an open ZIP.
actor MediaReader {
    private let archive: PackageArchive
    private let isLatest: Bool
    private let limits: PackageLimits
    /// Media name to name in the ZIP.
    private let files: [String: String]

    /// Throws `DeckFileError` if the file is refused.
    init(_ file: URL, limits: PackageLimits = PackageLimits()) throws {
        self.limits = limits
        archive = try PackageArchive(url: file, maxFiles: limits.files)
        isLatest = try archive.version().isLatest
        files = try Self.list(in: archive, isLatest: isLatest, limits: limits)
    }

    /// Nothing if the file is missing, damaged or over the size limit.
    func data(named name: String) -> Data? {
        guard let entry = files[name] else { return nil }
        return try? archive.data(entry, isZstd: isLatest, limit: limits.mediaFile)
    }

    private static func list(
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

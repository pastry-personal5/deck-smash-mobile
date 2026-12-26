import Domain
import Foundation

/// Keeps deck files. Each is known by the SHA-256 of its content.
public protocol PackageLibrary: Sendable {
    /// Reads any deck file from a temporary copy. Throws `DeckFileError` if it is refused.
    func open(_ file: URL) async throws -> DeckFile
    /// Reads a kept file again. Throws `DeckFileError` if its content has changed.
    func contents(of hash: String) throws -> PackageContents
    /// The media of a kept file, or none if the file is missing or damaged.
    func media(of hash: String) -> PackageMedia
    func keep(_ file: DeckFile) throws
    /// Where a kept file is.
    func url(of hash: String) -> URL
    func delete(_ hash: String) throws
    func kept() throws -> Set<String>
}

/// The sounds and images of one deck file.
public struct PackageMedia: Sendable {
    /// Nothing if the file is missing, damaged or over the size limit.
    public let data: @Sendable (_ name: String) async -> Data?

    public init(data: @escaping @Sendable (_ name: String) async -> Data?) { self.data = data }
}

/// A deck file that was read, but not kept yet.
public struct DeckFile: Sendable {
    public let hash: String
    public let contents: PackageContents
    /// The temporary copy that was read. The original may change or disappear.
    public let copy: URL
    /// Deletes the copy when it is released.
    private let owner: any Sendable

    public init(hash: String, contents: PackageContents, copy: URL, owner: any Sendable) {
        self.hash = hash
        self.contents = contents
        self.copy = copy
        self.owner = owner
    }
}

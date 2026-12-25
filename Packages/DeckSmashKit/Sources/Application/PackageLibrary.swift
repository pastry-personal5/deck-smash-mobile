import Domain
import Foundation

/// Keeps deck files. Each is known by the SHA-256 of its content.
public protocol PackageLibrary: Sendable {
    /// Reads any deck file from a temporary copy. Throws `DeckFileError` if it is refused.
    func open(_ file: URL) async throws -> DeckFile
    /// Reads a kept file again. Throws `DeckFileError` if its content has changed.
    func contents(of hash: String) throws -> PackageContents
    func keep(_ file: DeckFile) throws
    func delete(_ hash: String) throws
    func kept() throws -> Set<String>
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

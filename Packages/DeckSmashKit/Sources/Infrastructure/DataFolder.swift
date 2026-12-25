import Foundation

/// Where everything is stored.
public struct DataFolder: Sendable {
    public let url: URL
    public var database: URL { url.appending(path: "database.sqlite") }
    public var packages: URL { url.appending(path: "packages") }

    public init(_ url: URL) throws {
        self.url = url
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
    }

    /// Puts a damaged folder aside, beside the new one, and starts empty. Nothing is deleted.
    /// Release the store first. Returns where the old data is.
    @discardableResult
    public func startFresh() throws -> URL {
        let old = url.deletingLastPathComponent()
            .appending(path: "\(url.lastPathComponent)-damaged-\(UUID().uuidString)")
        try FileManager.default.moveItem(at: url, to: old)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return old
    }
}

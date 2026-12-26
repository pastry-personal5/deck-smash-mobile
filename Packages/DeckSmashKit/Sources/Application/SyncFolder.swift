import Foundation

/// The folder in iCloud Drive that the user picked. Paths are relative to it. Access lasts as long
/// as this is kept.
public protocol SyncFolder: Sendable {
    var name: String { get }
    /// Outside iCloud Drive, other devices cannot see it.
    var isInCloud: Bool { get }
    /// To save in place of the one that opened the folder.
    var newBookmark: Data? { get }

    /// The log files and deck files. Throws if access is lost.
    func files() throws -> [FolderFile]
    /// Asks iOS to download a file, and does not wait for it.
    func download(_ path: String)
    /// Only for files that are here. For others, it would block until they are.
    func read(_ path: String) throws -> FolderContent
    /// Replaces the file in one step, or creates it.
    func write(_ data: Data, to path: String) throws
    /// Copies a file into the folder, in one step.
    func add(_ file: URL, as path: String) throws
    func delete(_ path: String) throws
    func url(of path: String) -> URL
    /// Ends a call that is waiting. Allowed from any thread.
    func cancel()
}

public struct FolderFile: Equatable, Sendable {
    public let path: String
    public let size: Int
    public let modified: Date
    /// Whether its newest known version is on this device.
    public let isHere: Bool

    public init(path: String, size: Int, modified: Date, isHere: Bool) {
        self.path = path
        self.size = size
        self.modified = modified
        self.isHere = isHere
    }

    private var parts: [Substring] { path.split(separator: "/") }

    var isLog: Bool { path.hasSuffix(".jsonl") }

    /// Nothing if this is not a deck file with the name that sync gives it.
    var hash: String? {
        guard let name = parts.last, name.wholeMatch(of: /[0-9a-f]{64}\.apkg/) != nil else {
            return nil
        }
        return String(name.dropLast(5))
    }

    /// Wherever iCloud has put the folder of this install.
    func isLog(of install: UUID, month: String) -> Bool {
        parts.suffix(2) == [Substring(install.uuidString), Substring("\(month).jsonl")]
    }
}

public struct FolderContent: Sendable {
    public let data: Data
    /// Of exactly this content.
    public let size: Int
    public let modified: Date

    public init(data: Data, size: Int, modified: Date) {
        self.data = data
        self.size = size
        self.modified = modified
    }
}

/// A log file as it was when last read.
public struct LogFile: Equatable, Sendable {
    public let path: String
    public let size: Int
    public let modified: Date
    /// Lines that cannot be read.
    public let broken: Int

    public init(path: String, size: Int, modified: Date, broken: Int) {
        self.path = path
        self.size = size
        self.modified = modified
        self.broken = broken
    }
}

/// What this copy of the app knows about itself. The log cannot bring it back.
public struct Install: Equatable, Sendable {
    /// Names its folder of log files, which no other install writes.
    public var id: UUID
    public var device: UUID?
    /// The bookmark of the sync folder.
    public var folder: Data?
    public var folderName: String?
    /// Whether every log file was read once since the folder was picked. Before that, nobody knows
    /// which entries are there already.
    public var isFolderRead: Bool
    /// When a sync last left nothing waiting, in milliseconds since 1970.
    public var lastSync: Int64?

    public init(
        id: UUID, device: UUID?, folder: Data? = nil, folderName: String? = nil,
        isFolderRead: Bool = false, lastSync: Int64? = nil
    ) {
        self.id = id
        self.device = device
        self.folder = folder
        self.folderName = folderName
        self.isFolderRead = isFolderRead
        self.lastSync = lastSync
    }
}

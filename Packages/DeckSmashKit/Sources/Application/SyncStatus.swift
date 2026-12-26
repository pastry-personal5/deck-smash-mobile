public struct SyncStatus: Equatable, Sendable {
    public enum Access: Sendable {
        /// No sync folder was picked.
        case notSetUp
        /// The sync folder cannot be opened.
        case stopped
        case open
    }

    public var access = Access.notSetUp
    public var folderName: String?
    public var isInCloud = true
    /// When a sync last left nothing waiting, in milliseconds since 1970.
    public var lastSync: Int64?
    /// Something other than the access failed. The next sync tries again.
    public var didFail = false
    /// Files that iCloud has not delivered yet.
    public var waiting = 0
    /// Deck files that do not fit on this device, by hash.
    public var withoutSpace: Set<String> = []
    /// Deck files whose content in the folder is not what their name says, by hash.
    public var damaged: Set<String> = []
    /// Lines in the folder that cannot be read.
    public var broken = 0
    /// Another device wrote entries that this version does not know.
    public var needsNewerApp = false

    public init() {}
}

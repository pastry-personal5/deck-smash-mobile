/// The most a deck file may unpack to, in bytes. Chosen by the owner on 2026-12-26.
public struct PackageLimits: Sendable {
    public var database = 50_000_000
    public var mediaFile = 10_000_000
    public var mediaList = 5_000_000
    /// Each of the three JSON texts in a legacy database: note types, decks and deck options.
    public var legacySettings = 10_000_000
    /// Files in the ZIP.
    public var files = 20_000

    public init() {}
}

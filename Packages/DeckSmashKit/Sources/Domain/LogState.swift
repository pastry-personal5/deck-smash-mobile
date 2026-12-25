/// What all imports, removals and settings add up to, in whatever order they arrived.
public struct LogState: Sendable {
    public struct Package: Equatable, Sendable {
        public let hash: String
        public let file: String
        /// Of its latest import.
        public let stamp: Stamp
    }

    public struct Rename: Equatable, Sendable {
        let stamp: Stamp
        let names: [String: String]
    }

    public let settings: Settings
    /// In time order.
    public let renames: [Rename]
    /// When the newest change was made.
    public let latest: Int64?
    /// Imported, and not removed since.
    public let inUse: [Package]
    private let removed: [Package]

    /// Reviews are ignored.
    public init(_ entries: [LogEntry]) {
        var settings = Settings()
        var renames: [Rename] = []
        var imports: [String: Package] = [:]
        var removals: [String: Stamp] = [:]
        let entries = entries.sorted { $0.stamp < $1.stamp }
        for entry in entries {
            switch entry.event {
            case .review: break
            case .importPackage(let hash, let file, let names):
                imports[hash] = Package(hash: hash, file: file, stamp: entry.stamp)
                if !names.isEmpty { renames.append(Rename(stamp: entry.stamp, names: names)) }
            case .removePackage(let hash): removals[hash] = entry.stamp
            case .setting(let setting): settings.apply(setting)
            }
        }
        self.settings = settings
        self.renames = renames
        latest = entries.last?.moment.time
        let packages = imports.values.sorted { $0.stamp < $1.stamp }
        let isRemoved = { (package: Package) in
            removals[package.hash].map { $0 > package.stamp } ?? false
        }
        inUse = packages.filter { !isRemoved($0) }
        removed = packages.filter(isRemoved)
    }

    /// The packages to show. `withCards` are those whose cards are on this device. Removed
    /// packages stay until all others have their cards, or a replaced deck would disappear
    /// until its new file arrives.
    public func packages(withCards: Set<String>) -> [Package] {
        inUse.allSatisfy { withCards.contains($0.hash) } ? inUse : inUse + removed
    }

    /// The present name of a deck that had this name in an entry made at `stamp`.
    public func name(of deck: String, at stamp: Stamp) -> String {
        // If another deck had taken over the name by then, older renames are not about this one.
        let start = renames.lastIndex { $0.stamp <= stamp && $0.names.values.contains(deck) }
        return renames[(start.map { $0 + 1 } ?? 0)...].reduce(deck) { $1.names[$0] ?? $0 }
    }

    /// When a new review of this deck must be dated so that it is not taken for another deck.
    /// Nothing if its real time is right, as it is unless the clock is behind the last rename.
    public func correctedTime(forReviewOf deck: String, at time: Int64) -> Int64? {
        guard let last = renames.last, time <= last.stamp.time else { return nil }
        let after = last.stamp.time + 1
        let isWrong = name(of: deck, at: Stamp(time: time, id: "")) != deck
        return isWrong && name(of: deck, at: Stamp(time: after, id: "")) == deck ? after : nil
    }
}

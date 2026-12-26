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
    /// For each removed package, those imported in its place.
    private let replacements: [String: [String]]

    /// Reviews are ignored.
    public init(_ entries: [LogEntry]) {
        var settings = Settings()
        var renames: [Rename] = []
        var imports: [String: Package] = [:]
        var removals: [String: (stamp: Stamp, replacedBy: [String])] = [:]
        let entries = entries.sorted { $0.stamp < $1.stamp }
        for entry in entries {
            switch entry.event {
            case .review: break
            case .importPackage(let hash, let file, let names):
                imports[hash] = Package(hash: hash, file: file, stamp: entry.stamp)
                if !names.isEmpty { renames.append(Rename(stamp: entry.stamp, names: names)) }
            case .removePackage(let hash, let others): removals[hash] = (entry.stamp, others)
            case .setting(let setting): settings.apply(setting)
            }
        }
        self.settings = settings
        self.renames = renames
        latest = entries.last?.moment.time
        let packages = imports.values.sorted { $0.stamp < $1.stamp }
        let isRemoved = { (package: Package) in
            removals[package.hash].map { $0.stamp > package.stamp } ?? false
        }
        inUse = packages.filter { !isRemoved($0) }
        removed = packages.filter(isRemoved)
        replacements = removals.mapValues(\.replacedBy)
    }

    /// The packages to show. `withCards` are those whose cards are on this device. A replaced
    /// package stays until its replacement has cards, or the deck would disappear until then.
    public func packages(withCards: Set<String>) -> [Package] {
        inUse + removed.filter { isWaiting($0.hash, withCards: withCards) }
    }

    /// The removed packages that no deck waits for. One without an import entry is not among them,
    /// because its entry may still arrive.
    public func unneeded(withCards: Set<String>) -> Set<String> {
        Set(removed.map(\.hash).filter { !isWaiting($0, withCards: withCards) })
    }

    private func isWaiting(_ hash: String, withCards: Set<String>) -> Bool {
        !awaited(by: hash, withCards: withCards).isEmpty
    }

    /// The packages without cards that replace this removed one, directly or in turn.
    public func awaited(by hash: String, withCards: Set<String>) -> Set<String> {
        var awaited: Set<String> = []
        var seen: Set = [hash]
        var next = replacements[hash] ?? []
        while let other = next.popLast() {
            guard seen.insert(other).inserted, !withCards.contains(other) else { continue }
            // Without an import entry, that entry has not arrived yet.
            guard removed.contains(where: { $0.hash == other }) else {
                awaited.insert(other)
                continue
            }
            next += replacements[other] ?? []
        }
        return awaited
    }

    /// The present name of a deck that had this name in an entry made at `stamp`.
    public func name(of deck: String, at stamp: Stamp) -> String {
        // If another deck had taken over the name by then, older renames are not about this one.
        let start = renames.lastIndex { $0.stamp <= stamp && $0.names.values.contains(deck) }
        return renames[(start.map { $0 + 1 } ?? 0)...].reduce(deck) { $1.names[$0] ?? $0 }
    }

    /// Where a deck went that had this name when only the `known` renames were there. An old rename
    /// can arrive late and still counts, unless it was made before this deck took over the name.
    /// Nothing if it kept its name.
    public func newName(of deck: String, since known: [Rename]) -> String? {
        let start = known.last { $0.names.values.contains(deck) }?.stamp
        let new = renames.filter { rename in
            !known.contains(rename) && start.map { $0 < rename.stamp } ?? true
        }
        let name = new.reduce(deck) { $1.names[$0] ?? $0 }
        return name == deck ? nil : name
    }

    /// When a new review of this deck must be dated so that it is not taken for another deck.
    /// Nothing if its real time is right, as it is unless the clock is behind the last rename.
    public func correctedTime(forReviewOf deck: String, at time: Int64) -> Int64? {
        guard let last = renames.last, time <= last.stamp.time else { return nil }
        let after = last.stamp.time + 1
        let isWrong = name(of: deck, at: Stamp(time: time, id: "")) != deck
        return isWrong && name(of: deck, at: Stamp(time: after, id: "")) == deck ? after : nil
    }

    /// The last review that a new rename must be dated after. A later one of a deck whose name goes
    /// to another deck would be taken for that deck.
    public func lastReview(before names: [String: String], in reviews: [LogEntry]) -> Int64? {
        let given = Set(names.values)
        return reviews.filter { entry in
            guard case .review(let card, _) = entry.event, given.contains(card.deck) else {
                return false
            }
            let present = name(of: card.deck, at: entry.stamp)
            return names[present] ?? present != card.deck
        }.map(\.moment.time).max()
    }
}

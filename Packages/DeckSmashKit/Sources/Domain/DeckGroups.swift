/// Which decks and files can only be deleted together.
public struct DeckGroups: Sendable {
    public struct Group: Equatable, Sendable {
        public let decks: Set<String>
        /// By hash.
        public let files: Set<String>
        /// Whether one of the files replaces another and has not arrived. Nobody knows its decks.
        public let hasAwaitedFile: Bool
    }

    /// The decks of each file, by its hash.
    private let decks: [String: Set<String>]
    /// For each replaced file, the replacements that it still waits for.
    private let awaited: [String: Set<String>]

    public init(decks: [String: Set<String>], awaited: [String: Set<String>]) {
        self.decks = decks
        self.awaited = awaited
    }

    /// Everything that goes with these decks and files. Leaves out what does not exist any more.
    public func group(of start: Set<String>, files startFiles: Set<String> = []) -> Group {
        let allAwaited = awaited.values.reduce(into: Set()) { $0.formUnion($1) }
        var names = start.intersection(decks.values.reduce(into: Set()) { $0.formUnion($1) })
        var files = startFiles.intersection(allAwaited.union(decks.keys))
        while true {
            let size = names.count + files.count
            for (file, others) in decks
            where files.contains(file) || !others.isDisjoint(with: names) {
                files.insert(file)
                names.formUnion(others)
            }
            // A replaced file goes as soon as it waits for nothing, so both go together.
            for (file, others) in awaited
            where files.contains(file) || !others.isDisjoint(with: files) {
                files.insert(file)
                files.formUnion(others)
            }
            if names.count + files.count == size { break }
        }
        return Group(
            decks: names, files: files, hasAwaitedFile: !files.isDisjoint(with: allAwaited))
    }
}

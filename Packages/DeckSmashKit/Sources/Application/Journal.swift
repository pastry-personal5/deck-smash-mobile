import Domain

/// The only way to change anything. No change contains an `await`, so they run one at a time.
public actor Journal {
    private let store: any Store
    private let library: any PackageLibrary
    private let scheduler: any Scheduler

    private init(store: any Store, library: any PackageLibrary, scheduler: any Scheduler) {
        self.store = store
        self.library = library
        self.scheduler = scheduler
    }

    /// Repairs what a crash, an app update or a restored backup left behind.
    public static func open(
        store: any Store, library: any PackageLibrary, scheduler: any Scheduler
    ) async throws -> Journal {
        let journal = Journal(store: store, library: library, scheduler: scheduler)
        try await journal.refresh(rebuilding: store.read { try $0.needRebuild() })
        return journal
    }

    /// Records what the user did. `files` are those of the import events.
    @discardableResult
    public func record(
        _ events: [LogEntry.Event], files: [DeckFile] = [], at moment: Moment
    ) throws -> [LogLine] {
        let state = try store.read { LogState(try $0.changes()) }
        var latest = state.latest ?? 0
        var lines = try joiningRenames(of: events).map { event in
            var time = moment.time
            if case .review(let card, _) = event {
                if let corrected = state.correctedTime(forReviewOf: card.deck, at: time) {
                    // After the card's other reviews too, which keeps them in order.
                    let last = try store.read { try $0.reviews(of: card) }.last?.moment.time
                    time = max(corrected, (last ?? 0) + 1)
                }
            } else {
                if case .importPackage(_, _, let names) = event, !names.isEmpty {
                    let reviews = try store.read { try $0.reviews() }
                    latest = max(latest, state.lastReview(before: names, in: reviews) ?? 0)
                }
                // The latest change wins, so one made with a slow clock would do nothing.
                time = max(time, latest + 1)
                latest = time
            }
            let moment = Moment(time: time, offset: moment.offset)
            return try LogLine(LogEntry(moment: moment, event: event))
        }
        for removal in try removals(ofFilesReplacedBy: files, in: lines.compactMap(\.entry)) {
            latest += 1
            let moment = Moment(time: latest, offset: moment.offset)
            lines.append(try LogLine(LogEntry(moment: moment, event: removal)))
        }
        try update(adding: lines, files: files)
        return lines
    }

    /// Deletes the files of a group, unless more belongs to it by now. Then it returns the new
    /// group and changes nothing. Checked here, because a sync could come between a check and
    /// `record`.
    func remove(_ shown: DeckGroups.Group, at moment: Moment) throws -> DeckGroups.Group? {
        let group = try store.read {
            try DeckGroups($0).group(of: shown.decks, files: shown.files)
        }
        guard group.decks.isSubset(of: shown.decks), group.files.isSubset(of: shown.files) else {
            return group
        }
        // Another device can have deleted all of it.
        if !group.files.isEmpty {
            try record(group.files.sorted().map { .removePackage(hash: $0) }, at: moment)
        }
        return nil
    }

    /// An older package is replaced if new files hold every note of it, equally new or newer.
    private func removals(
        ofFilesReplacedBy files: [DeckFile], in entries: [LogEntry]
    ) throws -> [LogEntry.Event] {
        let imported = Set(
            entries.compactMap { entry in
                if case .importPackage(let hash, _, _) = entry.event { hash } else { nil }
            })
        guard !imported.isEmpty else { return [] }
        return try store.read { tables in
            let state = LogState(try tables.changes() + entries)
            let contents = Dictionary(files.map { ($0.hash, $0.contents) }) { first, _ in first }

            struct Key: Hashable { let deck, guid: String }
            var newest: [Key: (modified: Int64, hash: String)] = [:]
            for package in state.inUse where imported.contains(package.hash) {
                for note in contents[package.hash]?.deckNotes ?? [] {
                    let deck = state.name(of: note.deck, at: package.stamp)
                    let key = Key(deck: deck, guid: note.guid)
                    // At the same age, the later import wins.
                    if let other = newest[key], other.modified > note.modified { continue }
                    newest[key] = (note.modified, package.hash)
                }
            }

            return try state.inUse.filter { !imported.contains($0.hash) }.compactMap { package in
                let notes = try tables.notes(in: package.hash)
                var winners: Set<String> = []
                for note in notes {
                    let deck = state.name(of: note.deck, at: package.stamp)
                    guard let new = newest[Key(deck: deck, guid: note.guid)],
                        new.modified >= note.modified
                    else { return nil }
                    winners.insert(new.hash)
                }
                // Without cards here, nobody knows what it holds.
                guard !winners.isEmpty else { return nil }
                return .removePackage(hash: package.hash, replacedBy: winners.sorted())
            }
        }
    }

    /// Renames of files imported together apply at once, so the first import holds all of them.
    private func joiningRenames(of events: [LogEntry.Event]) -> [LogEntry.Event] {
        var names: [String: String] = [:]
        for case .importPackage(_, _, let renamed) in events {
            names.merge(renamed) { first, _ in first }
        }
        return events.map { event in
            guard case .importPackage(let hash, let file, _) = event else { return event }
            defer { names = [:] }
            return .importPackage(hash: hash, file: file, renamed: names)
        }
    }

    /// Adds entries from another device. Known ones change nothing. Returns whether any was new.
    @discardableResult
    public func merge(_ lines: [LogLine]) throws -> Bool {
        try update(adding: lines)
    }

    /// Adds entries of the sync folder. Remembers that they are there, and which files were read.
    func merge(_ lines: [LogLine], from logFiles: [LogFile]) throws -> Bool {
        try update(adding: lines) { tables in
            try tables.setPublished(lines.map(\.id))
            try tables.save(logFiles)
        }
    }

    /// Adds a file that an import entry was waiting for.
    public func receive(_ file: DeckFile) throws {
        try update(files: [file])
    }

    /// Makes every table again from the log and the kept files. Cards whose file is missing
    /// disappear until it arrives.
    public func rebuild() throws {
        try refresh(rebuilding: true)
    }

    private func refresh(rebuilding: Bool) throws {
        let kept = try library.kept()
        let missing = try store.read { tables in
            let saved = rebuilding ? [] : try tables.packagesWithCards()
            return LogState(try tables.changes()).packages(withCards: saved).map(\.hash)
                .filter { !saved.contains($0) }
        }
        // shortcut: holds all decks in memory at once, read them in groups if libraries get large
        var contents: [String: PackageContents] = [:]
        for hash in missing where kept.contains(hash) {
            do {
                contents[hash] = try library.contents(of: hash)
            } catch DeckFileError.notEnoughSpace(let needed) {
                throw DeckFileError.notEnoughSpace(needed: needed)
            } catch is DeckFileError {
                // Damaged since it was kept. It counts as waiting.
            }
        }
        try update(contents: contents, refreshing: true, rebuilding: rebuilding)
    }

    @discardableResult
    private func update(
        adding lines: [LogLine] = [], files: [DeckFile] = [],
        contents: [String: PackageContents] = [:], refreshing: Bool = false,
        rebuilding: Bool = false, also: (any StoreTables) throws -> Void = { _ in }
    ) throws -> Bool {
        // Files are saved before their entries, and deleted after them.
        for file in files { try library.keep(file) }
        let kept = try library.kept()

        let (hasNew, shown): (Bool, Set<String>?) = try store.write { tables in
            let before = LogState(try tables.changes())
            if rebuilding { try tables.reset() }
            let new = try lines.filter { try tables.add($0) }
            let added = new.compactMap(\.entry)
            try also(tables)
            let state = LogState(try tables.changes())

            let isRenamed = state.renames != before.renames
            if isRenamed { try tables.deleteReviews() }
            try save(
                reviews: rebuilding || isRenamed ? try tables.reviews() : added, state: state,
                in: tables)

            guard refreshing || !files.isEmpty || added.contains(where: \.isChange) else {
                return (!new.isEmpty, nil)
            }
            for (hash, contents) in contents { try tables.save(contents, of: hash) }
            for file in files { try tables.save(file.contents, of: file.hash) }
            let saved = try tables.packagesWithCards()
            // A removed package without cards has nothing to show, and its file may never come.
            let packages = state.packages(withCards: saved)
                .filter { saved.contains($0.hash) || state.inUse.contains($0) }
            try tables.show(packages, onDevice: kept, state: state)
            return (!new.isEmpty, Set(packages.map(\.hash)))
        }
        // The change is saved. A file that cannot be deleted now goes at the next start.
        if let shown { for hash in kept.subtracting(shown) { try? library.delete(hash) } }
        return hasNew
    }

    /// Saves the reviews among these entries, and the new schedules of their cards.
    private func save(
        reviews entries: [LogEntry], state: LogState, in tables: any StoreTables
    ) throws {
        var graded: Set<CardID> = []
        for entry in entries {
            guard case .review(let card, let grade) = entry.event else { continue }
            let deck = state.name(of: card.deck, at: entry.stamp)
            let id = CardID(deck: deck, guid: card.guid, number: card.number)
            try tables.save(Review(id: entry.id, card: id, moment: entry.moment, grade: grade))
            graded.insert(id)
        }
        // From all reviews, because a new one can lie before others.
        for card in graded {
            if let schedule = try scheduler.schedule(tables.reviews(of: card)) {
                try tables.save(schedule, of: card)
            }
        }
    }
}

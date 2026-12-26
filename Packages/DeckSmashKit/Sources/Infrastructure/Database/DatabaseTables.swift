import Application
import Domain
import Foundation
import GRDB

struct DatabaseTables: StoreTables {
    /// Raise this when a rebuildable table changes, when the app can apply a new kind of entry, or
    /// when a schedule or a sibling key comes out differently. That includes a new version of the
    /// scheduling library. Saved values would otherwise stay as the old app made them.
    static let version = 3
    /// Separates fields, as in Anki. The reader splits at it, so no field contains it.
    private static let separator = "\u{1F}"

    private static let schema = """
        -- What each package holds. All packages in use, whether their notes win or not.
        CREATE TABLE package_saved (package TEXT PRIMARY KEY NOT NULL);
        CREATE TABLE package_deck (
            package TEXT NOT NULL, name TEXT NOT NULL, autoplay INTEGER NOT NULL,
            deck TEXT, -- its present name
            PRIMARY KEY (package, name)
        );
        CREATE TABLE package_card (
            package TEXT NOT NULL, position INTEGER NOT NULL, deck_name TEXT NOT NULL,
            note INTEGER NOT NULL, number INTEGER NOT NULL,
            PRIMARY KEY (package, position)
        );
        CREATE TABLE note_type (
            package TEXT NOT NULL, id INTEGER NOT NULL, json TEXT NOT NULL,
            PRIMARY KEY (package, id)
        );
        CREATE TABLE note (
            package TEXT NOT NULL, id INTEGER NOT NULL, guid TEXT NOT NULL,
            note_type INTEGER NOT NULL, modified INTEGER NOT NULL, fields TEXT NOT NULL,
            PRIMARY KEY (package, id)
        );

        -- What the user sees.
        CREATE TABLE package (
            hash TEXT PRIMARY KEY NOT NULL, file TEXT NOT NULL,
            time INTEGER NOT NULL, entry TEXT NOT NULL, -- of its latest import
            is_on_device INTEGER NOT NULL
        );
        CREATE TABLE deck (name TEXT PRIMARY KEY NOT NULL, autoplay INTEGER NOT NULL);
        CREATE TABLE card (
            deck TEXT NOT NULL, guid TEXT NOT NULL, number INTEGER NOT NULL,
            position INTEGER NOT NULL, package TEXT NOT NULL, note INTEGER NOT NULL,
            sibling TEXT NOT NULL,
            PRIMARY KEY (deck, guid, number)
        );
        CREATE INDEX card_position ON card (deck, position);
        CREATE TABLE review (
            entry TEXT PRIMARY KEY NOT NULL, deck TEXT NOT NULL, guid TEXT NOT NULL,
            number INTEGER NOT NULL, time INTEGER NOT NULL, utc_offset INTEGER NOT NULL,
            grade INTEGER NOT NULL
        );
        CREATE INDEX review_card ON review (deck, guid, number);
        -- Every graded card, also without its deck. Days are those of StudyDay.
        CREATE TABLE schedule (
            deck TEXT NOT NULL, guid TEXT NOT NULL, number INTEGER NOT NULL,
            learning_until INTEGER, due_day INTEGER, -- one of the two
            started_day INTEGER NOT NULL, studied_day INTEGER NOT NULL,
            PRIMARY KEY (deck, guid, number)
        );
        CREATE TABLE log_file (
            path TEXT PRIMARY KEY NOT NULL, size INTEGER NOT NULL, modified REAL NOT NULL,
            broken INTEGER NOT NULL
        );
        PRAGMA user_version = \(Self.version);
        """

    let database: Database

    func run(_ sql: String, _ arguments: StatementArguments = []) throws {
        try database.cachedStatement(sql: sql).execute(arguments: arguments)
    }

    // MARK: The log

    func add(_ line: LogLine) throws -> Bool {
        try run(
            """
            INSERT INTO log (id, time, kind, line) VALUES (?, ?, ?, ?) ON CONFLICT (id) DO NOTHING
            """,
            [line.id.uuidString, line.time, line.kind, line.text])
        return database.changesCount > 0
    }

    func changes() throws -> [LogEntry] { try entries("kind <> 'review'") }

    func reviews() throws -> [LogEntry] { try entries("kind = 'review'") }

    private func entries(_ condition: String) throws -> [LogEntry] {
        try String.fetchCursor(
            database, sql: "SELECT line FROM log WHERE \(condition)"
        ).compactMap { LogLine($0)?.entry }.reduce(into: []) { $0.append($1) }
    }

    func needNewerApp() throws -> Bool {
        let others = try String.fetchCursor(
            database, sql: "SELECT line FROM log WHERE kind <> 'review'")
        while let line = try others.next() {
            if LogLine(line)?.entry == nil { return true }
        }
        return try Bool.fetchOne(
            database,
            sql: """
                SELECT EXISTS (SELECT 1 FROM log WHERE kind = 'review' AND json_valid(line)
                    AND json_extract(line, '$.v') <> 1)
                """) ?? false
    }

    // MARK: Tables made from the log and the packages

    func needRebuild() throws -> Bool {
        try Int.fetchOne(database, sql: "PRAGMA user_version") != Self.version
    }

    func reset() throws {
        let names = try String.fetchAll(
            database,
            sql: """
                SELECT name FROM sqlite_master WHERE type = 'table'
                AND name NOT IN ('log', 'install', 'grdb_migrations') AND name NOT LIKE 'sqlite_%'
                """)
        for name in names {
            try database.execute(sql: "DROP TABLE \(name.quotedDatabaseIdentifier)")
        }
        try database.execute(sql: Self.schema)
    }

    func save(_ contents: PackageContents, of package: String) throws {
        try deleteContents("= ?", [package])
        try run("INSERT INTO package_saved VALUES (?)", [package])
        for deck in contents.decks {
            try run(
                "INSERT INTO package_deck VALUES (?, ?, ?, NULL)",
                [package, deck.name, deck.autoplay])
        }
        for (position, card) in contents.cards.enumerated() {
            try run(
                "INSERT INTO package_card VALUES (?, ?, ?, ?, ?)",
                [package, position, card.deck, card.noteID, card.number])
        }
        for type in contents.noteTypes {
            // swiftlint:disable:next optional_data_string_conversion
            let json = String(decoding: try JSONEncoder().encode(type), as: UTF8.self)
            try run("INSERT INTO note_type VALUES (?, ?, ?)", [package, type.id, json])
        }
        for note in contents.notes {
            try run(
                "INSERT INTO note VALUES (?, ?, ?, ?, ?, ?)",
                [
                    package, note.id, note.guid, note.noteTypeID, note.modified,
                    note.fields.joined(separator: Self.separator),
                ])
        }
    }

    private func deleteContents(_ condition: String, _ arguments: StatementArguments) throws {
        for table in ["package_saved", "package_deck", "package_card", "note_type", "note"] {
            try run("DELETE FROM \(table) WHERE package \(condition)", arguments)
        }
    }

    func packagesWithCards() throws -> Set<String> {
        try String.fetchSet(database, sql: "SELECT package FROM package_saved")
    }

    func notes(in package: String) throws -> [DeckNote] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT DISTINCT deck_name, guid, modified FROM package_card
                JOIN note ON note.package = package_card.package AND id = note
                WHERE package_card.package = ?
                """, arguments: [package]
        ).map { DeckNote(deck: $0["deck_name"], guid: $0["guid"], modified: $0["modified"]) }
    }

    func save(_ review: Review) throws {
        try run(
            "INSERT INTO review VALUES (?, ?, ?, ?, ?, ?, ?)",
            [
                review.id.uuidString, review.card.deck, review.card.guid, review.card.number,
                review.moment.time, review.moment.offset, review.grade.rawValue,
            ])
    }

    func save(_ schedule: Schedule, of card: CardID) throws {
        var until: Int64?
        var due: Int?
        switch schedule.state {
        case .learning(let time): until = time
        case .review(let day): due = day.number
        }
        try run(
            "INSERT OR REPLACE INTO schedule VALUES (?, ?, ?, ?, ?, ?, ?)",
            [
                card.deck, card.guid, card.number, until, due, schedule.started.number,
                schedule.studied.number,
            ])
    }

    func deleteReviews() throws {
        try run("DELETE FROM review")
        try run("DELETE FROM schedule")
    }

    func show(_ packages: [LogState.Package], onDevice: Set<String>, state: LogState) throws {
        try run("DELETE FROM package")
        for package in packages {
            try run(
                "INSERT INTO package VALUES (?, ?, ?, ?, ?)",
                [
                    package.hash, package.file, package.stamp.time, package.stamp.id,
                    onDevice.contains(package.hash),
                ])
            let names = try String.fetchAll(
                database, sql: "SELECT name FROM package_deck WHERE package = ?",
                arguments: [package.hash])
            for name in names {
                try run(
                    "UPDATE package_deck SET deck = ? WHERE package = ? AND name = ?",
                    [state.name(of: name, at: package.stamp), package.hash, name])
            }
        }
        try deleteContents("NOT IN (SELECT hash FROM package)", [])

        try run("DELETE FROM deck")
        try run(
            """
            INSERT INTO deck SELECT deck, autoplay FROM (
                SELECT deck, autoplay, row_number() OVER (
                    PARTITION BY deck ORDER BY time DESC, entry DESC, name
                ) AS place
                FROM package_deck JOIN package ON hash = package
            ) WHERE place = 1
            """)

        // All cards of the winning note share first place. Two notes of one package compete only if
        // they have the same guid and a rename put their decks together.
        try run("DELETE FROM card")
        try run(
            """
            INSERT INTO card SELECT deck, guid, number,
                row_number() OVER (PARTITION BY deck ORDER BY position, time, entry),
                package, note, ''
            FROM (
                SELECT package_deck.deck, guid, number, position, time, entry, note.package,
                    note.id AS note, dense_rank() OVER (
                        PARTITION BY package_deck.deck, guid
                        ORDER BY modified DESC, time DESC, entry DESC, note.id DESC
                    ) AS place
                FROM package_card
                JOIN package ON hash = package_card.package
                JOIN package_deck
                    ON package_deck.package = package_card.package AND name = deck_name
                JOIN note ON note.package = package_card.package AND note.id = package_card.note
            ) WHERE place = 1
            """)
        try saveSiblings()
    }

    private func saveSiblings() throws {
        let notes = try Row.fetchAll(
            database,
            sql: """
                SELECT DISTINCT deck, card.guid, fields FROM card
                JOIN note ON note.package = card.package AND note.id = card.note
                """)
        var siblings: [String: Sibling] = [:]
        for note in notes {
            let deck: String = note["deck"]
            let guid: String = note["guid"]
            let fields: String = note["fields"]
            let sibling = siblings[deck] ?? Sibling(deck: deck)
            siblings[deck] = sibling
            let first = fields.prefix { String($0) != Self.separator }
            try run(
                "UPDATE card SET sibling = ? WHERE deck = ? AND guid = ?",
                [sibling.key(guid: guid, firstField: String(first)), deck, guid])
        }
    }
}

// MARK: Reading

extension DatabaseTables {
    func packages() throws -> [PackageStatus] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT hash, file, is_on_device, package IS NOT NULL AS has_cards
                FROM package LEFT JOIN package_saved ON package_saved.package = hash
                ORDER BY time, entry
                """
        ).map {
            PackageStatus(
                hash: $0["hash"], file: $0["file"], isOnDevice: $0["is_on_device"],
                hasCards: $0["has_cards"])
        }
    }

    func decks() throws -> [Deck] {
        try Row.fetchAll(database, sql: "SELECT name, autoplay FROM deck ORDER BY name")
            .map { Deck(name: $0["name"], autoplay: $0["autoplay"]) }
    }

    func deckNames() throws -> [String: Set<String>] {
        try Row.fetchAll(
            database, sql: "SELECT hash, deck FROM package JOIN package_deck ON package = hash"
        ).reduce(into: [:]) { $0[$1["hash"], default: []].insert($1["deck"]) }
    }

    func gradedCards() throws -> Set<CardID> {
        Set(
            try Row.fetchAll(database, sql: "SELECT deck, guid, number FROM schedule")
                .map { CardID(deck: $0["deck"], guid: $0["guid"], number: $0["number"]) })
    }

    func cards(in deck: String) throws -> [DeckCard] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT guid, number, package, note, sibling, learning_until, due_day, started_day,
                    studied_day
                FROM card LEFT JOIN schedule USING (deck, guid, number)
                WHERE deck = ? ORDER BY position
                """, arguments: [deck]
        ).map {
            DeckCard(
                id: CardID(deck: deck, guid: $0["guid"], number: $0["number"]),
                package: $0["package"], noteID: $0["note"], sibling: $0["sibling"],
                schedule: Self.schedule($0))
        }
    }

    /// Nothing for a new card.
    private static func schedule(_ row: Row) -> Schedule? {
        let until: Int64? = row["learning_until"]
        let due: Int? = row["due_day"]
        let state =
            until.map(Schedule.State.learning)
            ?? due.map { .review(due: StudyDay(number: $0)) }
        return state.map {
            Schedule(
                state: $0, started: StudyDay(number: row["started_day"]),
                studied: StudyDay(number: row["studied_day"]))
        }
    }

    func studied(on days: ClosedRange<StudyDay>) throws -> StudiedToday {
        let days: StatementArguments = [days.lowerBound.number, days.upperBound.number]
        return StudiedToday(
            started: try String.fetchAll(
                database, sql: "SELECT deck FROM schedule WHERE started_day BETWEEN ? AND ?",
                arguments: days
            ).reduce(into: [:]) { $0[$1, default: 0] += 1 },
            siblings: try String.fetchSet(
                database,
                sql: """
                    SELECT sibling FROM schedule JOIN card USING (deck, guid, number)
                    WHERE studied_day BETWEEN ? AND ?
                    """, arguments: days))
    }

    func note(of card: DeckCard) throws -> (note: Note, type: NoteType)? {
        try Row.fetchOne(
            database,
            sql: """
                SELECT guid, note_type, modified, fields, json FROM note
                JOIN note_type ON note_type.package = note.package AND note_type.id = note_type
                WHERE note.package = ? AND note.id = ?
                """, arguments: [card.package, card.noteID]
        ).map { row in
            let fields: String = row["fields"]
            let json: String = row["json"]
            let note = Note(
                id: card.noteID, guid: row["guid"], noteTypeID: row["note_type"],
                modified: row["modified"], fields: fields.components(separatedBy: Self.separator))
            return (note, try JSONDecoder().decode(NoteType.self, from: Data(json.utf8)))
        }
    }

    func reviews(of card: CardID) throws -> [Review] {
        try Row.fetchAll(
            database,
            sql: """
                SELECT entry, time, utc_offset, grade FROM review
                WHERE deck = ? AND guid = ? AND number = ? ORDER BY time, entry
                """, arguments: [card.deck, card.guid, card.number]
        ).compactMap { row in
            guard let id = UUID(uuidString: row["entry"]), let grade = Grade(rawValue: row["grade"])
            else { return nil }
            return Review(
                id: id, card: card,
                moment: Moment(time: row["time"], offset: row["utc_offset"]), grade: grade)
        }
    }
}

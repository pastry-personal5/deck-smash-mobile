import Domain
import Foundation
import GRDB

/// Reads the SQLite database inside a package. The file comes from a stranger, so nothing about
/// it is taken for granted: a wrong value must refuse the file, never crash the app.
struct PackageDatabase {
    enum Schema: Int {
        case legacy = 11
        case latest = 18

        var tables: [String] {
            let shared = ["col", "notes", "cards", "revlog"]
            guard self == .latest else { return shared }
            return shared + ["decks", "deck_config", "notetypes", "fields", "templates"]
        }
    }

    private let database: Database
    private let limits: PackageLimits

    /// `url` must be a temporary copy, because this changes it.
    static func read(
        _ url: URL, schema: Schema, limits: PackageLimits
    ) throws -> PackageContents {
        // The latest version uses a write-ahead log, which SQLite cannot open read-only on its
        // own. Exports have an empty log, so mark the file as not using one.
        let handle = try FileHandle(forUpdating: url)
        try handle.seek(toOffset: 18)
        try handle.write(contentsOf: Data([1, 1]))
        try handle.close()

        var configuration = Configuration()
        configuration.readonly = true
        configuration.prepareDatabase { database in
            // Anki's own sort rule. Queries on names fail without it.
            database.add(
                collation: DatabaseCollation("unicase") { $0.caseInsensitiveCompare($1) })
            // Sorting in memory, because a full disk would otherwise look like a damaged file.
            try database.execute(
                sql: """
                    PRAGMA trusted_schema = OFF; PRAGMA ignore_check_constraints = ON;
                    PRAGMA temp_store = MEMORY
                    """)
        }
        do {
            return try DatabaseQueue(path: url.path, configuration: configuration).read {
                try PackageDatabase(database: $0, limits: limits).contents(schema)
            }
        } catch let error where error is DatabaseError || error is DecodingError {
            throw DeckFileError.damaged
        }
    }

    private func contents(_ schema: Schema) throws -> PackageContents {
        try checkTables(schema.tables)
        let version: Int = try value(first("SELECT ver FROM col"), 0)
        guard version == schema.rawValue else {
            throw version > schema.rawValue ? DeckFileError.tooNew : .damaged
        }
        let (decks, noteTypes) =
            schema == .legacy
            ? (try legacyDecks(), try legacyNoteTypes())
            : (try latestDecks(), try latestNoteTypes())

        let notes = try notes(types: noteTypes)
        let (cards, hasGrades) = try cards(notes: notes, noteTypes: noteTypes, decks: decks)
        let usedDecks = Set(cards.map(\.deck))
        let usedTypes = Set(notes.map(\.noteTypeID))
        return PackageContents(
            // Two decks can share a name. The lower ID wins, so that every device picks the same.
            decks: Dictionary(
                decks.sorted { $0.key < $1.key }.map { ($1.name, $1) }
            ) { first, _ in first }.values
                .filter { usedDecks.contains($0.name) }.sorted { $0.name < $1.name },
            noteTypes: noteTypes.values
                .filter { usedTypes.contains($0.id) }.sorted { $0.id < $1.id },
            notes: notes,
            cards: cards,
            hasProgress: try hasGrades || Row.fetchOne(database, sql: "SELECT 1 FROM revlog") != nil
        )
    }

    /// Accepts only real tables. Views, virtual tables and calculated columns run code from the
    /// file, which could take endless time or memory.
    private func checkTables(_ tables: [String]) throws {
        for table in tables {
            let isReal = try Row.fetchOne(
                database,
                sql: """
                    SELECT 1 FROM sqlite_master
                    WHERE name = ?1 AND type = 'table' AND rootpage > 0
                    AND NOT EXISTS (SELECT 1 FROM pragma_table_xinfo(?1) WHERE hidden <> 0)
                    """, arguments: [table])
            guard isReal != nil,
                // Finds damage, such as pages used twice to make a small file look huge.
                try value(first("PRAGMA quick_check('\(table)')"), 0) == "ok"
            else { throw DeckFileError.damaged }
        }
    }

    // MARK: Notes and cards

    private func notes(types: [Int64: NoteType]) throws -> [Note] {
        try rows("SELECT id, guid, mid, mod, flds FROM notes ORDER BY id") { row in
            let typeID: Int64 = try value(row, 2)
            let text: String = try value(row, 4)
            // Checked before splitting, because millions of empty fields need gigabytes of memory.
            guard types[typeID]?.fields.count == text.utf8.count(where: { $0 == 0x1F }) + 1 else {
                throw DeckFileError.damaged
            }
            return Note(
                id: try value(row, 0), guid: try value(row, 1), noteTypeID: typeID,
                modified: try value(row, 3), fields: text.components(separatedBy: "\u{1F}"))
        }
    }

    /// New cards by position, then cards with progress. `odid` and `odue` hold the real deck and
    /// position of a card in a filtered deck.
    private func cards(
        notes: [Note], noteTypes: [Int64: NoteType], decks: [Int64: Deck]
    ) throws -> (cards: [Card], hasGrades: Bool) {
        // A stranger's table can lack the primary key that keeps IDs unique.
        let types = try Dictionary(notes.map { ($0.id, $0.noteTypeID) }) { _, _ in
            throw DeckFileError.damaged
        }
        var hasGrades = false
        let cards = try rows(
            """
            SELECT nid, CASE odid WHEN 0 THEN did ELSE odid END, ord, type FROM cards
            ORDER BY type <> 0,
                CASE WHEN type <> 0 THEN id WHEN odid <> 0 THEN odue ELSE due END, nid, ord
            """
        ) { row in
            let noteID: Int64 = try value(row, 0)
            let number: Int = try value(row, 2)
            guard let deck = decks[try value(row, 1)],
                let type = types[noteID].flatMap({ noteTypes[$0] }),
                // Cloze numbers have no template to limit them, and the app adds 1 to them.
                (0...Int(Int32.max)).contains(number),
                type.isCloze ? !type.templates.isEmpty : number < type.templates.count
            else { throw DeckFileError.damaged }
            if try value(row, 3) != 0 { hasGrades = true }
            return Card(deck: deck.name, noteID: noteID, number: number)
        }
        // Notes may share a guid, but not in the same deck, where only one of them would be shown.
        let guids = Dictionary(notes.map { ($0.id, $0.guid) }) { first, _ in first }
        var owners: [[String]: Int64] = [:]
        for card in cards {
            let owner = owners.updateValue(
                card.noteID, forKey: [card.deck, guids[card.noteID] ?? ""])
            guard owner ?? card.noteID == card.noteID else { throw DeckFileError.damaged }
        }
        guard Set(cards.map { [$0.noteID, Int64($0.number)] }).count == cards.count else {
            throw DeckFileError.damaged
        }
        return (cards, hasGrades)
    }

    // MARK: Legacy decks and note types, as JSON

    // Names are composed, because Swift finds both spellings of a Korean name equal, but SQLite
    // does not.

    private func legacyDecks() throws -> [Int64: Deck] {
        struct Options: Decodable { let autoplay: Bool? }
        struct LegacyDeck: Decodable {
            let name: String
            let conf: Int64?
        }
        let row = try first("SELECT decks, dconf FROM col")
        let options: [Int64: Options] = try json(row, 1)
        let decks: [Int64: LegacyDeck] = try json(row, 0)
        return decks.mapValues {
            Deck(
                name: $0.name.precomposedStringWithCanonicalMapping,
                autoplay: $0.conf.flatMap { options[$0]?.autoplay } ?? true)
        }
    }

    private func legacyNoteTypes() throws -> [Int64: NoteType] {
        struct Field: Decodable { let name: String }
        struct Template: Decodable { let name, qfmt, afmt: String }
        struct Model: Decodable {
            let name, css: String
            let type: Int?
            let flds: [Field]
            let tmpls: [Template]
        }
        let models: [Int64: Model] = try json(first("SELECT models FROM col"), 0)
        return Dictionary(
            uniqueKeysWithValues: models.map { id, model in
                let type = NoteType(
                    id: id, name: model.name, isCloze: model.type == 1,
                    fields: model.flds.map(\.name),
                    templates: model.tmpls.map {
                        CardTemplate(name: $0.name, front: $0.qfmt, back: $0.afmt)
                    }, css: model.css)
                return (id, type)
            })
    }

    // MARK: Latest decks and note types, as tables with Protobuf settings

    private func latestDecks() throws -> [Int64: Deck] {
        let autoplay = try dictionary("SELECT id, config FROM deck_config") { row in
            try ProtobufMessage(value(row, 1)).number(23) == 0
        }
        return try dictionary("SELECT id, name, kind FROM decks") { row in
            let name: String = try value(row, 1)
            let options = try ProtobufMessage(value(row, 2)).message(1).number(1)
            return Deck(
                name: name.replacingOccurrences(of: "\u{1F}", with: "::", options: .literal)
                    .precomposedStringWithCanonicalMapping,
                autoplay: autoplay[Int64(truncatingIfNeeded: options)] ?? true)
        }
    }

    private func latestNoteTypes() throws -> [Int64: NoteType] {
        var fields: [Int64: [String]] = [:]
        _ = try rows("SELECT ntid, name FROM fields ORDER BY ntid, ord") { row in
            fields[try value(row, 0), default: []].append(try value(row, 1))
        }
        var templates: [Int64: [CardTemplate]] = [:]
        _ = try rows("SELECT ntid, name, config FROM templates ORDER BY ntid, ord") { row in
            let settings = try ProtobufMessage(value(row, 2))
            let template = CardTemplate(
                name: try value(row, 1), front: try settings.text(1), back: try settings.text(2))
            templates[try value(row, 0), default: []].append(template)
        }
        return try dictionary("SELECT id, name, config FROM notetypes") { row in
            let id: Int64 = try value(row, 0)
            let settings = try ProtobufMessage(value(row, 2))
            return NoteType(
                id: id, name: try value(row, 1), isCloze: settings.number(1) == 1,
                fields: fields[id] ?? [], templates: templates[id] ?? [],
                css: try settings.text(3))
        }
    }

    // MARK: Reading values

    private func rows<T>(_ sql: String, _ transform: (Row) throws -> T) throws -> [T] {
        var result: [T] = []
        let cursor = try Row.fetchCursor(database, sql: sql)
        while let row = try cursor.next() { result.append(try transform(row)) }
        return result
    }

    private func dictionary<T>(
        _ sql: String, _ transform: (Row) throws -> T
    ) throws -> [Int64: T] {
        try Dictionary(rows(sql) { (try value($0, 0), try transform($0)) }) { first, _ in first }
    }

    private func first(_ sql: String) throws -> Row {
        guard let row = try Row.fetchOne(database, sql: sql) else { throw DeckFileError.damaged }
        return row
    }

    /// A JSON object with IDs as keys. Swift reads one only with `Int` keys, not `Int64`.
    private func json<T: Decodable>(_ row: Row, _ index: Int) throws -> [Int64: T] {
        let text: String = try value(row, index)
        // Decoding can take many times the size of the text in memory.
        guard text.utf8.count <= limits.legacySettings else { throw DeckFileError.tooLarge }
        let object = try JSONDecoder().decode([Int: T].self, from: Data(text.utf8))
        return Dictionary(uniqueKeysWithValues: object.map { (Int64($0), $1) })
    }

    /// GRDB's own `row[index]` stops the app if the value has another type.
    private func value<T: DatabaseValueConvertible>(_ row: Row, _ index: Int) throws -> T {
        let stored: DatabaseValue = row[index]
        guard let value = T.fromDatabaseValue(stored) else { throw DeckFileError.damaged }
        return value
    }
}

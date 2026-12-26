import Application
import Domain
import Foundation
import GRDB
import Infrastructure
import ZIPFoundation

/// One word of a made-up deck, with a forward and a backward card.
struct Word {
    let guid: String
    var modified: Int64 = 1
    var text = "text"
    var deck = "A"
    /// If its backward card is in another deck.
    var backwardDeck: String?
}

/// A real database in memory and a real package folder, which go away with the test.
final class TestLibrary {
    let store: DatabaseStore
    let packages: PackageFolder
    private let url: URL

    init() throws {
        url = FileManager.default.temporaryDirectory.appending(path: "test-\(UUID().uuidString)")
        store = try DatabaseStore()
        packages = try PackageFolder(url.appending(path: "packages"), temporaryFolder: url)
    }

    deinit { try? FileManager.default.removeItem(at: url) }

    func openJournal() async throws -> Journal {
        try await Journal.open(store: store, library: packages, scheduler: FSRSScheduler())
    }

    /// Sync as the app sets it up. `through` can put something between it and the folder.
    func sync(
        _ journal: Journal, library: (any PackageLibrary)? = nil,
        through: @escaping @Sendable (any SyncFolder) -> any SyncFolder = { $0 }
    ) throws -> SyncWithFolder {
        let sync = SyncWithFolder(
            store: store, library: library ?? packages, journal: journal,
            bookmark: PickedFolder.bookmark,
            open: { through(try PickedFolder(bookmark: $0)) })
        try sync.prepare(device: nil)
        return sync
    }

    func file(for hash: String) -> URL { url.appending(path: "packages/\(hash).apkg") }

    /// Writes a deck file in the oldest format and opens it.
    /// `front` is the front of the forward card.
    func deckFile(
        _ words: [Word], autoplay: Bool = true, front: String = "",
        noteType: Int64 = 1, typeName: String = "N", fields: [String] = ["W"]
    ) async throws -> DeckFile {
        let database = url.appending(path: "\(UUID().uuidString).db")
        let queue = try DatabaseQueue(path: database.path)
        let names = Set(words.map(\.deck) + words.compactMap(\.backwardDeck)).sorted()
        let decks = names.enumerated().map { #""\#($0 + 1)":{"name":"\#($1)","conf":1}"# }
        let templates =
            #"[{"name":"F","qfmt":"\#(front)","afmt":""},{"name":"B","qfmt":"","afmt":""}]"#
        let fieldJSON = try JSONEncoder().encode(fields.map { ["name": $0] })
        let nameJSON = try JSONEncoder().encode(typeName)
        guard let fieldsText = String(data: fieldJSON, encoding: .utf8),
            let name = String(data: nameJSON, encoding: .utf8)
        else { throw CocoaError(.fileReadInapplicableStringEncoding) }
        let model = """
            {"\(noteType)":{"name":\(name),"css":"","flds":\(fieldsText),"tmpls":\(templates)}}
            """
        try await queue.write { database in
            try database.execute(
                sql: """
                    CREATE TABLE col (ver, decks, dconf, models);
                    CREATE TABLE notes (id INTEGER PRIMARY KEY, guid, mid, mod, flds);
                    CREATE TABLE cards (id INTEGER PRIMARY KEY, nid, did, ord, type, due, odid,
                        odue);
                    CREATE TABLE revlog (id INTEGER PRIMARY KEY);
                    """)
            try database.execute(
                sql: "INSERT INTO col VALUES (11, ?, ?, ?)",
                arguments: [
                    "{\(decks.joined(separator: ","))}", #"{"1":{"autoplay":\#(autoplay)}}"#,
                    model,
                ])
            for (index, word) in words.enumerated() {
                try database.execute(
                    sql: "INSERT INTO notes VALUES (?, ?, ?, ?, ?)",
                    arguments: [index, word.guid, noteType, word.modified, word.text])
                for number in 0...1 {
                    let deck = number == 0 ? word.deck : word.backwardDeck ?? word.deck
                    try database.execute(
                        sql: "INSERT INTO cards VALUES (NULL, ?, ?, ?, 0, ?, 0, 0)",
                        arguments: [index, names.firstIndex(of: deck)! + 1, number, index])
                }
            }
        }
        try queue.close()

        let file = url.appending(path: "\(UUID().uuidString).apkg")
        let archive = try Archive(url: file, accessMode: .create)
        try archive.addEntry(with: "collection.anki2", fileURL: database)
        try archive.addEntry(
            with: "media", type: .file, uncompressedSize: Int64(2)
        ) { _, _ in Data("{}".utf8) }
        return try await packages.open(file)
    }

    /// Everything a user could see.
    func snapshot() throws -> Snapshot {
        try store.read { tables in
            let decks = try tables.decks()
            let cards = try decks.flatMap { try tables.cards(in: $0.name) }
            return Snapshot(
                decks: decks, cards: cards,
                texts: try cards.map { try tables.note(of: $0)?.note.fields ?? [] },
                reviews: try cards.map { try tables.reviews(of: $0.id) },
                packages: try tables.packages(),
                settings: LogState(try tables.changes()).settings,
                studied: try tables.studied(on: StudyDay.counted(at: moment(0))))
        }
    }
}

struct Snapshot: Equatable {
    let decks: [Deck]
    let cards: [DeckCard]
    let texts: [[String]]
    let reviews: [[Review]]
    let packages: [PackageStatus]
    let settings: Settings
    /// On the day of `moment(0)`, also in decks that are gone.
    let studied: StudiedToday

    /// Each card as deck, note and number, in deck order.
    var names: [String] { cards.map { "\($0.id.deck) \($0.id.guid) \($0.id.number)" } }
    /// The note texts of the forward cards.
    var words: [String] { zip(cards, texts).filter { $0.0.id.number == 0 }.map { $0.1[0] } }
}

extension DeckFile {
    func imported(renamed: [String: String] = [:]) -> LogEntry.Event {
        .importPackage(hash: hash, file: "\(hash.prefix(4)).apkg", renamed: renamed)
    }
}

func moment(_ time: Int64) -> Moment { Moment(time: time, offset: 540) }

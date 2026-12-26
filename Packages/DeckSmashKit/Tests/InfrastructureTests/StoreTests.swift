import Application
import Domain
import Foundation
import GRDB
import Testing

@testable import Infrastructure

@Suite struct StoreTests {
    private let folder: TestFolder
    private var file: URL { folder.url.appending(path: "test.sqlite") }

    init() throws { folder = try TestFolder() }

    private func line(_ time: Int64, _ setting: Setting) throws -> LogLine {
        try LogLine(LogEntry(moment: Moment(time: time, offset: 0), event: .setting(setting)))
    }

    private func newStore() throws -> DatabaseStore {
        let store = try DatabaseStore(file)
        try store.write { try $0.reset() }
        return store
    }

    @Test func logSurvivesReopening() throws {
        let known = try line(1, .newCardsPerDay(3))
        let unknown = try #require(
            LogLine(#"{"v":9,  "id":"\#(UUID().uuidString)","at":5,"kind":"new thing"}"#))
        let added = try newStore().write { tables in
            [try tables.add(known), try tables.add(known), try tables.add(unknown)]
        }
        #expect(added == [true, false, true])
        let store = try DatabaseStore(file)
        #expect(try store.read { try $0.changes() } == [known.entry])
        // Kept exactly as it arrived, for a later version of the app.
        let texts = try store.queue.read {
            try String.fetchAll($0, sql: "SELECT line FROM log ORDER BY time")
        }
        #expect(texts == [known.text, unknown.text])
    }

    /// The database of the app before sync, as on the owner's iPhone.
    @Test func logFromBeforeSync() throws {
        let known = try line(1, .newCardsPerDay(3))
        let old = try DatabaseQueue(path: file.path)
        try old.write { database in
            try database.execute(
                sql: """
                    CREATE TABLE log (
                        id TEXT PRIMARY KEY NOT NULL, time INTEGER NOT NULL, kind TEXT NOT NULL,
                        line TEXT NOT NULL
                    );
                    CREATE INDEX log_change ON log (id) WHERE kind <> 'review';
                    CREATE TABLE grdb_migrations (identifier TEXT NOT NULL PRIMARY KEY);
                    INSERT INTO grdb_migrations VALUES ('log');
                    PRAGMA user_version = 2;
                    """)
            try database.execute(
                sql: "INSERT INTO log VALUES (?, ?, ?, ?)",
                arguments: [known.id.uuidString, known.time, known.kind, known.text])
        }
        try old.close()
        let store = try DatabaseStore(file)
        #expect(try store.read { try $0.changes() } == [known.entry])
        #expect(try store.read { try $0.unpublished() } == [known])
        #expect(try store.read { try $0.install() } == nil)
        #expect(try store.read { try $0.needRebuild() })
    }

    @Test func rebuildKeepsWhatOnlySyncKnows() throws {
        let store = try newStore()
        let install = Install(
            id: UUID(), device: UUID(), folder: Data([1, 2]), folderName: "Sync",
            isFolderRead: true, lastSync: 7)
        let first = try line(1, .newCardsPerDay(3))
        let second = try line(2, .newCardsPerDay(4))
        let log = LogFile(path: "log/a", size: 3, modified: Date(), broken: 1)
        try store.write { tables in
            for line in [first, second] { _ = try tables.add(line) }
            try tables.save(install)
            try tables.setPublished([first.id])
            try tables.save([log])
        }
        #expect(try store.read { try $0.logFiles() } == [log])
        try store.write { try $0.reset() }
        #expect(try store.read { try $0.install() } == install)
        #expect(try store.read { try $0.unpublished() } == [second])
        #expect(try store.read { try $0.logFiles() }.isEmpty)
        try store.write { try $0.unpublishAll() }
        #expect(try store.read { try $0.unpublished() } == [first, second])
    }

    @Test(arguments: [
        #""v":1,"kind":"later""#, #""v":2,"kind":"review""#,
        #""v":1,"kind":"setting","key":"later","value":1"#,
    ])
    func entriesOfANewerApp(fields: String) throws {
        let store = try newStore()
        let known = try line(1, .newCardsPerDay(3))
        let review = try LogLine(
            LogEntry(
                moment: Moment(time: 2, offset: 0),
                event: .review(CardID(deck: "A", guid: "a", number: 0), .good)))
        try store.write { tables in for line in [known, review] { _ = try tables.add(line) } }
        #expect(try !store.read { try $0.needNewerApp() })
        let new = try #require(LogLine(#"{"id":"\#(UUID())","at":5,"tz":0,\#(fields)}"#))
        #expect(try store.write { try $0.add(new) })
        #expect(try store.read { try $0.needNewerApp() })
    }

    @Test func newDatabaseAndOtherVersionNeedARebuild() throws {
        let store = try DatabaseStore(file)
        #expect(try store.read { try $0.needRebuild() })
        try store.write { try $0.reset() }
        #expect(try !store.read { try $0.needRebuild() })
        try store.queue.write { try $0.execute(sql: "PRAGMA user_version = 99") }
        #expect(try store.read { try $0.needRebuild() })
    }

    @Test func interruptedRebuildKeepsTheOldTables() throws {
        struct Interruption: Error {}
        let store = try newStore()
        let contents = PackageContents(
            decks: [Deck(name: "A", autoplay: true)], noteTypes: [], notes: [], cards: [],
            hasProgress: false)
        try store.write { try $0.save(contents, of: "p") }
        try store.queue.write { try $0.execute(sql: "PRAGMA user_version = 99") }
        #expect(throws: Interruption.self) {
            try store.write { tables in
                try tables.reset()
                throw Interruption()
            }
        }
        #expect(try store.read { try $0.packagesWithCards() } == ["p"])
        #expect(try store.read { try $0.needRebuild() })
    }

    @Test func schedulesAreReplacedAndCountedByDay() throws {
        let store = try newStore()
        let day = StudyDay(number: 9)
        func save(
            _ guid: String, _ state: Schedule.State, started: Int, studied: Int, deck: String = "A"
        ) throws {
            let schedule = Schedule(
                state: state, started: StudyDay(number: started),
                studied: StudyDay(number: studied))
            try store.write {
                try $0.save(schedule, of: CardID(deck: deck, guid: guid, number: 0))
            }
        }
        func started() throws -> [String: Int] {
            try store.read { try $0.studied(on: day...day.advanced(by: 1)).started }
        }
        try save("a", .learning(until: 5), started: 9, studied: 9)
        try save("a", .review(due: StudyDay(number: 12)), started: 9, studied: 10)
        try save("tomorrow", .learning(until: 5), started: 10, studied: 10)
        try save("before", .learning(until: 5), started: 8, studied: 9)
        try save("wrong clock", .learning(until: 5), started: 11, studied: 11)
        try save("a", .learning(until: 5), started: 9, studied: 9, deck: "B")
        #expect(try started() == ["A": 2, "B": 1])
        try store.write { try $0.deleteReviews() }
        #expect(try started().isEmpty)
    }

    @Test func fullDiskIsNotDamage() throws {
        let store = try newStore()
        let first = try line(1, .newCardsPerDay(3))
        #expect(try store.write { try $0.add(first) })
        try store.queue.inDatabase { database in
            let pages = try Int.fetchOne(database, sql: "PRAGMA page_count") ?? 0
            _ = try Int.fetchOne(database, sql: "PRAGMA max_page_count = \(pages)")
        }
        let field = String(repeating: "x", count: 100_000)
        let lines = [
            try line(2, .newCardsPerDay(4)), try line(3, .wordField(noteType: 1, field)),
        ]
        #expect(throws: StoreError.full) {
            try store.write { tables in
                for line in lines { _ = try tables.add(line) }
            }
        }
        #expect(try store.read { try $0.changes() } == [first.entry])
    }

    @Test func lockedDatabaseIsNotDamage() throws {
        let store = try newStore()
        let other = try DatabaseQueue(path: file.path)
        try other.inDatabase { database in
            try database.execute(sql: "BEGIN EXCLUSIVE")
            let error = #expect(throws: StoreError.self) {
                try store.write { try $0.add(line(1, .newCardsPerDay(3))) }
            }
            if case .unavailable = error {} else { Issue.record("\(String(describing: error))") }
            try database.execute(sql: "ROLLBACK")
        }
    }

    @Test func databaseFromANewerApp() throws {
        try newStore().queue.write {
            try $0.execute(sql: "INSERT INTO grdb_migrations VALUES ('from the future')")
        }
        #expect(throws: StoreError.madeByNewerApp) { try DatabaseStore(file) }
    }

    @Test func damagedDatabaseIsLeftAlone() throws {
        let garbage = Data(repeating: 7, count: 10_000)
        try garbage.write(to: file)
        #expect(throws: StoreError.damaged) { try DatabaseStore(file) }
        #expect(try Data(contentsOf: file) == garbage)
    }

    /// The file opens, and the damage is found only when the log is read.
    @Test func damageInsideTheLog() throws {
        try newStore().write { tables in
            for time in 0..<2_000 {
                _ = try tables.add(line(Int64(time), .newCardsPerDay(time)))
            }
        }
        var data = try Data(contentsOf: file)
        let start = data.count / 4
        data.replaceSubrange(start..<data.count, with: Data(count: data.count - start))
        try data.write(to: file)
        #expect(throws: StoreError.damaged) {
            try DatabaseStore(file).read { try $0.changes() }
        }
    }

    @Test func freshStartKeepsEverything() throws {
        let data = try DataFolder(folder.url.appending(path: "Data"))
        let garbage = Data("broken".utf8)
        try garbage.write(to: data.database)
        _ = try PackageFolder(data.packages)
        try Data("deck".utf8).write(to: data.packages.appending(path: "a.apkg"))

        let old = try data.startFresh()
        #expect(try Data(contentsOf: old.appending(path: "database.sqlite")) == garbage)
        #expect(
            try Data(contentsOf: old.appending(path: "packages/a.apkg")) == Data("deck".utf8))
        #expect(try DatabaseStore(data.database).read { try $0.changes() }.isEmpty)
        #expect(try PackageFolder(data.packages).kept().isEmpty)
        // It can happen again.
        #expect(try data.startFresh() != old)
    }
}

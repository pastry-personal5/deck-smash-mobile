import Domain
import Foundation
import Testing

@testable import Infrastructure

/// Each file is refused with the right reason and leaves nothing behind.
@Suite struct HarmfulPackageTests {
    private let folder: TestFolder
    private let staging: TestFolder

    init() throws {
        folder = try TestFolder()
        staging = try TestFolder()
    }

    private func expect(
        _ error: DeckFileError, from url: URL, limits: PackageLimits = PackageLimits(),
        sourceLocation: SourceLocation = #_sourceLocation
    ) async {
        await #expect(throws: error, sourceLocation: sourceLocation) {
            try await PackageReader.open(url, limits: limits, temporaryFolder: staging.url)
        }
        #expect(staging.isEmpty, sourceLocation: sourceLocation)
    }

    private func sample(
        _ name: String, _ change: (inout [String: Data]) throws -> Void
    ) throws -> URL {
        var files = try TestDecks.files(name)
        try change(&files)
        return try TestDecks.write(files, to: folder.url)
    }

    // MARK: Files that are not decks

    @Test func textFile() async throws {
        let url = folder.url.appending(path: "words.apkg")
        try Data("apple,사과".utf8).write(to: url)
        await expect(.notADeck, from: url)
        try Data().write(to: url)
        await expect(.notADeck, from: url)
    }

    @Test func zipWithoutDatabase() async throws {
        await expect(
            .notADeck, from: try TestDecks.write(["a.txt": Data("hi".utf8)], to: folder.url))
    }

    @Test func truncatedZip() async throws {
        let url = folder.url.appending(path: "half.apkg")
        let data = try Data(contentsOf: TestDecks.url("latest.apkg"))
        try data.prefix(data.count / 2).write(to: url)
        await expect(.damaged, from: url)
    }

    /// ZIPFoundation stops at a broken entry in the ZIP's list, as if the list ended there.
    @Test func brokenEntryInTheZipList() async throws {
        var data = try Data(contentsOf: TestDecks.url("legacy1.apkg"))
        let last = try #require(data.range(of: Data("PK\u{1}\u{2}".utf8), options: .backwards))
        data[last.lowerBound] = 0
        let first = try #require(data.range(of: Data("PK\u{1}\u{2}".utf8)))
        #expect(first != last)
        let url = folder.url.appending(path: "list.apkg")
        try data.write(to: url)
        await expect(.damaged, from: url)
    }

    /// Extra data does no harm, even if it looks like the start of the ZIP's end record.
    @Test(arguments: [Data(count: 70_000), Data("PK\u{5}\u{6}".utf8)])
    func dataAfterTheZip(extra: Data) async throws {
        let url = folder.url.appending(path: "extra.apkg")
        try (Data(contentsOf: TestDecks.url("legacy1.apkg")) + extra).write(to: url)
        #expect(try await PackageReader.open(url).contents.cards.count == 8)
    }

    // MARK: Version

    @Test func unknownVersionIsTooNew() async throws {
        let url = try sample("latest.apkg") { $0["meta"] = Data([0x08, 0x04]) }
        await expect(.tooNew, from: url)
    }

    @Test(arguments: [Data(), Data([0x08, 0x00]), Data([0x08]), Data([0x0A, 0xFF, 0x01])])
    func brokenVersion(meta: Data) async throws {
        await expect(.damaged, from: try sample("latest.apkg") { $0["meta"] = meta })
    }

    @Test func newerDatabaseSchemaIsTooNew() async throws {
        let url = try TestDecks.changed(by: "UPDATE col SET ver = 19", in: folder.url)
        await expect(.tooNew, from: url)
    }

    /// The decoy must not be opened instead.
    @Test func missingRealDatabase() async throws {
        await expect(.damaged, from: try sample("latest.apkg") { $0["collection.anki21b"] = nil })
    }

    // MARK: Size

    @Test func databaseThatUnpacksTooLarge() async throws {
        let bomb = Data(count: 51_000_000)
        await expect(.tooLarge, from: try sample("legacy1.apkg") { $0["collection.anki2"] = bomb })
        let packed = TestDecks.zstd(bomb)
        #expect(packed.count < 10_000)
        await expect(
            .tooLarge, from: try sample("latest.apkg") { $0["collection.anki21b"] = packed })
    }

    @Test func mediaListThatUnpacksTooLarge() async throws {
        let packed = TestDecks.zstd(Data(count: 5_000_001))
        await expect(.tooLarge, from: try sample("latest.apkg") { $0["media"] = packed })
    }

    /// The JSON is valid, but reading much of it can take many times its size in memory.
    @Test(arguments: ["models", "decks", "dconf"])
    func legacySettingsTooLarge(column: String) async throws {
        let url = try TestDecks.changed(
            by: "UPDATE col SET \(column) = \(column) || printf('%.*c', 10000000, ' ')",
            in: folder.url)
        await expect(.tooLarge, from: url)
    }

    @Test func tooManyFiles() async throws {
        var limits = PackageLimits()
        limits.files = 3
        await expect(.tooLarge, from: TestDecks.url("legacy1.apkg"), limits: limits)
        limits.files = 4
        let reader = try await PackageReader.open(TestDecks.url("legacy1.apkg"), limits: limits)
        #expect(reader.contents.cards.count == 8)
    }

    @Test func statedMediaSizeOverTheLimit() async throws {
        var limits = PackageLimits()
        limits.mediaFile = 69
        await expect(.tooLarge, from: TestDecks.url("legacy1.apkg"), limits: limits)
        await expect(.tooLarge, from: TestDecks.url("latest.apkg"), limits: limits)
    }

    /// zstd makes data that is already compressed slightly larger.
    @Test func mediaFileExactlyAtTheLimit() async throws {
        let clip = Data((0..<1_000).map { _ in UInt8.random(in: 0...255) })
        let packed = TestDecks.zstd(clip)
        #expect(packed.count > clip.count)
        var limits = PackageLimits()
        limits.mediaFile = clip.count
        let url = try sample("latest.apkg") { $0["0"] = packed }
        let reader = try await PackageReader.open(url, limits: limits)
        #expect(await reader.media.data(named: "사과 소리.mp3") == clip)
    }

    /// The list says 10 bytes, but the clip unpacks to 11 million.
    @Test func falseMediaSizeCountsAsMissing() async throws {
        let bomb = TestDecks.zstd(Data(count: 11_000_000))
        let url = try sample("latest.apkg") { $0["0"] = bomb }
        let reader = try await PackageReader.open(url)
        #expect(await reader.media.data(named: "사과 소리.mp3") == nil)
        #expect(await reader.media.data(named: "pic.png") != nil)
    }

    // MARK: Media

    @Test func mediaNamesWithFoldersAreIgnored() async throws {
        let list = Data(#"{"0":"../up.mp3","1":"pic.png","2":"a\\b.mp3","3":".."}"#.utf8)
        let url = try sample("legacy1.apkg") {
            $0["media"] = list
            $0["2"] = Data([1])
            $0["3"] = Data([1])
        }
        let reader = try await PackageReader.open(url)
        for name in ["../up.mp3", "up.mp3", "a\\b.mp3", ".."] {
            #expect(await reader.media.data(named: name) == nil)
        }
        #expect(await reader.media.data(named: "pic.png") != nil)
    }

    @Test func mediaFileMissingFromTheZip() async throws {
        let reader = try await PackageReader.open(try sample("latest.apkg") { $0["1"] = nil })
        #expect(await reader.media.data(named: "pic.png") == nil)
    }

    @Test(arguments: ["legacy1.apkg", "latest.apkg"])
    func brokenMediaList(name: String) async throws {
        await expect(.damaged, from: try sample(name) { $0["media"] = Data([0xFF, 0xFF]) })
        await expect(.damaged, from: try sample(name) { $0["media"] = nil })
    }

    @Test func truncatedZstdMediaCountsAsMissing() async throws {
        let url = try sample("latest.apkg") { $0["1"] = $0["1"]!.dropLast(5) }
        #expect(try await PackageReader.open(url).media.data(named: "pic.png") == nil)
    }

    // MARK: Database

    @Test func databaseThatIsNotSQLite() async throws {
        let url = try sample("legacy1.apkg") { $0["collection.anki2"] = Data("nope".utf8) }
        await expect(.damaged, from: url)
    }

    @Test func databaseCutShort() async throws {
        let url = try sample("legacy1.apkg") {
            $0["collection.anki2"] = $0["collection.anki2"]!.prefix(20_000)
        }
        await expect(.damaged, from: url)
    }

    @Test(arguments: [
        // Card without its note, its deck or its template
        "UPDATE cards SET nid = 5 WHERE id = (SELECT min(id) FROM cards)",
        "UPDATE cards SET did = 5 WHERE id = (SELECT min(id) FROM cards)",
        "UPDATE cards SET ord = 2 WHERE id = (SELECT min(id) FROM cards)",
        "UPDATE cards SET ord = -1 WHERE id = (SELECT max(id) FROM cards)",
        // Note without its note type, or with a field missing
        "UPDATE notes SET mid = 5 WHERE id = (SELECT min(id) FROM notes)",
        "UPDATE notes SET flds = 'apple' WHERE id = (SELECT min(id) FROM notes)",
        // Cloze note type without its template
        "UPDATE col SET models = (SELECT json_group_object(key, json(CASE value ->> 'type' "
            + "WHEN 1 THEN json_set(value, '$.tmpls', json('[]')) ELSE value END)) "
            + "FROM json_each(models))",
        // Two notes with the same ID must not crash the reader
        "ALTER TABLE notes RENAME TO real; CREATE TABLE notes AS SELECT * FROM real; "
            + "INSERT INTO notes SELECT * FROM real LIMIT 1",
        // Two notes with the same guid in one deck, and a card listed twice
        "UPDATE notes SET guid = 'guid-apple'",
        "UPDATE cards SET ord = 0",
        // A value of the wrong type must not crash the reader
        "UPDATE notes SET mid = 'x' WHERE id = (SELECT min(id) FROM notes)",
        "UPDATE col SET models = '[]'",
        "DELETE FROM col",
        // Missing and fake tables
        "DROP TABLE revlog",
        "ALTER TABLE notes RENAME TO real; CREATE VIEW notes AS SELECT * FROM real",
        "ALTER TABLE notes DROP COLUMN data; "
            + "ALTER TABLE notes ADD COLUMN data GENERATED ALWAYS AS (zeroblob(100000000))",
    ])
    func brokenDatabase(sql: String) async throws {
        await expect(.damaged, from: try TestDecks.changed(by: sql, in: folder.url))
    }

    /// Adding 1 to it would crash the app.
    @Test func hugeClozeNumber() async throws {
        let sql = """
            UPDATE cards SET ord = 9223372036854775807
            WHERE ord = 0 AND nid = (SELECT id FROM notes WHERE guid = 'guid-cloze')
            """
        await expect(.damaged, from: try TestDecks.changed(by: sql, in: folder.url))
    }

    /// Only one of the two notes would be shown, and the other's card would be gone.
    @Test func sameGuidForDifferentCardsOfOneDeck() async throws {
        let sql = """
            DELETE FROM cards WHERE ord = (nid = (SELECT id FROM notes WHERE guid = 'guid-apple'));
            UPDATE notes SET guid = 'guid-apple' WHERE guid = 'guid-pear'
            """
        await expect(.damaged, from: try TestDecks.changed(by: sql, in: folder.url))
    }

    /// One deck whose Korean name is spelled in two ways stays one deck for SQLite too.
    @Test func splitLettersInDeckNames() async throws {
        let split = "단어".decomposedStringWithCanonicalMapping
        let sql = "UPDATE col SET decks = replace(decks, 'Sample::Words', '\(split)')"
        let contents = try await PackageReader.open(
            TestDecks.changed(by: sql, in: folder.url)
        ).contents
        let name = try #require(contents.decks.last?.name)
        #expect(Array(name.utf8) == Array("단어".utf8))
    }

    /// Swift sees the separator and a mark after it as one letter, but it still separates.
    @Test func deckNameThatStartsWithAMark() async throws {
        let url = try sample("latest.apkg") {
            var database = TestDecks.unzstd($0["collection.anki21b"]!)
            let name = Data("Sample\u{1F}Words".utf8)
            while let range = database.range(of: name) {
                database.replaceSubrange(range, with: Data("Sample\u{1F}\u{301}abc".utf8))
            }
            $0["collection.anki21b"] = TestDecks.zstd(database)
        }
        let names = try await PackageReader.open(url).contents.decks.map(\.name)
        #expect(names.contains { Array($0.utf8) == Array("Sample::\u{301}abc".utf8) })
    }

    /// Every device must pick the same options.
    @Test(arguments: [true, false])
    func decksWithTheSameName(autoplay: Bool) async throws {
        let decks = (1...8).map { #""\#($0)":{"name":"Same","conf":\#($0 == 1 ? 1 : 2)}"# }
        let options = #"{"1":{"autoplay":\#(autoplay)},"2":{"autoplay":\#(!autoplay)}}"#
        let sql = """
            UPDATE cards SET did = 1 + id % 8, odid = 0;
            UPDATE col SET decks = '{\(decks.joined(separator: ","))}', dconf = '\(options)'
            """
        let contents = try await PackageReader.open(
            TestDecks.changed(by: sql, in: folder.url)
        ).contents
        #expect(contents.decks == [Deck(name: "Same", autoplay: autoplay)])
    }

    @Test func missingFile() async throws {
        await #expect(throws: CocoaError.self) {
            try await PackageReader.open(folder.url.appending(path: "none.apkg"))
        }
    }
}

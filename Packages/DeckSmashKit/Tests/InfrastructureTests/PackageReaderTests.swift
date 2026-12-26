import CryptoKit
import Domain
import Foundation
import Testing

@testable import Infrastructure

@Suite struct PackageReaderTests {
    @Test(arguments: TestDecks.all)
    func readsDecksNotesAndTemplates(name: String) async throws {
        let contents = try await PackageReader.open(TestDecks.url(name)).contents

        #expect(
            contents.decks == [
                Deck(name: "Sample::Cloze", autoplay: false),
                Deck(name: "Sample::Words", autoplay: true),
            ])
        #expect(
            contents.notes.map(\.guid) == ["guid-apple", "guid-pear", "guid-fig", "guid-cloze"])
        #expect(
            contents.notes[0].fields == [
                "apple", "사과", #"[sound:사과 소리.mp3]<img src="pic.png">"#,
            ])
        #expect(contents.notes.allSatisfy { $0.modified > 1_700_000_000 })

        #expect(contents.noteTypes.count == 2)
        let word = try #require(contents.noteTypes.first { $0.name == "Word" })
        #expect(word.id == contents.notes[0].noteTypeID)
        #expect(!word.isCloze)
        #expect(word.fields == ["Headword", "Meaning", "Audio"])
        #expect(
            word.templates == [
                CardTemplate(
                    name: "Forward", front: "{{Headword}}", back: "{{Meaning}}{{Audio}}"),
                CardTemplate(
                    name: "Backward", front: "{{Meaning}}", back: "{{Headword}}{{Audio}}"),
            ])
        #expect(word.css == ".card { color: teal; }")
        #expect(contents.noteTypes.first { $0.name == "Cloze" }?.isCloze == true)
    }

    @Test(arguments: TestDecks.all.filter { !$0.contains("progress") })
    func newCardsKeepDeckOrder(name: String) async throws {
        let contents = try await PackageReader.open(TestDecks.url(name)).contents
        #expect(
            try cards(of: contents) == [
                "guid-apple 0", "guid-apple 1", "guid-pear 0", "guid-pear 1",
                "guid-fig 0", "guid-fig 1", "guid-cloze 0", "guid-cloze 1",
            ])
        #expect(!contents.hasProgress)
    }

    /// The apple card was graded, and the fig cards are in a filtered deck.
    @Test(arguments: TestDecks.all.filter { $0.contains("progress") })
    func progressIsNoticedAndFilteredCardsGoHome(name: String) async throws {
        let contents = try await PackageReader.open(TestDecks.url(name)).contents
        #expect(
            try cards(of: contents) == [
                "guid-apple 1", "guid-pear 0", "guid-pear 1", "guid-fig 0", "guid-fig 1",
                "guid-cloze 0", "guid-cloze 1", "guid-apple 0",
            ])
        #expect(contents.cards.filter { $0.deck == "Sample::Words" }.count == 6)
        #expect(contents.hasProgress)
    }

    @Test(arguments: ["", "-progress"])
    func everyVersionReadsTheSame(suffix: String) async throws {
        let first = try await PackageReader.open(TestDecks.url("latest\(suffix).apkg")).contents
        let names = TestDecks.versions.flatMap {
            ["\($0)\(suffix).apkg", "\($0)\(suffix).colpkg"]
        }
        for name in names {
            let other = try await PackageReader.open(TestDecks.url(name)).contents
            #expect(other == first, "\(name)")
        }
    }

    @Test(arguments: TestDecks.all)
    func readsMediaByName(name: String) async throws {
        let reader = try await PackageReader.open(TestDecks.url(name))
        #expect(await reader.media.data(named: "사과 소리.mp3") == Data("clip:apple".utf8))
        // The same name with its Korean letters split up, as macOS can write it.
        let split = "사과 소리.mp3".decomposedStringWithCanonicalMapping
        #expect(await reader.media.data(named: split) == Data("clip:apple".utf8))
        #expect(await reader.media.data(named: "pic.png")?.count == 70)
        #expect(await reader.media.data(named: "missing.mp3") == nil)
    }

    @Test func hashIsOfTheWholeFile() async throws {
        let url = TestDecks.url("latest.apkg")
        let digest = SHA256.hash(data: try Data(contentsOf: url))
        let expected = digest.map { String(format: "%02x", $0) }.joined()
        #expect(try await PackageReader.open(url).hash == expected)
    }

    @Test func temporaryCopyGoesAwayWithTheReader() async throws {
        let folder = try TestFolder()
        var reader: PackageReader? = try await PackageReader.open(
            TestDecks.url("latest.apkg"), temporaryFolder: folder.url)
        #expect(!folder.isEmpty)
        #expect(await reader?.media.data(named: "pic.png") != nil)
        reader = nil
        #expect(folder.isEmpty)
    }

    private func cards(of contents: PackageContents) throws -> [String] {
        try contents.cards.map { card in
            let note = try #require(contents.notes.first { $0.id == card.noteID })
            return "\(note.guid) \(card.number)"
        }
    }
}

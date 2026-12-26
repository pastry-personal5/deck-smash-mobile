import Application
import Domain
import Foundation
import Infrastructure
import Testing

@testable import DeckSmash

@MainActor @Suite struct ImportModelTests {
    private let folder = URL.temporaryDirectory.appending(path: "test-\(UUID().uuidString)")
    private let model = ImportModel()

    private final class Marker {}

    /// Every sample file holds the decks `Sample::Cloze` and `Sample::Words`.
    private func sample(_ name: String) throws -> URL {
        try #require(Bundle(for: Marker.self).resourceURL).appending(path: "Decks/\(name)")
    }

    private func start() async throws -> Services {
        let services = try await Services.open(in: folder)
        model.importDeck = services.importDeck
        return services
    }

    private func waitForPreview() async throws {
        for _ in 0..<500 where model.preview == nil || model.progress != nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(model.progress == nil)
    }

    @Test func importsAFile() async throws {
        let services = try await start()
        defer { try? FileManager.default.removeItem(at: folder) }
        var wasSaved = false
        model.onSaved = { wasSaved = true }
        model.open([try sample("legacy1.apkg")])
        #expect(model.isOpen)
        #expect(!model.canSave)
        try await waitForPreview()
        #expect(model.preview?.rows.map(\.effect) == [.new, .new])
        #expect(try await services.browse.decks(at: .now).isEmpty)

        #expect(model.canSave)
        await model.save()
        #expect(wasSaved)
        #expect(!model.isOpen)
        #expect(model.preview == nil)
        #expect(
            try await services.browse.decks(at: .now).map(\.deck.name) == [
                "Sample::Cloze", "Sample::Words",
            ])
    }

    @Test func refusedAndRepeatedFilesDoNotStopTheOthers() async throws {
        _ = try await start()
        defer { try? FileManager.default.removeItem(at: folder) }
        let deck = try sample("latest.apkg")
        model.open([deck, try sample("README.md"), deck, folder.appending(path: "gone.apkg")])
        try await waitForPreview()
        #expect(model.refusals.map(\.file) == ["README.md", "gone.apkg"])
        #expect(model.refusals.map { $0.reason == nil } == [false, true])
        #expect(model.preview?.rows.count == 2)
        #expect(model.canSave)
    }

    @Test func laterFilesJoinTheOpenPreview() async throws {
        _ = try await start()
        defer { try? FileManager.default.removeItem(at: folder) }
        model.open([try sample("README.md")])
        try await waitForPreview()
        #expect(!model.canSave)
        model.open([try sample("legacy2.apkg")])
        #expect(model.progress != nil)
        try await waitForPreview()
        #expect(model.refusals.count == 1)
        #expect(model.preview?.rows.count == 2)
    }

    @Test func filesOpenedDuringStartupWait() async throws {
        model.open([try sample("legacy1.apkg")])
        #expect(model.progress == nil)
        _ = try await start()
        defer { try? FileManager.default.removeItem(at: folder) }
        try await waitForPreview()
        #expect(model.canSave)
    }

    @Test func cancelSavesNothing() async throws {
        let services = try await start()
        defer { try? FileManager.default.removeItem(at: folder) }
        // While reading, and from the preview.
        model.open([try sample("legacy1.apkg")])
        model.cancel()
        #expect(!model.isOpen)
        model.open([try sample("legacy2.apkg")])
        try await waitForPreview()
        #expect(model.preview?.rows.count == 2)
        model.cancel()
        #expect(!model.isOpen && model.preview == nil)
        #expect(try await services.browse.decks(at: .now).isEmpty)
        #expect(FileManager.default.fileExists(atPath: try sample("legacy1.apkg").path))
    }

    @Test func failedSaveKeepsThePreview() async throws {
        _ = try await start()
        defer { try? FileManager.default.removeItem(at: folder) }
        model.open([try sample("legacy1.apkg")])
        try await waitForPreview()
        try FileManager.default.removeItem(at: folder.appending(path: "packages"))
        await model.save()
        #expect(model.didFail)
        #expect(model.isOpen && model.canSave)
        // Another file does not close the alert.
        model.open([try sample("README.md")])
        try await waitForPreview()
        #expect(model.didFail)
    }

    @Test func namesWhatCannotBeShown() async throws {
        _ = try await start()
        defer { try? FileManager.default.removeItem(at: folder) }
        let resources = try #require(Bundle(for: Marker.self).resourceURL)
        model.open([resources.appending(path: "sample-decks/card-features.apkg")])
        try await waitForPreview()
        let rows = try #require(model.preview?.rows)
        #expect(Words.lines(for: rows[0]) == ["13 cards, new"])
        #expect(
            Words.lines(for: rows[1])[1]
                == "1 card uses typed answers, which Deck Smash cannot show. "
                + "The rest of each card is shown.")
        #expect(Words.lines(for: rows[2])[1] == "1 card uses scripts, which Deck Smash cannot run.")
    }
}

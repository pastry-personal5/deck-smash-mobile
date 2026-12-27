import Application
import Domain
import Foundation
import SQLite3
import Testing

@testable import DeckSmash

/// The app's data in a temporary folder, with the sample deck imported.
@MainActor
final class SampleDeck {
    let services: Services
    private let folder = URL.temporaryDirectory.appending(path: "test-\(UUID().uuidString)")

    private nonisolated(unsafe) var other: OpaquePointer?

    init(
        named name: String = "card-features",
        open: (URL) async throws -> Services = { try await Services.open(in: $0) }
    ) async throws {
        services = try await open(folder)
        let url = Bundle(for: SampleDeck.self).resourceURL!
            .appending(path: "sample-decks/\(name).apkg")
        let file = try await services.importDeck.read(url)
        try await services.importDeck.save([file], renames: [:], at: .now)
    }

    func reopen() async throws -> Services {
        try await Services.open(in: folder)
    }

    /// Keeps the app from reading and saving, as a failing disk would.
    func lock(_ isLocked: Bool) throws {
        if other == nil {
            sqlite3_open(folder.appending(path: "database.sqlite").path, &other)
        }
        let result = sqlite3_exec(other, isLocked ? "BEGIN EXCLUSIVE" : "ROLLBACK", nil, nil, nil)
        if result != SQLITE_OK { throw CocoaError(.fileLocking) }
    }

    deinit {
        sqlite3_close(other)
        try? FileManager.default.removeItem(at: folder)
    }

    /// Grades each card. Without the siblings of earlier cards.
    func cards(_ deck: String) async throws -> [StudyCard] {
        let session = services.study("Card features::\(deck)")
        var cards: [StudyCard] = []
        var seen: Set<CardID> = []
        while let card = try await session.next(at: .now) {
            try #require(seen.insert(card.id).inserted, "Easy returned the same card twice")
            cards.append(card)
            try await session.grade(.easy, at: .now)
        }
        return cards
    }
}

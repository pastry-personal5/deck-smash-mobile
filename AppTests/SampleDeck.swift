import Application
import Domain
import Foundation

@testable import DeckSmash

/// The app's data in a temporary folder, with the sample deck imported.
@MainActor
final class SampleDeck {
    let services: Services
    private let folder = URL.temporaryDirectory.appending(path: "test-\(UUID().uuidString)")

    init() async throws {
        services = try await Services.open(in: folder)
        let url = Bundle(for: SampleDeck.self).resourceURL!
            .appending(path: "sample-decks/card-features.apkg")
        let file = try await services.importDeck.read(url)
        try await services.importDeck.save([file], renames: [:], at: .now)
    }

    deinit { try? FileManager.default.removeItem(at: folder) }

    /// Without the siblings of earlier cards.
    func cards(_ deck: String) async throws -> [StudyCard] {
        let session = services.study("Card features::\(deck)")
        var cards: [StudyCard] = []
        while let card = try await session.next(at: .now) { cards.append(card) }
        return cards
    }
}

import Application
import Domain
import Foundation
import Observation

/// The use cases, once the data is open.
struct Services: Sendable {
    let browse: BrowseLibrary
    let importDeck: ImportDeck
    let study: @Sendable (_ deck: String) -> StudySession
}

enum StartupProblem: Equatable {
    case damaged, madeByNewerApp, full, other

    init(_ error: any Error) {
        self =
            switch error {
            case StoreError.damaged: .damaged
            case StoreError.madeByNewerApp: .madeByNewerApp
            case StoreError.full, DeckFileError.notEnoughSpace,
                CocoaError.fileWriteOutOfSpace:
                .full
            default: .other
            }
    }
}

@MainActor @Observable
final class AppModel {
    enum State: Equatable {
        case starting, ready
        case failed(StartupProblem)
    }

    enum Screen { case home, importing, study }

    private(set) var state = State.starting
    private(set) var decks: [Deck] = []
    /// Leaving Study closes the card.
    var screen = Screen.home { didSet { if screen != .study { study = nil } } }
    private(set) var study: StudyModel?
    let imports = ImportModel()

    private let open: @Sendable () async throws -> Services
    private let startFresh: @Sendable () async throws -> Void
    private var services: Services?

    init(
        open: @escaping @Sendable () async throws -> Services,
        startFresh: @escaping @Sendable () async throws -> Void
    ) {
        self.open = open
        self.startFresh = startFresh
        imports.onSaved = { [weak self] in
            await self?.loadDecks()
            self?.screen = .home
        }
    }

    func start() async {
        guard state != .ready else { return }
        state = .starting
        do {
            services = try await open()
            await loadDecks()
        } catch {
            fail(error)
        }
    }

    func open(_ deck: Deck) {
        guard let services else { return }
        study = StudyModel(
            session: services.study(deck.name),
            onFailure: { [weak self] in self?.fail($0) })
        screen = .study
    }

    /// Puts the damaged data aside and starts with an empty app.
    func startOver() async {
        do {
            try await startFresh()
            await start()
        } catch {
            fail(error)
        }
    }

    private func loadDecks() async {
        guard let services else { return }
        do {
            decks = try await services.browse.decks()
            state = .ready
            imports.importDeck = services.importDeck
        } catch {
            fail(error)
        }
    }

    private func fail(_ error: any Error) {
        // A fresh start needs the database closed.
        services = nil
        imports.importDeck = nil
        screen = .home
        state = .failed(StartupProblem(error))
    }
}

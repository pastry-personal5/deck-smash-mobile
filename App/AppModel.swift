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
    private(set) var decks: [BrowseLibrary.Entry] = []
    /// Leaving Study closes the card.
    var screen = Screen.home { didSet { if screen != .study { study = nil } } }
    private(set) var study: StudyModel?
    let imports = ImportModel()

    private let open: @Sendable () async throws -> Services
    private let startFresh: @Sendable () async throws -> Void
    private var services: Services?
    /// So that a slow load does not replace the result of a later one.
    private var loads = 0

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

    /// The numbers change with the time too, so Home asks for this whenever it appears.
    func loadDecks(at now: Moment = .now) async {
        guard let services else { return }
        loads += 1
        let load = loads
        do {
            let decks = try await services.browse.decks(at: now)
            guard load == loads else { return }
            self.decks = decks
            state = .ready
            imports.importDeck = services.importDeck
        } catch {
            if load == loads { fail(error) }
        }
    }

    private func fail(_ error: any Error) {
        // A fresh start needs the database closed.
        services = nil
        loads += 1
        imports.importDeck = nil
        screen = .home
        state = .failed(StartupProblem(error))
    }
}

import Application
import Domain
import Foundation
import Observation

/// The use cases, once the data is open.
struct Services: Sendable {
    let browse: BrowseLibrary
    let importDeck: ImportDeck
    let problems: FindProblems
    let sync: SyncWithFolder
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

    enum Screen { case home, importing, problems, settings, study }

    /// At the top of Home, in this order.
    enum Notice { case syncStopped, needsNewerApp, onlyHere }

    private(set) var state = State.starting
    private(set) var decks: [BrowseLibrary.Entry] = []
    /// Going Home closes the card. After the last one, so does any other screen.
    var screen = Screen.home {
        didSet {
            guard study != nil, screen == .home || (screen != .study && !hasOpenCard) else {
                return
            }
            study = nil
            syncing.request()
        }
    }
    /// The Ready screen, over Home.
    var ready: ReadyModel?
    /// Nothing until the decks were checked for the first time.
    private(set) var problems: [Problem]?
    private(set) var study: StudyModel?
    let imports = ImportModel()
    let syncing: SyncModel

    private let open: @Sendable () async throws -> Services
    private let startFresh: @Sendable () async throws -> Void
    private var services: Services?
    /// So that a slow load does not replace the result of a later one.
    private var loads = 0

    init(
        open: @escaping @Sendable () async throws -> Services,
        startFresh: @escaping @Sendable () async throws -> Void,
        syncing: SyncModel? = nil
    ) {
        self.syncing = syncing ?? SyncModel()
        self.open = open
        self.startFresh = startFresh
        imports.onSaved = { [weak self] in
            await self?.loadDecks()
            // Its numbers are old now.
            self?.ready = nil
            self?.screen = .home
            self?.syncing.request()
        }
        self.syncing.onChanges = { [weak self] in await self?.showChanges() }
    }

    var notices: [Notice] {
        let status = syncing.status
        return [
            status.access == .stopped ? .syncStopped : nil,
            status.needsNewerApp ? .needsNewerApp : nil,
            status.access == .notSetUp && !decks.isEmpty ? .onlyHere : nil,
        ].compactMap(\.self)
    }

    /// When the app opens or comes back, and when the user leaves it.
    func moved(toFront isActive: Bool) {
        syncing.isActive = isActive
        syncing.request()
    }

    /// After a sync. The card on screen stays as it is.
    private func showChanges() async {
        await loadDecks()
        guard let ready else { return }
        // Another device can have renamed it.
        if decks.contains(where: { $0.deck.name == ready.deck }) {
            await ready.load()
        } else {
            self.ready = nil
        }
    }

    func start() async {
        guard state != .ready else { return }
        state = .starting
        do {
            let services = try await open()
            try await syncing.start(with: services.sync)
            self.services = services
            await loadDecks()
        } catch {
            fail(error)
        }
    }

    var hasOpenCard: Bool { study.map { $0.done == nil } ?? false }

    func open(_ entry: BrowseLibrary.Entry) {
        guard let services else { return }
        ready = ReadyModel(
            entry, session: services.study(entry.deck.name),
            onFailure: { [weak self] in self?.fail($0) })
    }

    func studyNow() {
        guard let ready else { return }
        let study = StudyModel(
            session: ready.session, onFailure: { [weak self] in self?.fail($0) })
        study.onDone = { [weak self] in self?.syncing.request() }
        study.onDeckGone = { [weak self] in self?.screen = .home }
        self.study = study
        screen = .study
        self.ready = nil
    }

    func checkForProblems() async {
        guard let services else { return }
        CardSound.mixWithOthers()
        do {
            problems = try await services.problems.problems(canPlay: CardSound.canPlay)
        } catch is CancellationError {
            // The user left the screen.
        } catch {
            fail(error)
        }
    }

    /// Puts the damaged data aside and starts with an empty app.
    func startOver() async {
        await syncing.finish()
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
        syncing.stop()
        loads += 1
        imports.importDeck = nil
        problems = nil
        ready = nil
        screen = .home
        state = .failed(StartupProblem(error))
    }
}

import Application
import Domain
import Foundation
import Observation

/// The use cases, once the data is open.
struct Services: Sendable {
    let browse: BrowseLibrary
    let importDeck: ImportDeck
    let problems: FindProblems
    let removeDeck: RemoveDeck
    let changeSetting: ChangeSetting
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

    enum Screen { case home, today, manage, importing, problems, settings, study }

    /// What could not be saved, on a screen that may be closed by now.
    enum Unsaved { case deletion, setting }

    /// At the top of Home, in this order.
    enum Notice { case syncStopped, needsNewerApp, onlyHere }

    private(set) var state = State.starting
    private(set) var decks: [BrowseLibrary.Entry] = []
    /// Going Home closes the card. After the last one, so does any other screen.
    var screen = Screen.home {
        didSet {
            tapped = nil
            goHomeWhenSaved = false
            if screen != .manage { manage.close() }
            if let study, screen != .study {
                if study.isSaving { studyToSyncAfterSave = study }
                if oldValue == .study || screen == .home {
                    syncing.requestStudySync(reviews: study.savedReviews)
                }
                if screen == .home || study.isOver {
                    study.isOnScreen = false
                    self.study = nil
                }
            }
            updateSound()
        }
    }
    /// The Ready screen, over Home or beside it.
    var ready: ReadyModel?
    /// Whether the window has room for the list beside the card.
    var isWide = false
    /// Nothing until the decks were checked for the first time.
    private(set) var problems: [Problem]?
    private(set) var lastCheck: Date?
    /// What is left in all decks. Nothing until Today was opened.
    private(set) var today: StudyNumbers?
    var unsaved: Unsaved?
    private(set) var study: StudyModel?
    private var studiedDeck: String?
    /// Waits until the grade of the open card is saved.
    private var tapped: BrowseLibrary.Entry?
    private var goHomeWhenSaved = false
    private weak var studyToSyncAfterSave: StudyModel?
    private var isInFront = false
    let imports = ImportModel()
    let manage = ManageModel()
    let newCards = NewCardsModel()
    let sound = SoundModel()
    let askAI = AskAIModel()
    let syncing: SyncModel
    let reminder: ReminderModel

    /// When this install stops opening, if known.
    let expiry: Date?

    private let open: @Sendable () async throws -> Services
    private let startFresh: @Sendable () async throws -> Void
    private var services: Services?
    /// So that a slow load does not replace the result of a later one.
    private var loads = 0

    init(
        open: @escaping @Sendable () async throws -> Services,
        startFresh: @escaping @Sendable () async throws -> Void,
        syncing: SyncModel? = nil, expiry: Date? = nil, reminder: ReminderModel? = nil
    ) {
        self.expiry = expiry
        self.syncing = syncing ?? SyncModel()
        self.reminder = reminder ?? ReminderModel()
        self.reminder.expiry = expiry
        self.open = open
        self.startFresh = startFresh
        imports.onSaved = { [weak self] in
            await self?.loadDecks()
            // Its numbers are old now.
            self?.ready = nil
            self?.screen = .home
            self?.syncing.request()
        }
        manage.onDeleted = { [weak self] in await self?.close($0) }
        manage.onNotDeleted = { [weak self] in self?.unsaved = .deletion }
        manage.onFailure = { [weak self] in self?.fail($0) }
        newCards.onSaved = { [weak self] in self?.syncing.request() }
        newCards.onNotSaved = { [weak self] in self?.unsaved = .setting }
        sound.onSaved = { [weak self] in self?.syncing.request() }
        sound.onNotSaved = { [weak self] in self?.unsaved = .setting }
        askAI.onSaved = { [weak self] in self?.syncing.request() }
        askAI.onNotSaved = { [weak self] in self?.unsaved = .setting }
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
        isInFront = isActive
        updateSound()
        syncing.isActive = isActive
        if let study, !isActive {
            if study.isSaving { studyToSyncAfterSave = study }
            syncing.requestStudySync(reviews: study.savedReviews)
        } else {
            syncing.request()
        }
        if isActive {
            Task { await reminder.loadPermission() }
        } else {
            let time = BackgroundTime("Reminder")
            Task {
                // Syncs once more if there was something to save.
                await newCards.save()
                // Afterwards, because the daily limit can decide which day has cards.
                reminder.replace()
                await reminder.finish()
                time.end()
            }
        }
    }

    private func updateSound() { study?.isOnScreen = isInFront && screen == .study }

    /// After a sync. The card on screen stays as it is.
    private func showChanges() async {
        await sound.load()
        await loadDecks()
        await ready?.load()
        await newCards.load()
        await askAI.load()
        if screen == .today { await loadToday() }
        if screen == .manage { await manage.load() }
    }

    /// After the user deleted these decks. Before the decks are loaded, or the deleted screen would
    /// say that another device did it.
    private func close(_ decks: Set<String>) async {
        if let study, let deck = studiedDeck, decks.contains(deck) {
            study.isOnScreen = false
            self.study = nil
            syncing.requestStudySync(reviews: study.savedReviews)
            // The user can have gone back to the card meanwhile.
            if screen == .study { screen = .home }
        }
        if let deck = ready?.deck, decks.contains(deck) { ready = nil }
        syncing.request()
        await loadDecks()
    }

    func start() async {
        guard state != .ready else { return }
        state = .starting
        do {
            let services = try await open()
            try await syncing.start(with: services.sync)
            self.services = services
            askAI.browse = services.browse
            reminder.browse = services.browse
            sound.setting = services.changeSetting
            askAI.setting = services.changeSetting
            await askAI.load()
            await sound.load()
            await loadDecks()
        } catch {
            fail(error)
        }
    }

    func checkForProblems() async {
        guard let services else { return }
        CardSound.mixWithOthers()
        do {
            problems = try await services.problems.problems(canPlay: CardSound.canPlay)
            lastCheck = .now
        } catch is CancellationError {
            // The user left the screen.
        } catch {
            fail(error)
        }
    }

    func loadToday(at now: Moment = .now) async {
        guard let services else { return }
        await loadDecks(at: now)
        do { today = try await services.browse.today(at: now) } catch { fail(error) }
    }

    /// Puts the damaged data aside and starts with an empty app.
    func startOver() async {
        await syncing.finish()
        await reminder.finish()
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
            manage.browse = services.browse
            manage.removeDeck = services.removeDeck
            newCards.setting = services.changeSetting
            try await followOpenDeck()
        } catch {
            if load == loads { fail(error) }
        }
    }

    /// Another device can have renamed or deleted the deck of Ready or of the card.
    private func followOpenDeck() async throws {
        if let ready {
            switch try await ready.session.deckState() {
            case .here: ready.isDeckDeleted = false
            case .deleted: ready.isDeckDeleted = true
            case .moved: if self.ready === ready { self.ready = nil }
            }
        }
        // The card stays, but its deck is found under the new name.
        if let study {
            let name = try await study.deckName()
            if self.study === study { studiedDeck = name }
        }
    }

    private func fail(_ error: any Error) {
        // A fresh start needs the database closed.
        services = nil
        syncing.stop()
        loads += 1
        imports.importDeck = nil
        manage.browse = nil
        manage.removeDeck = nil
        newCards.setting = nil
        sound.disconnect()
        askAI.disconnect()
        reminder.browse = nil
        problems = nil
        lastCheck = nil
        today = nil
        ready = nil
        screen = .home
        state = .failed(StartupProblem(error))
    }
}

extension AppModel {
    var hasOpenCard: Bool { study.map { !$0.isOver } ?? false }

    /// The deck of Ready, the card or the done screen.
    var openDeck: String? { study == nil ? ready?.deck : studiedDeck }

    /// Where Home in the side menu leads. Beside the list, the card is part of it.
    var home: Screen { isWide && study != nil ? .study : .home }

    func goHome() {
        syncing.requestStudySync(reviews: study?.savedReviews ?? [])
        if study?.isSaving == true {
            tapped = nil
            goHomeWhenSaved = true
        } else {
            screen = home
        }
    }

    func leaveReady() {
        guard ready != nil else { return }
        ready = nil
        syncing.requestStudySync()
    }

    func open(_ entry: BrowseLibrary.Entry) {
        guard let services else { return }
        // If the grade cannot be saved, the card and its alert must still be there.
        if let study, study.isSaving {
            goHomeWhenSaved = false
            tapped = entry
            return
        }
        screen = .home
        ready = ReadyModel(
            entry, session: services.study(entry.deck.name),
            onFailure: { [weak self] in self?.fail($0) })
        syncing.requestStudySync()
    }

    func studyNow() {
        guard let ready else { return }
        let study = StudyModel(
            session: ready.session, askAI: askAI, soundModel: sound,
            onFailure: { [weak self] in self?.fail($0) })
        study.onSaved = { [weak self, weak study] isSaved in
            guard let self, let study else { return }
            finishedSavingGrade(isSaved, in: study)
        }
        study.onDone = { [weak self, weak study] in
            if let self, let study, self.study === study {
                syncing.requestStudySync(reviews: study.savedReviews)
            }
        }
        study.onDeckGone = { [weak self, weak study] in
            // A card that was closed meanwhile can still find out.
            if let self, self.study === study { screen = .home }
        }
        study.onGraded = { [weak self] in
            if let self, isWide { await loadDecks() }
        }
        self.study = study
        studiedDeck = ready.deck
        screen = .study
        self.ready = nil
        syncing.requestStudySync()
    }

    private func finishedSavingGrade(_ isSaved: Bool, in study: StudyModel) {
        if self.study !== study {
            if isSaved { syncing.requestStudySync(reviews: study.savedReviews) }
            return
        }
        let entry = tapped
        let shouldGoHome = goHomeWhenSaved
        let shouldSync = studyToSyncAfterSave === study
        tapped = nil
        goHomeWhenSaved = false
        if shouldSync { studyToSyncAfterSave = nil }
        // The alert is on the card, and Home can be tapped on another screen.
        if !isSaved, shouldGoHome { screen = .study }
        guard isSaved else { return }
        if shouldSync { syncing.requestStudySync(reviews: study.savedReviews) }
        if shouldGoHome { goHome() } else if let entry { open(entry) }
    }
}

extension AppModel {
    /// The expiry date, from two days before.
    func expiring(at now: Date = .now) -> Date? {
        expiry.flatMap { $0.timeIntervalSince(now) <= AppExpiry.warning ? $0 : nil }
    }

    /// What is known already. Never starts a check.
    func hasProblems(at now: Date = .now) -> Bool {
        expiring(at: now) != nil || problems?.isEmpty == false
    }
}

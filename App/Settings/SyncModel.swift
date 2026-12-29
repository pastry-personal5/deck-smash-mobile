import Application
import Domain
import Foundation
import Observation

/// Decides when to sync, and never runs two syncs at once.
@MainActor @Observable
final class SyncModel {
    enum StudyStatus: Equatable {
        case syncing, waiting, retry, chooseFolder
    }

    private(set) var status = SyncStatus()
    private(set) var isWorking = false
    private var showsStudyStatus = false
    private var reviews: Set<UUID> = []
    private var didPublishReviews = false
    /// Whether the app is on screen. Only then does it check the folder again and again.
    @ObservationIgnored var isActive = false { didSet { if !isActive { repeating?.cancel() } } }
    /// After a sync that brought something new.
    @ObservationIgnored var onChanges: () async -> Void = {}

    private let pause: Duration
    private var sync: SyncWithFolder?
    private var isRequested = false
    private var chosen: URL?
    private var running: Task<Void, Never>?
    private var current: Task<(SyncWithFolder.Outcome, Bool?), Never>?
    private var repeating: Task<Void, Never>?

    init(pause: Duration = .seconds(30)) { self.pause = pause }

    func start(with sync: SyncWithFolder) async throws {
        status = try await sync.status()
        self.sync = sync
    }

    var studyStatus: StudyStatus? {
        guard showsStudyStatus else { return nil }
        if isWorking { return .syncing }
        if status.access != .open { return .chooseFolder }
        if didPublishReviews { return nil }
        if status.didFail || !status.withoutSpace.isEmpty { return .retry }
        if status.waiting > 0 { return .waiting }
        if !reviews.isEmpty || status.lastSync == nil { return .retry }
        return nil
    }

    func requestStudySync(reviews saved: Set<UUID> = []) {
        // A card can close after the data did, and its reviews may not be in the next database.
        guard sync != nil else { return }
        showsStudyStatus = true
        // A new request can fail after an earlier batch was published.
        if didPublishReviews, saved.isEmpty || !saved.isSubset(of: reviews) {
            reviews = []
            didPublishReviews = false
        }
        reviews.formUnion(saved)
        request()
    }

    /// Syncs now, or once more after the sync that is running, which may have missed something.
    func request() { request(isRoutine: false) }

    /// A routine check does not show as syncing, or the screen would change at every pause.
    private func request(isRoutine: Bool) {
        guard sync != nil, status.access != .notSetUp || chosen != nil else { return }
        isRequested = true
        repeating?.cancel()
        if !isRoutine { isWorking = true }
        if running == nil {
            running = Task { await run() }
        }
    }

    func choose(_ folder: URL) {
        chosen = folder
        didPublishReviews = false
        // The old folder does not matter any more.
        current?.cancel()
        request()
    }

    /// Releases the database, once `finish` has returned.
    func stop() {
        sync = nil
        chosen = nil
        isRequested = false
        current?.cancel()
        repeating?.cancel()
        status = SyncStatus()
        showsStudyStatus = false
        reviews = []
        didPublishReviews = false
    }

    func finish() async { await running?.value }

    private func run() async {
        // The user often leaves the app while it syncs.
        let time = BackgroundTime("Sync") { [weak self] in
            self?.isRequested = false
            self?.current?.cancel()
        }
        while isRequested, let sync {
            isRequested = false
            await run(sync)
        }
        isWorking = false
        running = nil
        time.end()
        // A file that is damaged or does not fit would be read as a whole at every check.
        let canRepeat = status.damaged.isEmpty && status.withoutSpace.isEmpty
        guard isActive, sync != nil, status.waiting > 0 || canRepeat else { return }
        repeating = Task { [weak self, pause] in
            try? await Task.sleep(for: pause)
            guard !Task.isCancelled, let self else { return }
            request(isRoutine: status.waiting == 0)
        }
    }

    private func run(_ sync: SyncWithFolder) async {
        if let folder = chosen {
            chosen = nil
            do {
                try await sync.choose(folder)
            } catch {
                status.didFail = true
                return
            }
            // The first sync can take long, and Home would ask for a folder until it ends.
            if let new = try? await sync.status(), self.sync != nil, chosen == nil { status = new }
        }
        guard self.sync != nil, chosen == nil else { return }
        let requestedReviews = reviews
        let checkReviews = !requestedReviews.isEmpty && !didPublishReviews
        let task = Task {
            let outcome = await sync.sync(at: .now)
            let published =
                checkReviews && outcome.status.access == .open && !Task.isCancelled
                ? (try? await sync.arePublished(requestedReviews)) : nil
            return (outcome, published)
        }
        current = task
        let (outcome, published) = await task.value
        current = nil
        // Stopped meanwhile.
        guard self.sync != nil else { return }
        // The status of the old folder does not matter any more, but what it brought does.
        guard chosen == nil else {
            if outcome.hasChanges { await onChanges() }
            return
        }
        // The database could not be read. The folder is still set up, so the next sync tries again.
        guard outcome.status.access != .notSetUp else {
            status.didFail = true
            return
        }
        status = outcome.status
        if let published, reviews == requestedReviews {
            didPublishReviews = published
        }
        if outcome.hasChanges { await onChanges() }
    }
}

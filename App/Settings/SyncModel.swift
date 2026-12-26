import Application
import Domain
import Foundation
import Observation
import UIKit

/// Decides when to sync, and never runs two syncs at once.
@MainActor @Observable
final class SyncModel {
    private(set) var status = SyncStatus()
    private(set) var isWorking = false
    /// Whether the app is on screen. Only then does it ask again for files that are waiting.
    @ObservationIgnored var isActive = false { didSet { if !isActive { repeating?.cancel() } } }
    /// After a sync that brought something new.
    @ObservationIgnored var onChanges: () async -> Void = {}

    private let pause: Duration
    private var sync: SyncWithFolder?
    private var isRequested = false
    private var chosen: URL?
    private var running: Task<Void, Never>?
    private var current: Task<SyncWithFolder.Outcome, Never>?
    private var repeating: Task<Void, Never>?

    init(pause: Duration = .seconds(30)) { self.pause = pause }

    func start(with sync: SyncWithFolder) async throws {
        status = try await sync.status()
        self.sync = sync
    }

    /// Syncs now, or once more after the sync that is running, which may have missed something.
    func request() {
        guard sync != nil, status.access != .notSetUp || chosen != nil else { return }
        isRequested = true
        repeating?.cancel()
        if running == nil { running = Task { await run() } }
    }

    func choose(_ folder: URL) {
        chosen = folder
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
    }

    func finish() async { await running?.value }

    private func run() async {
        isWorking = true
        // The user often leaves the app while it syncs.
        let time = BackgroundTime { [weak self] in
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
        guard isActive, sync != nil, status.waiting > 0 else { return }
        repeating = Task {
            try? await Task.sleep(for: pause)
            if !Task.isCancelled { request() }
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
            if let new = try? await sync.status(), self.sync != nil { status = new }
        }
        let task = Task { await sync.sync(at: .now) }
        current = task
        let outcome = await task.value
        current = nil
        // Stopped meanwhile.
        guard self.sync != nil else { return }
        // The database could not be read. The folder is still set up, so the next sync tries again.
        guard outcome.status.access != .notSetUp else {
            status.didFail = true
            return
        }
        status = outcome.status
        if outcome.hasChanges { await onChanges() }
    }
}

/// Asks iOS not to suspend the app until this ends.
@MainActor
private final class BackgroundTime {
    private var task = UIBackgroundTaskIdentifier.invalid

    init(onExpiration: @escaping @MainActor () -> Void) {
        task = UIApplication.shared.beginBackgroundTask(withName: "Sync") { [weak self] in
            onExpiration()
            // iOS closes the app if this comes late.
            self?.end()
        }
    }

    func end() {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }
}

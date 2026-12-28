import Application
import Domain
import Foundation
import Infrastructure
import Synchronization
import Testing

@testable import DeckSmash

extension SyncModelTests {
    private func waitForPausedWrite() async throws {
        for _ in 0..<500 where !writes.isPaused.withLock({ $0 }) {
            try await Task.sleep(for: .milliseconds(10))
        }
        try #require(writes.isPaused.withLock { $0 })
    }

    @Test func finalGradeFollowsAnInFlightWrite() async throws {
        await choose(folder)
        let study = try await study(7)
        model.isWide = true
        writes.shouldPause.withLock { $0 = true }
        defer { writes.resume.signal() }
        model.goHome()
        try await waitForPausedWrite()
        #expect(model.study === study)
        #expect(model.syncing.studyStatus == .syncing)

        await grade(study)
        #expect(study.isDone && study.savedReviews.count == 8)
        #expect(model.syncing.studyStatus == .syncing)
        writes.resume.signal()
        await model.syncing.finish()
        #expect(model.syncing.studyStatus == nil)
        #expect(try reviews(in: folder) == 8)

        let peerFolder = TemporaryFolder()
        let peer = try await Services.open(in: peerFolder.url)
        try await peer.sync.choose(folder.url)
        let outcome = await peer.sync.sync(at: .now)
        #expect(outcome.status.waiting == 0 && !outcome.status.didFail)
        #expect(try await peer.sync.arePublished(study.savedReviews))
        let now = Moment.now
        let summary = try await peer.study(deck).summary(at: now)
        let source = try await sample.services.study(deck).summary(at: now)
        #expect(summary.studied == 8 && summary == source)
    }

    @Test func routineChecksStayQuietUntilTheUserAsks() async throws {
        await choose(folder)
        model.moved(toFront: true)
        await model.syncing.finish()
        writes.shouldPause.withLock { $0 = true }
        defer { writes.resume.signal() }
        try await sample.services.changeSetting.change(.newCardsPerDay(5), at: .now)
        try await waitForPausedWrite()
        #expect(!model.syncing.isWorking)
        model.syncing.request()
        #expect(model.syncing.isWorking)
        writes.resume.signal()
        await model.syncing.finish()
        #expect(!model.syncing.isWorking)
        model.moved(toFront: false)
        await model.syncing.finish()
    }

    @Test func homeDuringAGradeSavePublishesTheGrade() async throws {
        await choose(folder)
        let study = try await study(0)
        study.showAnswer()
        await study.finishRendering()
        let grading = Task { await study.grade(.easy) }
        for _ in 0..<1_000_000 where !study.isSaving { await Task.yield() }
        try #require(study.isSaving)
        model.goHome()
        await grading.value
        await model.syncing.finish()
        #expect(model.screen == .home && model.study == nil)
        #expect(try reviews(in: folder) == 1)
    }

    @Test func switchingAndStartingAnotherDeckSyncs() async throws {
        await choose(folder)
        let study = try await study(1)
        let next = try #require(model.decks.first { $0.deck.name != deck })
        model.open(next)
        #expect(model.syncing.studyStatus == .syncing)
        await model.syncing.finish()
        #expect(try reviews(in: folder) == 1)

        let peerFolder = TemporaryFolder()
        let peer = try await Services.open(in: peerFolder.url)
        try await peer.sync.choose(folder.url)
        _ = await peer.sync.sync(at: .now)
        try await peer.changeSetting.change(.newCardsPerDay(5), at: .now)
        _ = await peer.sync.sync(at: .now)
        model.studyNow()
        #expect(model.study !== study && model.syncing.studyStatus == .syncing)
        await model.syncing.finish()
        #expect(model.syncing.studyStatus == nil)
        #expect(try await sample.services.changeSetting.settings().newCardsPerDay == 5)
    }

    @Test func offlineCompletionPublishesAfterChoosingAFolder() async throws {
        let study = try await study(8)
        #expect(study.isDone && model.syncing.studyStatus == .chooseFolder)
        await choose(folder)
        #expect(model.syncing.studyStatus == nil)
        #expect(try reviews(in: folder) == 8)
    }

    @Test func aFailedWriteOffersRetryWithoutLosingTheReview() async throws {
        await choose(folder)
        let study = try await study(1)
        writes.shouldFail.withLock { $0 = true }
        model.goHome()
        await model.syncing.finish()
        #expect(model.syncing.studyStatus == .retry)
        #expect(try reviews(in: folder) == 0)
        #expect(try await !sample.services.sync.arePublished(study.savedReviews))

        writes.shouldFail.withLock { $0 = false }
        model.syncing.request()
        await model.syncing.finish()
        #expect(model.syncing.studyStatus == nil)
        #expect(try reviews(in: folder) == 1)
    }

    @Test func aLaterFailureAppearsAfterSilentSuccess() async throws {
        await choose(folder)
        _ = try await study(1)
        model.goHome()
        await model.syncing.finish()
        #expect(model.syncing.studyStatus == nil)

        try await sample.services.changeSetting.change(.newCardsPerDay(5), at: .now)
        writes.shouldFail.withLock { $0 = true }
        model.open(model.decks[0])
        await model.syncing.finish()
        #expect(model.syncing.studyStatus == .retry)
    }

    @Test func changesFromTheOldFolderShowAfterChoosingAnother() async throws {
        await choose(folder)
        _ = try await study(1)
        let peerFolder = TemporaryFolder()
        let peer = try await Services.open(in: peerFolder.url)
        try await peer.sync.choose(folder.url)
        _ = await peer.sync.sync(at: .now)
        try await peer.changeSetting.change(.newCardsPerDay(5), at: .now)
        _ = await peer.sync.sync(at: .now)

        writes.shouldPause.withLock { $0 = true }
        defer { writes.resume.signal() }
        model.syncing.request()
        try await waitForPausedWrite()
        let other = TemporaryFolder()
        model.syncing.choose(other.url)
        writes.resume.signal()
        await model.syncing.finish()
        #expect(model.syncing.status.folderName == other.url.lastPathComponent)
        #expect(model.newCards.limit == 5)
    }

    @Test func homeFromAnotherScreenShowsAFailedGrade() async throws {
        let study = try await study(0)
        study.showAnswer()
        await study.finishRendering()
        try sample.lock(true)
        let grading = Task { await study.grade(.easy) }
        for _ in 0..<1_000_000 where !study.isSaving { await Task.yield() }
        try #require(study.isSaving)
        model.screen = .settings
        model.goHome()
        await grading.value
        try sample.lock(false)
        #expect(study.hasGradeFailed && model.study === study && model.screen == .study)
    }

    @Test func homeKeepsReadyBesideTheList() async throws {
        model.isWide = true
        model.open(model.decks[0])
        let ready = try #require(model.ready)
        model.screen = .settings
        model.goHome()
        #expect(model.screen == .home && model.ready === ready)
    }

    @Test func aStoppedSyncForgetsTheReviews() {
        model.syncing.stop()
        model.syncing.requestStudySync(reviews: [UUID()])
        #expect(model.syncing.studyStatus == nil)
    }
}

/// Holds one folder write after sync has loaded the batch it is going to publish.
struct DelayedSyncFolder: SyncFolder {
    final class Writes: Sendable {
        let shouldPause = Mutex(false)
        let shouldFail = Mutex(false)
        let isPaused = Mutex(false)
        let resume = DispatchSemaphore(value: 0)
    }

    let folder: PickedFolder
    let writes: Writes

    var name: String { folder.name }
    var isInCloud: Bool { folder.isInCloud }
    var newBookmark: Data? { folder.newBookmark }
    func files() throws -> [FolderFile] { try folder.files() }
    func download(_ path: String) { folder.download(path) }
    func read(_ path: String) throws -> FolderContent { try folder.read(path) }
    func add(_ file: URL, as path: String) throws { try folder.add(file, as: path) }
    func delete(_ path: String) throws { try folder.delete(path) }
    func url(of path: String) -> URL { folder.url(of: path) }
    func cancel() { folder.cancel() }

    func write(_ data: Data, to path: String) throws {
        if writes.shouldFail.withLock({ $0 }) { throw CocoaError(.fileWriteUnknown) }
        let pause = writes.shouldPause.withLock {
            let value = $0
            $0 = false
            return value
        }
        if pause {
            #expect(!Thread.isMainThread)
            writes.isPaused.withLock { $0 = true }
            if writes.resume.wait(timeout: .now() + 15) == .timedOut {
                throw CocoaError(.fileWriteUnknown)
            }
        }
        try folder.write(data, to: path)
    }
}

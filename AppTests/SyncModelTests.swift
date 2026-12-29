import Application
import Domain
import Foundation
import Infrastructure
import Testing

@testable import DeckSmash

@MainActor @Suite struct SyncModelTests {
    let sample: SampleDeck
    let model: AppModel
    let folder = TemporaryFolder()
    let deck = "Card features::3 Harmful"
    let writes = DelayedSyncFolder.Writes()

    /// Goes away with the test.
    final class TemporaryFolder {
        let url = URL.temporaryDirectory.appending(path: "sync-\(UUID().uuidString)")
        init() {
            try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        }
        deinit { try? FileManager.default.removeItem(at: url) }
    }

    init() async throws {
        let writes = self.writes
        let sample = try await SampleDeck { url in
            try await Services.open(in: url) {
                DelayedSyncFolder(folder: try PickedFolder(bookmark: $0), writes: writes)
            }
        }
        self.sample = sample
        model = AppModel(
            open: { sample.services }, startFresh: {},
            syncing: SyncModel(pause: .milliseconds(50)))
        await model.start()
    }

    func choose(_ folder: TemporaryFolder) async {
        model.syncing.choose(folder.url)
        await model.syncing.finish()
    }

    func reviews(in folder: TemporaryFolder) throws -> Int {
        try logs(in: folder).reduce(0) { $0 + $1.components(separatedBy: "\"review\"").count - 1 }
    }

    private func logs(in folder: TemporaryFolder) throws -> [String] {
        try FileManager.default.subpathsOfDirectory(atPath: folder.url.path)
            .filter { $0.hasSuffix(".jsonl") }
            .map { try String(contentsOf: folder.url.appending(path: $0), encoding: .utf8) }
    }

    /// As another device would write it. The deck file never comes.
    private func rename(_ deck: String) throws {
        let time = Int64(Date.now.timeIntervalSince1970 * 1_000)
        let hash = String(repeating: "a", count: 64)
        let line = """
            {"v":1,"id":"\(UUID())","at":\(time),"tz":0,"kind":"import","package":"\(hash)",\
            "file":"a.apkg","renamed":{"\(deck)":"Renamed"}}
            """
        let log = folder.url.appending(path: "log/other")
        try FileManager.default.createDirectory(at: log, withIntermediateDirectories: true)
        try Data((line + "\n").utf8).write(to: log.appending(path: "2026-12.jsonl"))
    }

    func study(_ grades: Int) async throws -> StudyModel {
        model.open(try #require(model.decks.first { $0.deck.name == deck }))
        model.studyNow()
        let study = try #require(model.study)
        await study.start()
        await study.finishRendering()
        await model.syncing.finish()
        for _ in 0..<grades { await grade(study) }
        return study
    }

    func grade(_ study: StudyModel) async {
        study.showAnswer()
        await study.finishRendering()
        await study.grade(.easy)
        await study.finishRendering()
    }

    @Test func noticesOnHome() async throws {
        #expect(model.notices == [.onlyHere])
        await choose(folder)
        #expect(model.notices.isEmpty && model.syncing.status.lastSync != nil)
        #expect(try logs(in: folder).count == 1)
        try FileManager.default.removeItem(at: folder.url)
        model.moved(toFront: true)
        await model.syncing.finish()
        #expect(model.notices == [.syncStopped])
        #expect(!model.decks.isEmpty)
    }

    @Test func leavingAndClosingTheCardSync() async throws {
        await choose(folder)
        let study = try await study(1)
        #expect(try reviews(in: folder) == 0)
        model.moved(toFront: false)
        await model.syncing.finish()
        #expect(try reviews(in: folder) == 1)
        await grade(study)
        model.screen = .home
        await model.syncing.finish()
        #expect(try reviews(in: folder) == 2)
    }

    @Test func finishingADeckSyncs() async throws {
        await choose(folder)
        let study = try await study(8)
        #expect(study.done != nil)
        await model.syncing.finish()
        #expect(try reviews(in: folder) == 8)
    }
}

extension SyncModelTests {
    @Test func anotherFolderDuringASync() async throws {
        let other = TemporaryFolder()
        model.syncing.choose(folder.url)
        try await Task.sleep(for: .milliseconds(5))
        await choose(other)
        #expect(model.syncing.status.folderName == other.url.lastPathComponent)
        #expect(!model.syncing.isWorking && !model.syncing.status.didFail)
        #expect(try logs(in: other).count == 1)
        #expect(
            try FileManager.default.contentsOfDirectory(atPath: other.url.path)
                .sorted() == ["log", "packages"])
    }

    @Test func chosenFolderShowsBeforeItsFirstSyncEnds() async {
        model.syncing.choose(folder.url)
        for _ in 0..<1_000_000 where model.syncing.status.access == .notSetUp {
            await Task.yield()
        }
        #expect(model.syncing.isWorking && model.notices.isEmpty)
        #expect(model.syncing.status.folderName == folder.url.lastPathComponent)
        await model.syncing.finish()
    }

    @Test func unreadableDatabaseKeepsTheFolder() async throws {
        await choose(folder)
        try sample.lock(true)
        model.syncing.request()
        await model.syncing.finish()
        #expect(model.syncing.status.access == .open && model.syncing.status.didFail)
        try sample.lock(false)
        model.syncing.request()
        await model.syncing.finish()
        #expect(!model.syncing.status.didFail)
    }

    @Test func asksAgainForWaitingFilesOnlyOnScreen() async throws {
        await choose(folder)
        try rename("Nothing")
        model.syncing.request()
        await model.syncing.finish()
        #expect(model.syncing.status.waiting == 1)
        let log = folder.url.appending(path: "log/other/2026-12.jsonl")
        let handle = try FileHandle(forWritingTo: log)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data("broken\n".utf8))
        try await Task.sleep(for: .milliseconds(300))
        #expect(model.syncing.status.broken == 0)

        model.moved(toFront: true)
        await model.syncing.finish()
        #expect(model.syncing.status.broken == 1)
        try handle.write(contentsOf: Data("broken\n".utf8))
        for _ in 0..<500 where model.syncing.status.broken == 1 {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(model.syncing.status.broken == 2)
        model.moved(toFront: false)
        await model.syncing.finish()
    }

    @Test func findsChangesWhileNothingIsWaiting() async throws {
        await choose(folder)
        model.moved(toFront: true)
        await model.syncing.finish()
        #expect(model.syncing.status.waiting == 0)
        try rename(deck)
        for _ in 0..<500 where !model.decks.contains(where: { $0.deck.name == "Renamed" }) {
            try await Task.sleep(for: .milliseconds(10))
        }
        #expect(model.decks.contains { $0.deck.name == "Renamed" })
        model.moved(toFront: false)
        await model.syncing.finish()
    }

    @Test func damagedDeckFileIsNotReadAgainAndAgain() async throws {
        await choose(folder)
        try rename("Nothing")
        let hash = String(repeating: "a", count: 64)
        try Data("x".utf8).write(to: folder.url.appending(path: "packages/\(hash).apkg"))
        model.moved(toFront: true)
        await model.syncing.finish()
        #expect(model.syncing.status.damaged == [hash] && model.syncing.status.waiting == 0)
        let log = folder.url.appending(path: "log/other/2026-12.jsonl")
        let handle = try FileHandle(forWritingTo: log)
        try handle.seekToEnd()
        try handle.write(contentsOf: Data("broken\n".utf8))
        try await Task.sleep(for: .milliseconds(300))
        #expect(model.syncing.status.broken == 0)
        model.syncing.request()
        await model.syncing.finish()
        #expect(model.syncing.status.broken == 1)
        model.moved(toFront: false)
        await model.syncing.finish()
    }

    @Test func readyClosesIfItsDeckIsGone() async throws {
        await choose(folder)
        model.open(try #require(model.decks.first { $0.deck.name == deck }))
        model.syncing.request()
        await model.syncing.finish()
        #expect(model.ready != nil)
        try rename(deck)
        model.syncing.request()
        await model.syncing.finish()
        #expect(model.ready == nil && model.screen == .home)
        #expect(model.decks.contains { $0.deck.name == "Renamed" })
    }

    /// Home can load its decks at the same moment, and only the later result counts.
    @Test func readyClosesAlsoIfHomeLoadsMeanwhile() async throws {
        await choose(folder)
        model.open(try #require(model.decks.first { $0.deck.name == deck }))
        try rename(deck)
        let showChanges = model.syncing.onChanges
        model.syncing.onChanges = { [model] in
            // Starts once the other load waits for the database.
            let home = Task { await model.loadDecks() }
            await showChanges()
            await home.value
        }
        model.syncing.request()
        await model.syncing.finish()
        #expect(model.decks.contains { $0.deck.name == "Renamed" })
        #expect(model.ready == nil)
    }

    @Test func studyEndsAfterTheGradeIfItsDeckIsGone() async throws {
        await choose(folder)
        let study = try await study(1)
        let card = study.card?.id
        let side = study.side
        try rename(deck)
        model.syncing.request()
        await model.syncing.finish()
        // The card on screen stays.
        #expect(model.screen == .study && study.card?.id == card && study.side == side)
        await grade(study)
        #expect(model.screen == .home && model.study == nil && study.done == nil)
        await model.loadDecks()
        // Both grades belong to the new name.
        #expect(model.decks.first { $0.deck.name == "Renamed" }?.numbers.new == 6)
    }

    /// Its card stays open under the old name until the grade.
    @Test func deletingARenamedDeckClosesItsCard() async throws {
        await choose(folder)
        _ = try await study(1)
        try rename(deck)
        model.syncing.request()
        await model.syncing.finish()
        #expect(model.openDeck == "Renamed")
        model.screen = .manage
        await model.manage.open("Renamed")
        model.manage.askAboutDetails()
        await model.manage.delete(try #require(model.manage.question))
        #expect(model.study == nil && !model.hasOpenCard)
    }

    // MARK: Deleted on another device

    /// Deletes the file of the sample decks, as another device would.
    private func deleteElsewhere() async throws {
        let contents = try await sample.services.browse.contents()
        let hash = try #require(contents.groups.group(of: [deck]).files.first)
        let time = Int64(Date.now.timeIntervalSince1970 * 1_000)
        let line = """
            {"v":1,"id":"\(UUID())","at":\(time),"tz":0,"kind":"remove","package":"\(hash)",\
            "replacedBy":[]}
            """
        let log = folder.url.appending(path: "log/other")
        try FileManager.default.createDirectory(at: log, withIntermediateDirectories: true)
        try Data((line + "\n").utf8).write(to: log.appending(path: "2026-11.jsonl"))
        model.syncing.request()
        await model.syncing.finish()
    }

    @Test func readyShowsThatItsDeckWasDeleted() async throws {
        await choose(folder)
        model.open(try #require(model.decks.first { $0.deck.name == deck }))
        let ready = try #require(model.ready)
        await ready.load()
        try await deleteElsewhere()
        #expect(model.ready === ready && ready.isDeckDeleted && model.decks.isEmpty)
    }

    @Test func studyShowsThatItsDeckWasDeletedAfterTheGrade() async throws {
        await choose(folder)
        let study = try await study(1)
        try await deleteElsewhere()
        #expect(!study.isDeckDeleted && model.hasOpenCard)
        await grade(study)
        #expect(study.isDeckDeleted && study.done == nil && model.screen == .study)
        #expect(!model.hasOpenCard && study.sound.choice == nil)
        #expect(try await sample.services.browse.today(at: .now).total == 0)
        // Like the done screen, it closes with any other screen.
        model.screen = .today
        #expect(model.study == nil)
    }

    @Test func openScreensFollowASync() async throws {
        await choose(folder)
        model.screen = .manage
        await model.manage.load()
        await model.manage.open(deck)
        #expect(model.manage.details?.cards == 8)
        model.manage.select()
        model.manage.toggle(deck)
        #expect(model.manage.selection?.count == 3)
        try await deleteElsewhere()
        #expect(model.manage.openDeck == nil && model.manage.selection == nil)
        #expect(model.manage.contents?.decks.isEmpty == true)
    }
}

extension SyncModelTests {
    @Test func soundSyncWhileStudying() async throws {
        let other = try await SampleDeck()
        let peer = AppModel(open: { other.services }, startFresh: {})
        await peer.start()
        await choose(folder)
        peer.syncing.choose(folder.url)
        await peer.syncing.finish()
        model.moved(toFront: true)
        let card = try await study(0)
        defer { model.screen = .home }
        #expect(card.sound.choice == .lowerMusic)
        await peer.sound.choose(.leaveAlone)
        await peer.syncing.finish()
        model.syncing.request()
        await model.syncing.finish()
        #expect(model.sound.choice == .leaveAlone)
        #expect(card.sound.choice == .lowerMusic)
        model.screen = .settings
        await model.sound.choose(.pause)
        model.screen = .study
        #expect(model.study === card)
        #expect(card.sound.choice == .pause)
        await model.syncing.finish()
    }
}

import Application
import Domain
import Foundation
import Testing

@Suite struct SyncEntriesTests {
    private let folder: SharedFolder

    init() throws { folder = try SharedFolder() }

    private func path(_ device: TestDevice, _ month: String = "1970-01") throws -> String {
        "log/\(try device.id.uuidString)/\(month).jsonl"
    }

    @Test func fillsAnEmptyFolderOnce() async throws {
        let device = try await TestDevice()
        #expect(await device.syncNow().access == .notSetUp)
        try await device.record(review("a"), at: 1)
        try await device.record(.setting(.newCardsPerDay(5)), at: 2)
        try await device.sync.choose(folder.url)
        #expect(try await device.sync.status().lastSync == nil)

        let status = await device.syncNow(at: 9)
        #expect(status.access == .open && status.lastSync == 9 && !status.didFail)
        #expect(status.folderName == folder.url.lastPathComponent)
        #expect(try folder.paths == [path(device)])
        let text = try folder.text(path(device))
        #expect(text.split(separator: "\n").count == 2 && text.hasSuffix("}\n"))

        #expect(await !device.sync.sync(at: moment(10)).hasChanges)
        #expect(try folder.text(path(device)) == text)
        try await device.record(review("a"), at: 3)
        await device.syncNow()
        // The old lines stay exactly as they were.
        #expect(try folder.text(path(device)).hasPrefix(text))
        #expect(try folder.entries.count == 3)
        #expect(try await device.sync.status().lastSync == 1_000)
    }

    @Test func monthsAreThoseOfUTC() async throws {
        let device = try await TestDevice()
        try await device.sync.choose(folder.url)
        // Both are on 1 January in Seoul.
        let newYear: Int64 = 1_798_761_600_000
        try await device.record(review("a"), at: newYear - 1)
        try await device.record(review("a"), at: newYear)
        await device.syncNow()
        #expect(try folder.paths == [path(device, "2026-12"), path(device, "2027-01")])
    }

    @Test func publishReviewAfterInterruptedWrite() async throws {
        let device = try await TestDevice()
        let other = try SharedFolder()
        try await device.sync.choose(folder.url)
        let lines = try await device.journal.record([review("a")], at: moment(1))
        let ids = Set(lines.map(\.id))
        #expect(try await !device.sync.arePublished(ids))

        device.control.left.withLock { $0 = 0 }
        #expect(await device.syncNow().didFail)
        #expect(try folder.entries.isEmpty)
        #expect(try await !device.sync.arePublished(ids))

        device.control.left.withLock { $0 = .max }
        device.control.interruptAfterWrite.withLock { $0 = true }
        #expect(await device.syncNow().didFail)
        #expect(try Set(folder.entries) == ids)
        #expect(try await !device.sync.arePublished(ids))

        device.control.interruptAfterWrite.withLock { $0 = false }
        #expect(await !device.syncNow().didFail)
        #expect(try await device.sync.arePublished(ids))
        #expect(try folder.entries == lines.map(\.id))
        try await device.sync.choose(other.url)
        #expect(try await !device.sync.arePublished(ids))
    }

    @Test func halfWrittenLine() async throws {
        let device = try await TestDevice()
        try await device.sync.choose(folder.url)
        try await device.record(review("a"), at: 1)
        await device.syncNow()
        let old = try folder.text(path(device)) + #"{"v":1,"id"#
        try folder.write(old, to: path(device))
        try await device.record(review("b"), at: 2)
        let status = await device.syncNow()
        #expect(status.broken == 1 && !status.didFail)
        #expect(try folder.text(path(device)).hasPrefix(old + "\n{"))
        #expect(try folder.entries.count == 2)
        #expect(try await device.sync.status().broken == 1)
    }

    @Test func entriesOfOthersAreNotWrittenAgain() async throws {
        let device = try await TestDevice()
        try await device.sync.choose(folder.url)
        let later = #"{"v":2,  "id":"\#(UUID())","at":5,"kind":"later"}"#
        try folder.write(later + "\n", to: "log/other/1970-01.jsonl")
        try folder.write(later, to: "log/other/1970-01 2.jsonl")
        let outcome = await device.sync.sync(at: moment(9))
        #expect(outcome.hasChanges && outcome.status.needsNewerApp && outcome.status.broken == 0)
        #expect(try folder.paths.count == 2)

        // A new folder gets them too, unchanged.
        let other = try SharedFolder()
        try await device.sync.choose(other.url)
        #expect(await device.syncNow().lastSync == 1_000)
        #expect(try other.text(path(device)) == later + "\n")
    }

    /// Before every log file was read, nobody knows which entries are there already.
    @Test func firstSyncWaitsForEveryLogFile() async throws {
        let device = try await TestDevice()
        try await device.record(review("a"), at: 1)
        try folder.write("", to: "log/other/1970-01.jsonl")
        device.control.waiting.withLock { $0 = ["other"] }
        try await device.sync.choose(folder.url)
        let status = await device.syncNow()
        #expect(status.waiting == 1 && status.lastSync == nil)
        #expect(device.control.downloads.withLock { $0 } == ["log/other/1970-01.jsonl"])
        #expect(try folder.entries.isEmpty)
        device.control.waiting.withLock { $0 = [] }
        #expect(await device.syncNow().waiting == 0)
        #expect(try folder.entries.count == 1)

        // Later, a file of another device does not hold up this one.
        try folder.write("\n", to: "log/other/1970-01.jsonl")
        device.control.waiting.withLock { $0 = ["other"] }
        try await device.record(review("a"), at: 2)
        #expect(await device.syncNow(at: 2_000).lastSync == 1_000)
        #expect(try folder.entries.count == 2)
    }

    @Test func ownFileThatIsNotHere() async throws {
        let device = try await TestDevice()
        try await device.sync.choose(folder.url)
        try await device.record(review("a"), at: 1)
        await device.syncNow()
        await device.syncNow()
        let id = try device.id.uuidString
        device.control.waiting.withLock { $0 = [id] }
        // Nothing to write, so nothing to wait for.
        #expect(await device.syncNow().waiting == 0)
        try await device.record(review("a"), at: 2)
        #expect(await device.syncNow().waiting == 1)
        #expect(try folder.entries.count == 1)
        device.control.waiting.withLock { $0 = [] }
        await device.syncNow()
        #expect(try folder.entries.count == 2)
    }

    @Test func anotherFolderAndBack() async throws {
        let device = try await TestDevice()
        try await device.sync.choose(folder.url)
        try await device.record(review("a"), at: 1)
        await device.syncNow()
        let other = try SharedFolder()
        try await device.sync.choose(other.url)
        try await device.record(review("a"), at: 2)
        await device.syncNow()
        #expect(try other.entries.count == 2 && folder.entries.count == 1)
        try await device.sync.choose(folder.url)
        await device.syncNow()
        #expect(try Set(folder.entries) == Set(other.entries) && folder.entries.count == 2)
    }

    /// iCloud can put the folder of this install elsewhere.
    @Test func movedLogFolderIsContinued() async throws {
        let device = try await TestDevice()
        try await device.sync.choose(folder.url)
        try await device.record(review("a"), at: 1)
        await device.syncNow()
        try FileManager.default.moveItem(
            at: folder.url.appending(path: "log"), to: folder.url.appending(path: "log 2"))
        try await device.record(review("a"), at: 2)
        await device.syncNow()
        #expect(try folder.paths == [path(device).replacing("log/", with: "log 2/")])
        #expect(try folder.entries.count == 2)
    }

    @Test func lostAccessReturnsByItself() async throws {
        let device = try await TestDevice()
        try await device.sync.choose(folder.url)
        await device.syncNow(at: 5)
        let trash = folder.url.deletingLastPathComponent()
            .appending(path: "\(UUID().uuidString)/.Trash")
        try FileManager.default.createDirectory(at: trash, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: trash.deletingLastPathComponent()) }
        let trashed = trash.appending(path: "Sync")
        try FileManager.default.moveItem(at: folder.url, to: trashed)
        try await device.record(review("a"), at: 1)
        let status = await device.syncNow()
        #expect(status.access == .stopped && status.lastSync == 5 && !status.didFail)
        try FileManager.default.moveItem(at: trashed, to: folder.url)
        #expect(await device.syncNow().access == .open)
        #expect(try folder.entries.count == 1)
    }

    @Test func cancelledSyncIsNoFailure() async throws {
        let device = try await TestDevice()
        try await device.sync.choose(folder.url)
        try await device.record(review("a"), at: 1)
        let sync = device.sync
        let task = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            return await sync.sync(at: moment(9)).status
        }
        let status = await task.value
        #expect(status.access == .open && !status.didFail && status.lastSync == nil)
        #expect(device.control.listings.withLock { $0 } == 0)
        #expect(await device.syncNow().lastSync == 1_000)
        #expect(try folder.entries.count == 1)
    }

    @Test func installID() async throws {
        let device = try await TestDevice()
        let first = try device.id
        let phone = UUID()
        try device.sync.prepare(device: phone)
        try device.sync.prepare(device: nil)
        try device.sync.prepare(device: phone)
        #expect(try device.id == first)
        try await device.sync.choose(folder.url)
        // A backup on another device.
        try device.sync.prepare(device: UUID())
        #expect(try device.id != first)
        #expect(await device.syncNow().access == .open)
    }
}

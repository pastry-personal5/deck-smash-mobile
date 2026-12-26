import Application
import Foundation
import Testing

@testable import DeckSmash

@MainActor @Suite struct SyncWordsTests {
    @Test func todayShowsTheFirstSyncLineThatApplies() {
        var status = SyncStatus()
        let now = Date(timeIntervalSince1970: 1_798_254_000)
        func line(_ isWorking: Bool = false, at now: Date = now) -> String {
            Words.syncLine(status, isWorking: isWorking, at: now)
        }
        #expect(line() == "Not synced. Choose a sync folder in Settings, under Sync")
        status.access = .open
        #expect(line() == "Not synced yet")
        status.lastSync = 1_798_254_000_000
        #expect(line() == "Synced at " + now.formatted(date: .omitted, time: .shortened))
        #expect(line(at: now.addingTimeInterval(200_000)).hasPrefix("Synced on "))
        status.didFail = true
        #expect(line() == "Sync did not finish. Deck Smash will try again.")
        status.waiting = 1
        #expect(line() == "Waiting for 1 file from iCloud")
        status.withoutSpace = ["a"]
        #expect(line() == "Not enough space for 1 file from iCloud")
        status.access = .stopped
        #expect(line() == "Sync has stopped")
        #expect(line(true) == "Syncing…")
    }

    @Test func lastSync() {
        var status = SyncStatus()
        let now = Date(timeIntervalSince1970: 1_798_254_000)
        #expect(Words.syncValue(status, at: now) == "Not set up")
        status.access = .open
        #expect(Words.syncValue(status, at: now) == "Not yet")
        status.lastSync = 1_798_254_000_000
        #expect(
            Words.syncValue(status, at: now) == now.formatted(date: .omitted, time: .shortened))
        #expect(
            Words.syncValue(status, at: now.addingTimeInterval(200_000))
                == now.formatted(.dateTime.day().month(.abbreviated)))
        status.access = .stopped
        #expect(Words.syncValue(status, at: now) == "Stopped")
    }

    @Test func syncLines() {
        func lines(_ isWorking: Bool = false, _ change: (inout SyncStatus) -> Void) -> [String] {
            var status = SyncStatus()
            status.access = .open
            change(&status)
            let lines = Words.syncLines(status, isWorking: isWorking)
            #expect(lines.last?.hasPrefix("iCloud Drive copies") == status.isInCloud)
            return lines.dropLast()
        }
        #expect(lines { _ in }.isEmpty)
        #expect(lines(true) { $0.waiting = 2 } == ["Syncing…"])
        #expect(lines { $0.access = .stopped } == ["Sync has stopped"])
        #expect(lines { $0.waiting = 1 } == ["Waiting for 1 file from iCloud"])
        #expect(
            lines {
                $0.withoutSpace = ["a", "b", "c"]
                $0.waiting = 2
            } == ["Not enough space for 3 files from iCloud", "Waiting for 2 files from iCloud"])
        #expect(
            lines { $0.didFail = true } == ["Sync did not finish. Deck Smash will try again."])
        var outside = SyncStatus()
        outside.isInCloud = false
        #expect(
            Words.syncLines(outside, isWorking: false)
                == ["This folder is not in iCloud Drive, so other devices cannot see it."])
        #expect(
            lines { $0.broken = 3 }
                == ["3 entries in the sync folder cannot be read. They were skipped."])
        #expect(
            Words.waitingForDecks(20)
                == "20 files are still coming from iCloud. Keep the app open.")
    }
}

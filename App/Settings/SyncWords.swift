import Application
import Foundation

extension Words {
    static let syncFailed = "Sync did not finish. Deck Smash will try again."

    /// For the row in Settings.
    static func syncValue(_ status: SyncStatus, at now: Date = .now) -> String {
        switch status.access {
        case .notSetUp: "Not set up"
        case .stopped: "Stopped"
        case .open: lastSync(status, at: now)
        }
    }

    /// The time, or the date if it was not today.
    static func lastSync(_ status: SyncStatus, at now: Date = .now) -> String {
        guard let time = status.lastSync else { return "Not yet" }
        return timeOrDate(Date(timeIntervalSince1970: Double(time) / 1_000), at: now)
    }

    static func timeOrDate(_ date: Date, at now: Date = .now) -> String {
        Calendar.current.isDate(date, inSameDayAs: now)
            ? date.formatted(date: .omitted, time: .shortened)
            : date.formatted(.dateTime.day().month(.abbreviated))
    }

    /// The last line on Today. Only the first that applies.
    static func syncLine(
        _ status: SyncStatus, isWorking: Bool, at now: Date = .now
    ) -> String {
        if let line = activityLine(status, isWorking: isWorking) { return line }
        if status.access == .notSetUp {
            return "Not synced. Choose a sync folder in Settings, under Sync"
        }
        if let line = openLines(status).first { return line }
        guard let time = status.lastSync else { return "Not synced yet" }
        let date = Date(timeIntervalSince1970: Double(time) / 1_000)
        let word = Calendar.current.isDate(date, inSameDayAs: now) ? "at" : "on"
        return "Synced \(word) \(lastSync(status, at: now))"
    }

    private static func activityLine(_ status: SyncStatus, isWorking: Bool) -> String? {
        if isWorking { return "Syncing…" }
        return status.access == .stopped ? "Sync has stopped" : nil
    }

    /// What the last sync left undone.
    private static func openLines(_ status: SyncStatus) -> [String] {
        let files = { (number: Int) in "\(count(number, "file")) from iCloud" }
        var lines: [String] = []
        if !status.withoutSpace.isEmpty {
            lines.append("Not enough space for \(files(status.withoutSpace.count))")
        }
        if status.waiting > 0 { lines.append("Waiting for \(files(status.waiting))") }
        if status.didFail { lines.append(syncFailed) }
        return lines
    }

    /// Below the buttons of the Sync screen.
    static func syncLines(_ status: SyncStatus, isWorking: Bool) -> [String] {
        var lines = activityLine(status, isWorking: isWorking).map { [$0] } ?? openLines(status)
        if status.broken > 0 {
            let isOne = status.broken == 1
            lines.append(
                "\(status.broken.formatted()) \(isOne ? "entry" : "entries") in the sync folder "
                    + "cannot be read. \(isOne ? "It was" : "They were") skipped.")
        }
        lines.append(
            status.isInCloud
                ? "iCloud Drive copies the files to your other devices. "
                    + "This can take a few minutes."
                : "This folder is not in iCloud Drive, so other devices cannot see it.")
        return lines
    }

    // MARK: Home

    static func waitingForDecks(_ files: Int) -> String {
        "\(count(files, "file")) \(files == 1 ? "is" : "are") still coming from iCloud. "
            + "Keep the app open."
    }

    static func notice(_ notice: AppModel.Notice) -> (title: String, text: String) {
        switch notice {
        case .syncStopped:
            ("Sync has stopped.", "Choose your sync folder again. You can keep studying.")
        case .needsNewerApp:
            (
                "Update Deck Smash on \(thisDevice).",
                "Some changes from another device are waiting for a newer version."
            )
        case .onlyHere:
            (
                "Your progress is only on \(thisDevice).",
                "Choose a folder in iCloud Drive to keep a copy and to sync."
            )
        }
    }
}

extension SyncModel.StudyStatus {
    var title: String {
        switch self {
        case .syncing: "Syncing…"
        case .waiting: "Waiting to sync"
        case .retry: "Sync did not finish"
        case .chooseFolder: "Sync folder needed"
        }
    }

    var detail: String? {
        switch self {
        case .waiting, .retry, .chooseFolder: "Your study progress is saved on this device."
        case .syncing: nil
        }
    }
}

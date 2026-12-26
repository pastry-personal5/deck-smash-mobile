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
        let date = Date(timeIntervalSince1970: Double(time) / 1_000)
        return Calendar.current.isDate(date, inSameDayAs: now)
            ? date.formatted(date: .omitted, time: .shortened)
            : date.formatted(.dateTime.day().month(.abbreviated))
    }

    /// Below the buttons of the Sync screen.
    static func syncLines(_ status: SyncStatus, isWorking: Bool) -> [String] {
        let files = { (number: Int) in "\(count(number, "file")) from iCloud" }
        var lines: [String] = []
        if isWorking {
            lines.append("Syncing…")
        } else if status.access == .stopped {
            lines.append("Sync has stopped")
        } else {
            if status.withoutSpace > 0 {
                lines.append("Not enough space for \(files(status.withoutSpace))")
            }
            if status.waiting > 0 { lines.append("Waiting for \(files(status.waiting))") }
            if status.didFail { lines.append(syncFailed) }
        }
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

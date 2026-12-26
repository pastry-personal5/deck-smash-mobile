import Application
import Domain
import Foundation

extension Words {
    // MARK: Today

    static func leftToday(_ numbers: StudyNumbers) -> String {
        numbers.total == 0
            ? "Nothing left today" : "\(count(numbers.total, "card")) left today"
    }

    // MARK: Manage Decks

    static func deleteButton(_ decks: Int) -> String {
        decks == 0 ? "Delete" : "Delete \(count(decks, "Deck"))"
    }

    static func importDate(_ time: Int64) -> String {
        Date(timeIntervalSince1970: Double(time) / 1_000)
            .formatted(.dateTime.day().month(.abbreviated).year())
    }

    /// A file that is not ready, and why.
    static func notReady(_ file: PackageStatus, status: SyncStatus) -> String {
        let reason =
            if status.damaged.contains(file.hash) {
                "damaged in the sync folder"
            } else if status.withoutSpace.contains(file.hash) {
                "not enough space"
            } else if status.access != .open {
                "missing on \(thisDevice)"
            } else {
                "waiting for iCloud"
            }
        return "\(file.file): \(reason)"
    }

    static func deleteQuestion(
        _ question: ManageModel.Question, hasSyncFolder: Bool
    ) -> (title: String, text: String) {
        let decks = question.group.decks
        let title =
            decks.count > 1
            ? "Delete \(decks.count.formatted()) decks?"
            : "Delete \"\(decks.first ?? question.file ?? "")\"?"
        let isOne = decks.count <= 1
        var lines: [String] = []
        if hasSyncFolder {
            lines.append("\(isOne ? "It is" : "They are") deleted from all your devices.")
        }
        // Not if the user chose that file, and nothing else goes.
        if question.group.hasAwaitedFile {
            lines.append("A newer file that has not arrived yet is deleted too.")
        }
        let again = isOne ? "deck again brings it" : "decks again brings them"
        lines.append("Your progress is kept, and importing the \(again) back.")
        return (title, lines.joined(separator: " "))
    }
}

import Domain
import Foundation
import UIKit

/// Text that depends on values. The wording is in docs/ux/messages.md.
@MainActor
enum Words {
    /// "this iPhone" or "this iPad".
    static var thisDevice: String { "this \(UIDevice.current.model)" }

    static func count(_ number: Int, _ word: String) -> String {
        "\(number.formatted()) \(word)\(number == 1 ? "" : "s")"
    }

    static func reason(_ error: DeckFileError?) -> String {
        switch error {
        case .damaged: "This file is damaged."
        case .notADeck: "This is not an Anki deck."
        case .tooNew:
            "This deck was made by a newer version of Anki. In Anki, export it with "
                + "\"Support older Anki versions\" on."
        case .tooLarge: "This deck is too large."
        case .notEnoughSpace(let needed):
            "There is not enough space. Free \(needed.formatted(.byteCount(style: .file))) on "
                + "\(thisDevice)."
        case nil: "This file could not be opened. Try again."
        }
    }

    static func lines(for row: ImportPreview.Row) -> [String] {
        let cards = count(row.cards, "card")
        let effect =
            switch row.effect {
            case .new: "\(cards), new"
            case .update: "\(cards), updates your deck. Progress stays."
            case .restore: "\(cards). Restores the missing file."
            case .nothing: "Already imported. Nothing changes."
            }
        return [effect] + row.otherNames.map { "Named \($0) in this file." }
            + (row.hasProgress ? ["Progress from Anki is not used."] : [])
    }
}

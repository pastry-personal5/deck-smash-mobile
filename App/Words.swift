import Application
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
            + row.features.sorted { $0.key < $1.key }.map { feature($0, cards: $1) }
    }

    private static func feature(_ feature: CardFeature, cards: Int) -> String {
        let start = "\(count(cards, "card")) \(cards == 1 ? "uses" : "use") \(plural(feature)), "
        if feature == .scripts { return start + "which Deck Smash cannot run." }
        return start + "which Deck Smash cannot show. The rest of each card is shown."
    }

    /// The line above a card.
    struct Warning: Hashable {
        var lines: [String] = []
        /// The missing files.
        var names: [String] = []
    }

    /// Nothing if the whole card is shown.
    static func warning(for side: CardSide?, missing: StudyCard.Missing) -> Warning? {
        var warning = Warning(names: missing.clips + missing.images)
        let media = [(missing.clips.count, "clip"), (missing.images.count, "image")]
            .filter { $0.0 > 0 }.map { count($0, $1) }
        if !media.isEmpty { warning.lines.append("Missing: " + media.joined(separator: ", ")) }
        // Too many decks have scripts on every card. The import preview has mentioned them.
        let features = (side?.features ?? []).subtracting([.scripts]).sorted()
        if !features.isEmpty {
            warning.lines.append("Not shown: " + features.map(singular).joined(separator: ", "))
        }
        return warning.lines.isEmpty ? nil : warning
    }

    private static func singular(_ feature: CardFeature) -> String { names[feature]?.one ?? "" }
    private static func plural(_ feature: CardFeature) -> String { names[feature]?.many ?? "" }

    static let names: [CardFeature: (one: String, many: String)] = [
        .typedAnswer: ("typed answer", "typed answers"),
        .spokenText: ("spoken text", "spoken text"),
        .furigana: ("furigana", "furigana"),
        .maths: ("maths", "maths"),
        .latex: ("LaTeX", "LaTeX"),
        .imageOcclusion: ("image occlusion", "image occlusion"),
        .tags: ("tags", "tags"),
        .unknownFilter: ("unknown filter", "unknown filters"),
        .brokenTemplate: ("broken template", "broken templates"),
        .longText: ("very long text", "very long text"),
        .scripts: ("scripts", "scripts"),
    ]
}

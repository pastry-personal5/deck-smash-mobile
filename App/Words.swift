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

    /// Until a deck is tapped. Nothing while the first decks are still coming.
    static func besideTheList(hasDecks: Bool, waiting: Int) -> String? {
        if hasDecks { return "Choose a deck to study" }
        return waiting > 0 ? nil : "Import a deck to begin"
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
            case .returning: "\(cards). Your earlier progress comes back."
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
    static let promptCopied =
        "Too long for a link. The prompt was copied, so paste it in ChatGPT."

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

    // MARK: Next cards

    static func doneLines(for summary: DeckSummary, at now: Moment = .now) -> [String] {
        ["\(count(summary.studied, "card")) studied"] + nextCards(summary, at: now)
    }

    static func readyLines(for summary: DeckSummary, at now: Moment = .now) -> [String] {
        ["This deck is done for today."] + nextCards(summary, at: now)
    }

    private static func nextCards(_ summary: DeckSummary, at now: Moment) -> [String] {
        var lines: [String] = []
        switch summary.nextCards {
        case .tomorrow(let due, let new):
            let parts = [
                due > 0 ? "\(due.formatted()) due" : nil,
                new > 0 ? "up to \(new.formatted()) new" : nil,
            ]
            lines.append("Tomorrow: " + parts.compactMap(\.self).joined(separator: " and "))
        case .later(let day): lines.append("Next cards: \(date(day, from: StudyDay(now)))")
        case nil: break
        }
        switch summary.newCards {
        case .available: break
        case .usedUp(1): lines.append("Today's new card is used up.")
        case .usedUp(let limit):
            lines.append("Today's \(limit.formatted()) new cards are used up.")
        case .off:
            lines.append("New cards are off. Turn them on in Settings, under New Cards.")
        }
        return lines
    }

    /// Below the choice of what the daily limit counts.
    static func dailyLimit(_ limit: Int, _ counting: NewCardsLimit) -> String {
        guard limit > 0 else { return "New cards are off." }
        let cards = limit == 1 ? "1 new card" : "\(limit.formatted()) new cards"
        return switch counting {
        case .perDeck: "Each deck gives up to \(cards) a day."
        case .allDecks: "All decks together give up to \(cards) a day."
        }
    }

    /// A study day has no time zone, so it is written as the UTC day with the same number.
    private static func date(_ day: StudyDay, from today: StudyDay) -> String {
        var style = Date.FormatStyle(timeZone: .gmt)
            .weekday(.abbreviated).day().month(.abbreviated)
        if day.number - today.number >= 365 { style = style.year() }
        return Date(timeIntervalSince1970: Double(day.number) * 86_400).formatted(style)
    }

    // MARK: Problems

    struct ProblemText: Equatable {
        let title, advice: String
    }

    // MARK: Notifications

    private static var installCommand: String {
        UIDevice.current.userInterfaceIdiom == .pad ? "make install-ipad" : "make install"
    }

    /// Shorter than in Problems, because iOS cuts off a long title and more than two lines.
    static func expiryWarning(_ date: Date) -> ProblemText {
        ProblemText(
            title: "Deck Smash stops opening soon",
            advice: "It works until \(dayAndTime(date)). Run \(installCommand). "
                + "Do not delete it first.")
    }

    static let reminder = ProblemText(title: "Time to study", advice: "Your cards are ready.")

    /// In the Settings row.
    static func reminder(_ model: ReminderModel) -> String {
        guard model.isOn, !model.needsPermission else { return "Off" }
        return ReminderModel.date(minutes: model.minutes)
            .formatted(Date.FormatStyle(timeZone: .gmt).hour().minute())
    }

    static let noProblems = ProblemText(
        title: "No problems", advice: "Everything in your decks can be shown and played.")

    static func expiry(_ date: Date) -> ProblemText {
        ProblemText(
            title: "Deck Smash stops opening on \(dayAndTime(date))",
            advice: "Install it again with \(installCommand), over this one. "
                + "Do not delete it first.")
    }

    /// With the time, because an install can end just after midnight.
    static func dayAndTime(_ date: Date) -> String {
        date.formatted(
            .dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute())
    }

    static func problem(_ problem: Problem) -> ProblemText {
        let cards = count(problem.cards, "card")
        let files = problem.files.count
        let them = files == 1 ? "it" : "them"
        switch problem.kind {
        case .missingFile:
            let effect =
                problem.cards == 0
                ? "\(files == 1 ? "Its" : "Their") cards are missing too."
                : "\(cards) without images and sound."
            return ProblemText(
                title: "\(count(files, "deck file")) missing",
                advice: "\(effect) Import \(them) again.")
        case .unplayableClips:
            let formats = Set(problem.files.map { ($0 as NSString).pathExtension.lowercased() })
                .subtracting([""]).sorted().map { ".\($0)" }
            let list = formats.isEmpty ? "" : " (\(formats.joined(separator: ", ")))"
            return ProblemText(
                title: "\(count(files, "clip")) cannot be played\(list)",
                advice: "\(cards) affected. In Anki, replace \(them) with MP3, then import the "
                    + "deck again.")
        case .missingClips, .missingImages:
            let word = problem.kind == .missingClips ? "clip" : "image"
            return ProblemText(
                title: "\(count(files, word)) missing",
                advice: "\(cards) affected. The deck file does not hold \(them). In Anki, add "
                    + "\(them), then import the deck again.")
        case .webImages:
            return ProblemText(
                title: "\(count(files, "image")) on the web",
                advice: "\(cards) affected. Cards cannot use the internet. In Anki, add "
                    + "\(them) to the deck, then import it again.")
        case .feature(let feature):
            let name = plural(feature)
            return ProblemText(
                title: name.prefix(1).uppercased() + name.dropFirst(),
                advice: "\(cards) affected. Deck Smash cannot show this. The rest of each card is "
                    + "shown.")
        }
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

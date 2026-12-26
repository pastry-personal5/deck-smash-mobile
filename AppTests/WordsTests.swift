import Application
import Domain
import Foundation
import Testing

@testable import DeckSmash

@MainActor @Suite struct WordsTests {
    private let now = Moment(time: 1_798_254_000_000, offset: 540)

    private func card(_ name: String, due days: Int? = nil) -> DeckCard {
        let today = StudyDay(now)
        return DeckCard(
            id: CardID(deck: "A", guid: name, number: 0), package: "", noteID: 0, sibling: name,
            schedule: days.map {
                Schedule(
                    state: .review(due: today.advanced(by: $0)), started: today, studied: today)
            })
    }

    private func lines(_ cards: [DeckCard], limit: Int = 20, started: Int = 0) -> [String] {
        Words.doneLines(
            for: DeckSummary(
                cards, at: now, settings: Settings().applying(.newCardsPerDay(limit)),
                studiedToday: StudiedToday(started: ["A": started], siblings: []),
                studiedTomorrow: StudiedToday(started: [:], siblings: [])), at: now)
    }

    @Test func nextCards() {
        let used = "Today's 20 new cards are used up."
        #expect(
            lines([card("a", due: 1), card("b")], started: 20)
                == ["1 card studied", "Tomorrow: 1 due and up to 1 new", used])
        #expect(lines([card("b")], started: 20).dropFirst() == ["Tomorrow: up to 1 new", used])
        #expect(lines([card("b")], limit: 1, started: 1).last == "Today's new card is used up.")
        #expect(lines([card("a", due: 1)]).last == "Tomorrow: 1 due")
        #expect(
            lines([card("b")], limit: 0)
                == [
                    "0 cards studied",
                    "New cards are off. Turn them on in Settings, under New Cards.",
                ])
    }

    @Test func dailyLimit() {
        #expect(Words.dailyLimit(20, .perDeck) == "Each deck gives up to 20 new cards a day.")
        #expect(
            Words.dailyLimit(1, .allDecks) == "All decks together give up to 1 new card a day.")
        #expect(Words.dailyLimit(0, .perDeck) == "New cards are off.")
    }

    /// The order of day and month follows the region.
    @Test func nextDate() {
        // Noon on 26 December 2026 in Seoul, so 6 days later is Friday 1 January.
        #expect(StudyDay(now).number == 20_813)
        let style = Date.FormatStyle(timeZone: .gmt).weekday(.abbreviated).day().month(.abbreviated)
        let january2027 = Date(timeIntervalSince1970: 1_798_761_600)
        let january2028 = Date(timeIntervalSince1970: 1_830_297_600)
        #expect(lines([card("a", due: 6)]).last == "Next cards: " + january2027.formatted(style))
        let far = january2028.formatted(style.year())
        #expect(lines([card("a", due: 371)]).last == "Next cards: " + far)
    }

    @Test func problems() async throws {
        let sample = try await SampleDeck()
        let problems = try await sample.services.problems.problems(canPlay: { _ in true })
        #expect(
            problems.map { Words.problem($0).title } == [
                "1 clip missing", "2 images missing", "1 image on the web", "Typed answers",
                "Spoken text", "Furigana",
                "Maths", "LaTeX", "Image occlusion", "Tags", "Unknown filters", "Broken templates",
            ])
        // Only what is wrong is named, and each file once. A harmful card has the image `x`.
        #expect(
            problems.flatMap(\.files)
                == ["gone.mp3", "gone.png", "x", "https://example.com/image.png"])

        var list = ProblemList()
        for (guid, file) in [("a", "x.opus"), ("a", "x.opus"), ("b", "x.opus"), ("b", "y.OPUS")] {
            list.add(.unplayableClips, file: file, card: CardID(deck: "A", guid: guid, number: 0))
        }
        let text = Words.problem(try #require(list.problems.first))
        #expect(text.title == "2 clips cannot be played (.opus)")
        #expect(text.advice.hasPrefix("2 cards affected."))
        #expect(list.problems.count == 1)

        var hidden = ProblemList()
        hidden.add(.missingFile, file: "a.apkg", card: nil)
        #expect(
            Words.problem(try #require(hidden.problems.first)).advice
                == "Its cards are missing too. Import it again.")
    }
}

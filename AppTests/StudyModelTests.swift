import Application
import Domain
import Foundation
import Testing

@testable import DeckSmash

@MainActor @Suite struct StudyModelTests {
    @Test func questionAnswerAndTheEnd() async throws {
        let sample = try await SampleDeck()
        let model = StudyModel(
            session: sample.services.study("Card features::3 Harmful"),
            onFailure: { Issue.record($0) })
        model.showAnswer()
        #expect(model.kind == .question)
        await model.start()
        await model.finishRendering()
        #expect(model.side?.html.contains("Still this card") == false)
        model.showAnswer()
        await model.finishRendering()
        #expect(model.kind == .answer)
        #expect(model.side?.html.contains("Still this card") == true)

        let first = model.card?.id
        #expect(model.card?.numbers == StudyNumbers(new: 8, learning: 0, due: 0))
        model.look = CardLook(isDark: true, textScale: 2)
        await model.finishRendering()
        #expect(model.card?.id == first && model.kind == .answer && model.side?.isDark == true)

        // A double tap neither skips a card nor shows its answer.
        await model.next()
        let second = model.card?.id
        await model.next()
        model.showAnswer()
        #expect(model.card?.id == second && model.kind == .question)
        // Not even when the card is ready, but not on the page yet.
        let old = model.side
        while model.side == old { await Task.yield() }
        model.showAnswer()
        #expect(model.kind == .question)
        await model.finishRendering()

        for _ in 0..<6 {
            await model.next()
            await model.finishRendering()
        }
        #expect(!model.isDone)
        #expect(model.kind == .question && model.card?.id != first)
        #expect(model.card?.numbers == StudyNumbers(new: 1, learning: 0, due: 0))
        await model.next()
        #expect(model.isDone && model.cardsShown == 8)
    }

    @Test func everyFeatureHasAName() {
        for feature in CardFeature.allCases { #expect(Words.names[feature] != nil, "\(feature)") }
    }

    @Test func leavingStudyClosesTheCard() async throws {
        let sample = try await SampleDeck()
        let model = AppModel(open: { sample.services }, startFresh: {})
        await model.start()
        model.open(try #require(model.decks.first).deck)
        #expect(model.screen == .study && model.study != nil)
        model.screen = .home
        #expect(model.study == nil)
    }

    @Test func cardWarnings() async throws {
        let cards = try await SampleDeck().cards("2 Not supported")
        var lines: [String] = []
        for card in cards {
            let side = await card.render(.question, look: CardLook())
            let warning = Words.warning(for: side, missing: await card.missing(in: side))
            lines += warning?.lines ?? ["nothing"]
            if warning?.names.isEmpty == false {
                #expect(warning?.names == ["gone.mp3", "gone.png"])
            }
        }
        #expect(
            lines == [
                "Not shown: typed answer", "Not shown: spoken text", "Not shown: furigana",
                "Not shown: maths", "Not shown: LaTeX", "Not shown: image occlusion",
                "Not shown: tags", "Not shown: unknown filter", "Not shown: broken template",
                "Missing: 1 clip, 1 image",
            ])
    }

    @Test func namesMissingMediaOfTheOpenCard() async throws {
        let sample = try await SampleDeck()
        let model = StudyModel(
            session: sample.services.study("Card features::2 Not supported"),
            onFailure: { Issue.record($0) })
        await model.start()
        await model.finishRendering()
        #expect(model.missing == .init(clips: [], images: []))
        for _ in 1..<10 {
            await model.next()
            await model.finishRendering()
        }
        #expect(model.missing == .init(clips: ["gone.mp3"], images: ["gone.png"]))
    }

    @Test func supportedCardsHaveNoWarning() async throws {
        for card in try await SampleDeck().cards("1 Supported") {
            for kind in [CardSide.Kind.question, .answer] {
                let side = await card.render(kind, look: CardLook())
                #expect(Words.warning(for: side, missing: await card.missing(in: side)) == nil)
            }
        }
    }
}

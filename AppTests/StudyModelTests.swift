import Application
import Domain
import Foundation
import Testing

@testable import DeckSmash

@MainActor @Suite struct StudyModelTests {
    private func model(
        _ sample: SampleDeck, _ deck: String, pause: Duration = .zero
    ) -> StudyModel {
        StudyModel(
            session: sample.services.study("Card features::\(deck)"), pause: pause,
            onFailure: { Issue.record($0) })
    }

    /// Shows the answer and grades it.
    private func pass(_ model: StudyModel, _ grade: Grade = .easy) async {
        model.showAnswer()
        await model.finishRendering()
        await model.grade(grade)
        await model.finishRendering()
    }

    @Test func startingStudyReusesThePage() async throws {
        let sample = try await SampleDeck()
        let model = model(sample, "3 Harmful")
        let first = Task {
            await model.start()
            return model.page
        }
        let second = Task {
            await model.start()
            return model.page
        }

        let page = try #require(await first.value)
        #expect(await second.value === page)
        await model.start()
        #expect(model.page === page)
    }

    @Test func questionAnswerAndTheEnd() async throws {
        let sample = try await SampleDeck()
        let model = model(sample, "3 Harmful")
        model.showAnswer()
        #expect(model.kind == .question)
        await model.start()
        await model.finishRendering()
        #expect(model.side?.html.contains("Still this card") == false)
        // A question cannot be graded.
        await model.grade(.easy)
        #expect(model.kind == .question)
        model.showAnswer()
        await model.finishRendering()
        #expect(model.kind == .answer)
        #expect(model.side?.html.contains("Still this card") == true)

        let first = model.card?.id
        #expect(model.card?.numbers == StudyNumbers(new: 8, learning: 0, due: 0))
        model.look = CardLook(isDark: true, textScale: 2)
        await model.finishRendering()
        #expect(model.card?.id == first && model.kind == .answer && model.side?.isDark == true)

        await model.grade(.easy)
        await model.finishRendering()
        for _ in 0..<6 { await pass(model) }
        #expect(model.done == nil)
        #expect(model.kind == .question && model.card?.id != first)
        #expect(model.card?.numbers == StudyNumbers(new: 1, learning: 0, due: 0))
        await pass(model, .again)
        // Nothing else is left, so it comes back at once.
        #expect(model.card?.numbers == StudyNumbers(new: 0, learning: 1, due: 0))
        await pass(model)
        #expect(model.done?.studied == 8)
    }

    @Test func doubleTapsDoNothing() async throws {
        let sample = try await SampleDeck()
        let model = model(sample, "3 Harmful", pause: .seconds(0.3))
        await model.start()
        let first = model.card?.id
        // The question is not on screen yet, or only since a moment.
        for _ in 0..<500 where model.side == nil {
            try await Task.sleep(for: .milliseconds(10))
        }
        try #require(model.side != nil)
        model.showAnswer()
        #expect(model.kind == .question)
        await model.finishRendering()

        model.showAnswer()
        let question = model.side
        for _ in 0..<500 where model.side == question {
            try await Task.sleep(for: .milliseconds(10))
        }
        try #require(model.side != question)
        await model.grade(.easy)
        #expect(model.card?.id == first && model.kind == .answer)
        await model.finishRendering()

        await model.grade(.easy)
        let second = model.card?.id
        await model.grade(.easy)
        model.showAnswer()
        #expect(second != first && model.card?.id == second && model.kind == .question)
    }

    @Test func aGradeThatIsNotSaved() async throws {
        let sample = try await SampleDeck()
        let model = model(sample, "3 Harmful")
        await model.start()
        await model.finishRendering()
        model.showAnswer()
        await model.finishRendering()
        let card = model.card?.id
        try sample.lock(true)
        await model.grade(.good)
        #expect(model.hasGradeFailed && model.card?.id == card && model.kind == .answer)
        try sample.lock(false)
        model.hasGradeFailed = false
        await model.grade(.good)
        #expect(!model.hasGradeFailed && model.card?.id != card)
    }

    @Test func everyFeatureHasAName() {
        for feature in CardFeature.allCases { #expect(Words.names[feature] != nil, "\(feature)") }
    }

    @Test func onlyHomeClosesTheCard() async throws {
        let sample = try await SampleDeck()
        let model = AppModel(open: { sample.services }, startFresh: {})
        await model.start()
        model.open(try #require(model.decks.last))
        let ready = try #require(model.ready)
        #expect(model.screen == .home && model.study == nil)
        await ready.load()
        #expect(ready.numbers.new == 8 && !ready.isDone)
        model.studyNow()
        #expect(model.screen == .study && model.ready == nil && model.hasOpenCard)

        let study = try #require(model.study)
        await study.start()
        await study.finishRendering()
        study.showAnswer()
        await study.finishRendering()
        let card = try #require(study.card?.id)
        let answer = try #require(study.side)
        try #require(study.kind == .answer)

        model.screen = .importing
        model.screen = .problems
        model.screen = .study
        #expect(model.study === study)
        await study.start()
        #expect(study.card?.id == card && study.kind == .answer && study.side == answer)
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
        let model = model(sample, "2 Not supported")
        await model.start()
        await model.finishRendering()
        #expect(model.missing == .init(clips: [], images: []))
        for _ in 1..<10 { await pass(model) }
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

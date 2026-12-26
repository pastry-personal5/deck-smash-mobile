import Domain
import Foundation
import Testing

@testable import DeckSmash

@MainActor @Suite struct StudyPromptTests {
    private let deck = "Card features::3 Harmful"

    private func start(
        _ sample: SampleDeck, fields: AskAIModel = AskAIModel()
    ) async -> StudyModel {
        let study = StudyModel(
            session: sample.services.study(deck), pause: .zero,
            askAI: fields, onFailure: { Issue.record($0) })
        study.isOnScreen = true
        await study.start()
        await study.finishRendering()
        return study
    }

    @Test func appearsOnlyOnAnAnswerWithAWordAndDisappearsWhenDone() async throws {
        let sample = try await SampleDeck()
        let study = await start(sample)
        #expect(study.askWord == nil)
        study.showAnswer()
        await study.finishRendering()
        #expect(study.askWord != nil)
        for _ in 0..<8 where !study.isOver {
            await study.grade(.easy)
            await study.finishRendering()
            study.showAnswer()
            await study.finishRendering()
        }
        #expect(study.done != nil && study.askWord == nil)
    }

    @Test func disappearsWhenADeletedDeckFinishesItsOpenCard() async throws {
        let sample = try await SampleDeck()
        let study = await start(sample)
        study.showAnswer()
        await study.finishRendering()
        #expect(study.askWord != nil)
        let group = try #require(try await sample.services.browse.details(of: deck)).group
        _ = try await sample.services.removeDeck.remove(group, at: .now)
        await study.grade(.easy)
        #expect(study.kind == .answer && study.isDeckDeleted && study.askWord == nil)
    }

    @Test func readsTheCurrentWordFieldWhenTheSelectionIsEmpty() async throws {
        let sample = try await SampleDeck()
        let fields = AskAIModel()
        fields.browse = sample.services.browse
        fields.setting = sample.services.changeSetting
        await fields.load()
        let study = await start(sample, fields: fields)
        study.showAnswer()
        await study.finishRendering()
        #expect(study.askWord == "Nothing else may happen.")
        let type = try #require(fields.types.first { $0.name == "Sample 23 Script" })
        await fields.choose("Extra", for: type)
        let expected = "Still this card."
        #expect(study.askWord == expected)
        var opened: URL?
        study.openLink = { opened = $0 }
        let template = try #require(
            PromptTemplate(name: "Test", app: .chatGPT, text: "{selection}"))
        await study.ask(template, readSelection: { "\n" })
        #expect(opened == PromptLink.url(app: .chatGPT, prompt: expected))
    }

    @Test func copiesLongPromptsAndClearsTheNoticeOnTheNextTemplate() async throws {
        let sample = try await SampleDeck()
        let study = await start(sample)
        study.showAnswer()
        await study.finishRendering()
        let template = try #require(
            PromptTemplate(name: "Test", app: .chatGPT, text: "{selection}"))
        let long = String(repeating: "한", count: PromptLink.maxEncodedLength / 9 + 1)
        var copied: String?
        var opened: URL?
        study.openLink = { opened = $0 }

        await study.ask(template, copy: { copied = $0 }, readSelection: { long })
        #expect(study.didCopyPrompt && copied == long && opened == nil)

        await study.ask(template, readSelection: { "한국어\nsecond line" })
        #expect(!study.didCopyPrompt)
        #expect(opened == PromptLink.url(app: .chatGPT, prompt: "한국어\nsecond line"))
    }

    @Test func dropsAReadIfTheCardChangedWhileItWaited() async throws {
        let sample = try await SampleDeck()
        let study = await start(sample)
        study.showAnswer()
        await study.finishRendering()
        let first = study.card?.id
        let template = try #require(
            PromptTemplate(name: "Test", app: .chatGPT, text: "{selection}"))
        study.openLink = { _ in Issue.record("Opened a prompt from the previous card") }
        await study.ask(
            template, copy: { _ in Issue.record("Copied a prompt from the previous card") },
            readSelection: {
                await study.grade(.easy)
                await study.finishRendering()
                study.showAnswer()
                await study.finishRendering()
                return "previous card"
            })
        #expect(study.card?.id != first && !study.didCopyPrompt)
    }
}

import Application
import Domain
import Foundation
import Testing

@testable import DeckSmash

/// The list beside the card, and what must not change with the width.
@MainActor @Suite struct WideWindowTests {
    private let sample: SampleDeck
    private let model: AppModel
    private let deck = "Card features::3 Harmful"

    init() async throws {
        let sample = try await SampleDeck()
        self.sample = sample
        model = AppModel(open: { sample.services }, startFresh: {})
        await model.start()
        model.isWide = true
    }

    private func entry(_ name: String) throws -> BrowseLibrary.Entry {
        try #require(model.decks.first { $0.deck.name == name })
    }

    private func study() async throws -> StudyModel {
        model.open(try entry(deck))
        model.studyNow()
        let study = try #require(model.study)
        await study.start()
        await study.finishRendering()
        return study
    }

    private func grade(_ study: StudyModel) async {
        study.showAnswer()
        await study.finishRendering()
        await study.grade(.easy)
        await study.finishRendering()
    }

    /// Taps decks while the grade of the open card is being saved.
    private func tap(_ names: [String], whileSaving study: StudyModel) async throws {
        study.showAnswer()
        await study.finishRendering()
        let entries = try names.map(entry)
        let grading = Task { await study.grade(.easy) }
        for _ in 0..<1_000_000 where !study.isSaving { await Task.yield() }
        try #require(study.isSaving)
        for entry in entries { model.open(entry) }
        #expect(model.study === study && model.ready == nil)
        await grading.value
    }

    private func storedNumbers() async throws -> [StudyNumbers] {
        try await sample.services.browse.decks(at: .now).map(\.numbers)
    }

    @Test func homeLeadsToTheOpenCard() async throws {
        #expect(model.home == .home && model.openDeck == nil)
        model.open(try entry(deck))
        #expect(model.home == .home && model.openDeck == deck)
        let study = try await study()
        #expect(model.home == .study && model.openDeck == deck)
        model.screen = .settings
        model.screen = model.home
        #expect(model.study === study)
        // The width changes no state, only where Home leads.
        model.isWide = false
        #expect(model.study === study && model.screen == .study && model.home == .home)
    }

    @Test func anotherDeckOnReady() throws {
        model.open(try entry(deck))
        let first = try #require(model.ready)
        model.open(try entry(deck))
        let second = try #require(model.ready)
        #expect(second !== first && second.deck == deck)
        model.open(model.decks[0])
        #expect(model.openDeck == model.decks[0].deck.name && model.openDeck != deck)
    }

    @Test(arguments: [true, false]) func aDeckDuringStudy(isSame: Bool) async throws {
        await grade(try await study())
        let other = isSame ? deck : model.decks[0].deck.name
        model.open(try entry(other))
        #expect(model.study == nil && model.screen == .home && model.ready?.deck == other)
        #expect(try await storedNumbers().last?.new == 7)
    }

    @Test func aTapWaitsForTheGrade() async throws {
        let study = try await study()
        let names = model.decks.map(\.deck.name)
        try await tap([names[0], names[1]], whileSaving: study)
        // The last one tapped.
        #expect(model.ready?.deck == names[1] && model.study == nil && model.screen == .home)
        #expect(model.decks.last?.numbers.new == 7)
    }

    @Test func aTapWhenTheGradeIsNotSaved() async throws {
        let study = try await study()
        try sample.lock(true)
        try await tap([model.decks[0].deck.name], whileSaving: study)
        #expect(study.hasGradeFailed && model.study === study && model.ready == nil)
        try sample.lock(false)
        study.hasGradeFailed = false
        // The tap is forgotten.
        await study.grade(.easy)
        #expect(study.kind == .question && model.study === study && model.ready == nil)
        #expect(try await storedNumbers().last?.new == 7)
    }

    @Test func aTapIsForgottenOnAnotherScreen() async throws {
        let study = try await study()
        study.onSaved = { [model, onSaved = study.onSaved] isSaved in
            // The user was faster than the saving.
            model.screen = .settings
            onSaved(isSaved)
        }
        try await tap([model.decks[0].deck.name], whileSaving: study)
        #expect(model.screen == .settings && model.study === study && model.ready == nil)
    }

    @Test func aClosedCardDoesNotCloseTheNextOne() async throws {
        let old = try await study()
        let new = try await study()
        #expect(old !== new)
        old.onDeckGone()
        #expect(model.study === new && model.screen == .study)
        new.onDeckGone()
        #expect(model.study == nil && model.screen == .home && model.openDeck == nil)
    }

    @Test func onlyASavedImportClosesTheCard() async throws {
        let study = try await study()
        let url = try #require(Bundle(for: SampleDeck.self).resourceURL)
            .appending(path: "Decks/legacy1.apkg")
        model.imports.open([url])
        model.imports.cancel()
        #expect(model.study === study && model.screen == .study)
        await model.imports.onSaved()
        #expect(model.study == nil && model.screen == .home && model.openDeck == nil)
    }

    @Test func twoViewsStartOneCard() async throws {
        model.open(try entry(deck))
        model.studyNow()
        let study = try #require(model.study)
        // The first view goes away while the card is loading.
        let view = Task { await study.start() }
        await Task.yield()
        view.cancel()
        await study.start()
        let page = try #require(study.page)
        #expect(model.state == .ready && study.card != nil)
        await view.value
        await study.start()
        #expect(study.page === page)
    }

    @Test func onePageHasOneHolder() async throws {
        let study = try await study()
        let (stack, split) = (UUID(), UUID())
        study.takePage(stack)
        study.takePage(split)
        #expect(study.pageHolder == stack)
        study.leavePage(split)
        #expect(study.pageHolder == stack)
        study.leavePage(stack)
        study.takePage(split)
        #expect(study.pageHolder == split)
    }

    @Test func numbersFollowEachGrade() async throws {
        let study = try await study()
        for _ in 0..<7 {
            await grade(study)
            #expect(try await model.decks.map(\.numbers) == storedNumbers())
        }
        #expect(study.done == nil && model.decks.last?.numbers.new == 1)
        // No card comes after this one.
        await grade(study)
        #expect(study.done != nil && !model.hasOpenCard && model.openDeck == deck)
        #expect(model.decks.last?.numbers == StudyNumbers(new: 0, learning: 0, due: 0))
    }

    @Test func numbersWaitForHomeInANarrowWindow() async throws {
        model.isWide = false
        await grade(try await study())
        #expect(model.decks.last?.numbers.new == 8)
        #expect(try await storedNumbers().last?.new == 7)
    }

    @Test func besideTheList() {
        #expect(Words.besideTheList(hasDecks: true, waiting: 1) == "Choose a deck to study")
        #expect(Words.besideTheList(hasDecks: false, waiting: 0) == "Import a deck to begin")
        #expect(Words.besideTheList(hasDecks: false, waiting: 1) == nil)
    }
}

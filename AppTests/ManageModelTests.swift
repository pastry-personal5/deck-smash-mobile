import Application
import Domain
import Foundation
import Testing

@testable import DeckSmash

@MainActor @Suite struct ManageModelTests {
    private let sample: SampleDeck
    private let model: AppModel
    private var manage: ManageModel { model.manage }
    private let deck = "Card features::3 Harmful"

    init() async throws {
        let sample = try await SampleDeck()
        self.sample = sample
        model = AppModel(open: { sample.services }, startFresh: {})
        await model.start()
    }

    private func importFile(_ name: String) async throws {
        let url = try #require(Bundle(for: SampleDeck.self).resourceURL).appending(path: name)
        let file = try await sample.services.importDeck.read(url)
        try await sample.services.importDeck.save([file], renames: [:], at: .now)
    }

    private func study() async throws -> StudyModel {
        model.open(try #require(model.decks.first { $0.deck.name == deck }))
        model.studyNow()
        let study = try #require(model.study)
        await study.start()
        await study.finishRendering()
        return study
    }

    @Test func decksOfOneFileAreSelectedTogether() async throws {
        try await importFile("Decks/legacy1.apkg")
        model.screen = .manage
        await manage.load()
        #expect(manage.contents?.decks.count == 5 && manage.selection == nil)
        manage.select()
        manage.askAboutSelection()
        #expect(manage.question == nil)
        manage.toggle(deck)
        #expect(manage.selection?.count == 3)
        manage.toggle("Card features::1 Supported")
        #expect(manage.selection == [])
        manage.toggle(deck)
        model.screen = .home
        #expect(manage.selection == nil)
    }

    @Test(arguments: [true, false])
    func deletingClosesCardAndReady(isStudying: Bool) async throws {
        model.isWide = true
        if isStudying {
            _ = try await study()
        } else {
            model.open(try #require(model.decks.last))
            await model.ready?.load()
        }
        let ready = model.ready
        model.screen = .manage
        await manage.open(deck)
        #expect(manage.details?.alsoInFiles.count == 2)
        manage.askAboutDetails()
        await manage.delete(try #require(manage.question))
        #expect(model.study == nil && model.ready == nil && ready?.isDeckDeleted != true)
        #expect(model.decks.isEmpty && model.openDeck == nil && model.home == .home)
        #expect(model.screen == .manage && manage.openDeck == nil && manage.question == nil)
        #expect(manage.contents?.decks.isEmpty == true && model.unsaved == nil)
    }

    /// The user can go back to the card while the deck is still being deleted.
    @Test func deletingTheDeckOnScreenGoesHome() async throws {
        _ = try await study()
        model.screen = .manage
        await manage.open(deck)
        manage.askAboutDetails()
        let question = try #require(manage.question)
        model.screen = .study
        await manage.delete(question)
        #expect(model.study == nil && model.screen == .home)
    }

    @Test func anotherDeckKeepsItsCard() async throws {
        try await importFile("Decks/legacy1.apkg")
        let study = try await study()
        model.screen = .manage
        await manage.load()
        let other = try #require(
            manage.contents?.decks.map(\.deck).first { !$0.hasPrefix("Card features") })
        manage.select()
        manage.toggle(other)
        manage.askAboutSelection()
        await manage.delete(try #require(manage.question))
        #expect(model.study === study && model.hasOpenCard && manage.selection == nil)
        #expect(model.decks.count == 3)
    }

    @Test func asksAgainIfMoreDecksJoined() async throws {
        await manage.load()
        manage.select()
        manage.toggle(deck)
        manage.askAboutSelection()
        let question = try #require(manage.question)
        // The user saw only one of the three.
        let old = DeckGroups(decks: ["x": [deck]], awaited: [:]).group(of: [deck])
        await manage.delete(.init(group: old))
        #expect(manage.question == question && manage.selection?.count == 3)
        #expect(model.decks.count == 3)
    }

    @Test func nothingIsDeletedIfSavingFails() async throws {
        await manage.open(deck)
        manage.askAboutDetails()
        let question = try #require(manage.question)
        try sample.lock(true)
        await manage.delete(question)
        // The screen can be closed by now.
        #expect(model.unsaved == .deletion && !manage.isDeleting && model.state == .ready)
        try sample.lock(false)
        await model.loadDecks()
        #expect(model.decks.count == 3)
    }

    // MARK: Today

    @Test func todayIsLessThanTheSum() async throws {
        await model.loadToday()
        #expect(model.today?.new == 30)
        await model.newCards.choose(.allDecks)
        await model.loadToday()
        #expect(model.decks.map(\.numbers.new).reduce(0, +) == 30)
        #expect(model.today?.new == 20)
    }

    // MARK: New cards a day

    @Test func oneEditIsSavedOnce() async throws {
        let cards = model.newCards
        await cards.choose(.allDecks)
        var saved = 0
        cards.onSaved = { saved += 1 }
        await cards.load()
        #expect(cards.limit == 20)
        cards.type("1")
        cards.type("12a34")
        #expect(cards.text == "123" && cards.limit == 20)
        cards.type("012")
        // A sync does not replace what the user is typing.
        await cards.load()
        #expect(cards.text == "012")
        // The end of editing and leaving the app come together.
        async let first: Void = cards.save()
        async let second: Void = cards.save()
        _ = await (first, second)
        #expect(saved == 1 && cards.text == "12" && cards.limit == 12)
        #expect(try await sample.services.changeSetting.settings().newCardsPerDay == 12)
        await model.loadToday()
        #expect(model.today?.new == 12)

        cards.type("")
        await cards.save()
        #expect(saved == 1 && cards.text == "12")
    }

    /// Going back to Settings loads the limit while it is being saved.
    @Test func loadingWhileSavingKeepsTheNewLimit() async throws {
        let cards = model.newCards
        await cards.load()
        for limit in 1...20 {
            cards.type("\(limit)")
            async let loaded: Void = cards.load()
            async let saved: Void = cards.save()
            async let loadedAgain: Void = cards.load()
            _ = await (loaded, saved, loadedAgain)
            #expect(cards.limit == limit && cards.text == "\(limit)")
        }
    }

    @Test func aLimitThatIsNotSaved() async throws {
        let cards = model.newCards
        await cards.load()
        cards.type("5")
        try sample.lock(true)
        await cards.save()
        try sample.lock(false)
        #expect(model.unsaved == .setting && cards.limit == 20 && cards.text == "20")
    }

    @Test func theLimitCountsPerDeckOrForAll() async throws {
        let cards = model.newCards
        var saved = 0
        cards.onSaved = { saved += 1 }
        await cards.load()
        #expect(cards.counting == .perDeck)
        await cards.choose(.perDeck)
        #expect(saved == 0)
        // A choice neither saves nor replaces what the user is typing.
        cards.type("5")
        await cards.choose(.allDecks)
        #expect(saved == 1 && cards.text == "5" && cards.limit == 20)
        await cards.save()
        let settings = try await sample.services.changeSetting.settings()
        #expect(settings.newCardsLimit == .allDecks && settings.newCardsPerDay == 5)
        await cards.load()
        #expect(cards.counting == .allDecks && cards.limit == 5)
        let sample = sample
        let reopened = AppModel(open: { try await sample.reopen() }, startFresh: {})
        await reopened.start()
        await reopened.newCards.load()
        #expect(reopened.newCards.counting == .allDecks && reopened.newCards.limit == 5)

        try sample.lock(true)
        await cards.choose(.perDeck)
        try sample.lock(false)
        #expect(model.unsaved == .setting && cards.counting == .allDecks && !cards.isChoosing)
    }

    // MARK: Words

    private func question(
        _ decks: Set<String>, file: String? = nil, waits: Bool = false
    ) -> ManageModel.Question {
        let groups = DeckGroups(decks: ["old": decks], awaited: waits ? ["old": ["new"]] : [:])
        return .init(group: groups.group(of: decks, files: ["old"]), file: file)
    }

    @Test func deleteQuestions() {
        let one = Words.deleteQuestion(question(["A"]), hasSyncFolder: true)
        #expect(one.title == "Delete \"A\"?")
        #expect(
            one.text == "It is deleted from all your devices. Your progress is kept, and importing "
                + "the deck again brings it back.")
        let two = Words.deleteQuestion(question(["A", "B"], waits: true), hasSyncFolder: true)
        #expect(two.title == "Delete 2 decks?")
        #expect(
            two.text == "They are deleted from all your devices. A newer file that has not arrived "
                + "yet is deleted too. Your progress is kept, and importing the decks again "
                + "brings them back.")
        let file = Words.deleteQuestion(question([], file: "a.apkg"), hasSyncFolder: false)
        #expect(file.title == "Delete \"a.apkg\"?")
        #expect(file.text.hasPrefix("Your progress is kept"))
        #expect(
            [0, 1, 2].map(Words.deleteButton) == ["Delete", "Delete 1 Deck", "Delete 2 Decks"])
    }

    @Test func filesThatAreNotReady() {
        let file = PackageStatus(hash: "h", file: "a.apkg", isOnDevice: false, hasCards: false)
        var status = SyncStatus()
        #expect(
            Words.notReady(file, status: status) == "a.apkg: missing on \(Words.thisDevice)")
        status.access = .open
        #expect(Words.notReady(file, status: status) == "a.apkg: waiting for iCloud")
        status.withoutSpace = ["h"]
        #expect(Words.notReady(file, status: status) == "a.apkg: not enough space")
        status.damaged = ["h"]
        #expect(Words.notReady(file, status: status) == "a.apkg: damaged in the sync folder")
    }

    @Test func cardsLeftToday() {
        func words(_ new: Int, _ due: Int) -> String {
            Words.leftToday(StudyNumbers(new: new, learning: 0, due: due))
        }
        #expect(words(20, 45) == "65 cards left today" && words(0, 1) == "1 card left today")
        #expect(words(0, 0) == "Nothing left today")
    }
}

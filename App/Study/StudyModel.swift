import Application
import Domain
import Foundation
import Observation

/// The open card of one deck. It outlives the Study screen, so that the user can come back to it.
@MainActor @Observable
final class StudyModel {
    private(set) var page: CardPage?
    private(set) var card: StudyCard?
    private(set) var isDone = false
    /// Loads after the deck is found complete.
    private(set) var done: DeckSummary?
    private(set) var savedReviews: Set<UUID> = []
    /// Another device deleted the deck.
    private(set) var isDeckDeleted = false
    private(set) var kind = CardSide.Kind.question
    private(set) var didCopyPrompt = false
    /// The side on screen, once it is ready.
    private(set) var side: CardSide?
    private(set) var missing = StudyCard.Missing(clips: [], images: [])
    /// The last grade could not be saved, and the card is still open.
    var hasGradeFailed = false
    var look = CardLook() { didSet { if look != oldValue { render() } } }

    /// While a grade is being saved.
    private(set) var isSaving = false
    /// The view that shows the page. WebKit stops the app if a second one takes it too early.
    private(set) var pageHolder: UUID?

    /// Other apps' sound changes only while Study is on screen.
    var isOnScreen = false { didSet { updateSound() } }
    var isMenuOpen = false { didSet { if isMenuOpen { sound.stop() } } }

    @ObservationIgnored var openLink: (URL) -> Void = { _ in }
    /// Whether the grade was saved. Comes before the next card.
    @ObservationIgnored var onSaved: (Bool) -> Void = { _ in }
    /// After a saved grade, once it is known what follows.
    @ObservationIgnored var onGraded: () async -> Void = {}
    @ObservationIgnored var onDone: () -> Void = {}
    /// The deck has another name now.
    @ObservationIgnored var onDeckGone: () -> Void = {}
    let sound = CardSound()
    private let session: StudySession
    private let soundModel: SoundModel
    private let askAI: AskAIModel
    private var askRequest = 0
    private let onFailure: (any Error) -> Void
    /// How long a new side ignores taps, so that a double tap does not count for the next button.
    private let pause: Duration
    private var starting: Task<Void, Never>?
    private var rendering: Task<Void, Never>?
    private var pausing: Task<Void, Never>?
    /// Until a new side is on screen. Then its sound starts.
    private var isNewSide = false
    private var isReady = false

    /// Whether no card is open any more.
    var isOver: Bool { isDone || isDeckDeleted }

    init(
        session: StudySession, pause: Duration = .seconds(0.3), askAI: AskAIModel = AskAIModel(),
        soundModel: SoundModel = SoundModel(),
        onFailure: @escaping (any Error) -> Void
    ) {
        self.session = session
        self.pause = pause
        self.soundModel = soundModel
        self.askAI = askAI
        self.onFailure = onFailure
    }

    func deckName() async throws -> String { try await session.deckName() }

    /// Only once, also if the view that asked first goes away meanwhile.
    func start() async {
        if starting == nil { starting = Task { await openPage() } }
        await starting?.value
    }

    private func openPage() async {
        do {
            page = try await CardPage(
                openLink: { [weak self] in self?.openLink($0) },
                play: { [weak self] in self?.playSound($0) })
            await next()
        } catch {
            onFailure(error)
        }
    }

    /// Does nothing until the view that has the page has left it.
    func takePage(_ view: UUID) { if pageHolder == nil { pageHolder = view } }

    func leavePage(_ view: UUID) { if pageHolder == view { pageHolder = nil } }

    func showAnswer() {
        guard kind == .question, isReady else { return }
        show(.answer)
    }

    var askWord: String? {
        guard kind == .answer, !isOver else { return nil }
        return card?.word(fields: askAI.wordFields)
    }

    func ask(
        _ template: PromptTemplate, copy: (String) -> Void = { _ in },
        readSelection: (() async -> String?)? = nil
    ) async {
        guard isOnScreen, isReady, askWord != nil else { return }
        askRequest += 1
        let request = askRequest
        didCopyPrompt = false
        let selection: String?
        if let readSelection {
            selection = await readSelection()
        } else {
            selection = await page?.selectedText()
        }
        guard !Task.isCancelled, isOnScreen, isReady, askRequest == request,
            let word = askWord
        else { return }
        let prompt = template.fill(word: word, selection: selection)
        if let url = PromptLink.url(app: template.app, prompt: prompt) {
            openLink(url)
        } else {
            copy(prompt)
            didCopyPrompt = true
        }
    }

    /// Saves the grade, then shows the next card.
    func grade(_ grade: Grade) async {
        guard kind == .answer, isReady else { return }
        isReady = false
        isSaving = true
        sound.stop()
        do {
            if let id = try await session.saveGrade(grade, at: .now) { savedReviews.insert(id) }
        } catch {
            isSaving = false
            isReady = true
            hasGradeFailed = true
            onSaved(false)
            return
        }
        isSaving = false
        onSaved(true)
        await next()
        await onGraded()
    }

    private func next() async {
        do {
            if let next = try await session.next(at: .now) {
                card = next
                show(.question)
            } else {
                switch try await session.deckState() {
                case .here:
                    isDone = true
                    updateSound()
                    onDone()
                    done = try await session.summary(at: .now)
                case .moved: onDeckGone()
                case .deleted:
                    isDeckDeleted = true
                    updateSound()
                    onDone()
                }
            }
        } catch {
            onFailure(error)
        }
    }

    private func show(_ kind: CardSide.Kind) {
        self.kind = kind
        askRequest += 1
        didCopyPrompt = false
        isReady = false
        isNewSide = true
        sound.stop()
        render()
    }

    /// Also when only the look has changed. The sound then does not start again.
    private func render() {
        guard let card, let page else { return }
        rendering?.cancel()
        rendering = Task { [kind, look] in
            let side = await card.render(kind, look: look)
            // A newer side must not be replaced by this one.
            if Task.isCancelled { return }
            self.side = side
            missing = StudyCard.Missing(clips: [], images: [])
            await page.show(side.html, media: card.media)
            if Task.isCancelled { return }
            if isNewSide {
                isNewSide = false
                playByItself(side, of: card)
                pausing = Task {
                    try? await Task.sleep(for: pause)
                    isReady = true
                }
            }
            // Reads every clip and image, which the card does not have to wait for.
            let missing = await card.missing(in: side)
            if !Task.isCancelled { self.missing = missing }
        }
    }

    // MARK: Sound

    private func updateSound() {
        if isOnScreen && !isOver {
            sound.choice = sound.choice ?? soundModel.choice
        } else {
            sound.choice = nil
        }
    }

    private func playByItself(_ side: CardSide, of card: StudyCard) {
        guard card.autoplay, !isMenuOpen else { return }
        sound.play(side.sounds.filter { !$0.isRepeated }.map(\.file), from: card.media)
    }

    /// For the play button with this number.
    private func playSound(_ index: Int) {
        guard let card, let side, side.sounds.indices.contains(index) else { return }
        sound.play([side.sounds[index].file], from: card.media)
    }

    /// Waits until the current side takes taps. Only tests need this.
    func finishRendering() async {
        await rendering?.value
        await pausing?.value
    }
}

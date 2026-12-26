import Application
import Domain
import Foundation
import Observation

/// The open card of one deck. It outlives the Study screen, so that the user can come back to it.
@MainActor @Observable
final class StudyModel {
    private(set) var page: CardPage?
    private(set) var card: StudyCard?
    /// Set when the deck has nothing left.
    private(set) var done: DeckSummary?
    private(set) var kind = CardSide.Kind.question
    /// The side on screen, once it is ready.
    private(set) var side: CardSide?
    private(set) var missing = StudyCard.Missing(clips: [], images: [])
    /// The last grade could not be saved, and the card is still open.
    var hasGradeFailed = false
    var look = CardLook() { didSet { if look != oldValue { render() } } }

    /// Other apps' sound changes only while Study is on screen.
    var isOnScreen = false { didSet { updateSound() } }
    var isMenuOpen = false { didSet { if isMenuOpen { sound.stop() } } }

    @ObservationIgnored var openLink: (URL) -> Void = { _ in }
    @ObservationIgnored var onDone: () -> Void = {}
    /// Another device renamed or deleted the deck.
    @ObservationIgnored var onDeckGone: () -> Void = {}
    let sound = CardSound()
    private let session: StudySession
    private let onFailure: (any Error) -> Void
    /// How long a new side ignores taps, so that a double tap does not count for the next button.
    private let pause: Duration
    private var rendering: Task<Void, Never>?
    private var pausing: Task<Void, Never>?
    /// Until a new side is on screen. Then its sound starts.
    private var isNewSide = false
    private var isReady = false

    init(
        session: StudySession, pause: Duration = .seconds(0.3),
        onFailure: @escaping (any Error) -> Void
    ) {
        self.session = session
        self.pause = pause
        self.onFailure = onFailure
    }

    func start() async {
        guard page == nil else { return }
        do {
            page = try await CardPage(
                openLink: { [weak self] in self?.openLink($0) },
                play: { [weak self] in self?.playSound($0) })
            await next()
        } catch {
            onFailure(error)
        }
    }

    func showAnswer() {
        guard kind == .question, isReady else { return }
        show(.answer)
    }

    /// Saves the grade, then shows the next card.
    func grade(_ grade: Grade) async {
        guard kind == .answer, isReady else { return }
        isReady = false
        sound.stop()
        do {
            try await session.grade(grade, at: .now)
        } catch {
            isReady = true
            hasGradeFailed = true
            return
        }
        await next()
    }

    private func next() async {
        do {
            if let next = try await session.next(at: .now) {
                card = next
                show(.question)
            } else if try await session.hasDeck() {
                done = try await session.summary(at: .now)
                updateSound()
                onDone()
            } else {
                onDeckGone()
            }
        } catch {
            onFailure(error)
        }
    }

    private func show(_ kind: CardSide.Kind) {
        self.kind = kind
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

    private func updateSound() { sound.isOn = isOnScreen && done == nil }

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

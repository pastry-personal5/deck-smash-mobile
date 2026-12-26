import Application
import Domain
import Foundation
import Observation

/// The open card. For now, Next Card takes the place of the grades, and nothing is recorded.
@MainActor @Observable
final class StudyModel {
    private(set) var page: CardPage?
    private(set) var card: StudyCard?
    private(set) var cardsShown = 0
    /// The last card is behind us.
    private(set) var isDone = false
    private(set) var kind = CardSide.Kind.question
    /// The side on screen, once it is ready.
    private(set) var side: CardSide?
    private(set) var missing = StudyCard.Missing(clips: [], images: [])
    var look = CardLook() { didSet { if look != oldValue { render() } } }

    @ObservationIgnored var openLink: (URL) -> Void = { _ in }
    private let session: StudySession
    private let onFailure: (any Error) -> Void
    private var rendering: Task<Void, Never>?
    /// Until the new card is on screen, so that a double tap neither skips it nor shows its answer.
    private var isChangingCard = false

    init(session: StudySession, onFailure: @escaping (any Error) -> Void) {
        self.session = session
        self.onFailure = onFailure
    }

    func start() async {
        guard page == nil else { return }
        do {
            // Sound comes with P1-M11. Until then, a play button does nothing.
            page = try await CardPage(
                openLink: { [weak self] in self?.openLink($0) }, play: { _ in })
            await next()
        } catch {
            onFailure(error)
        }
    }

    func next() async {
        guard !isChangingCard else { return }
        isChangingCard = true
        do {
            guard let next = try await session.next(at: .now) else {
                isDone = true
                return
            }
            card = next
            cardsShown += 1
            kind = .question
            render()
        } catch {
            onFailure(error)
        }
    }

    func showAnswer() {
        guard kind == .question, !isChangingCard, side != nil else { return }
        kind = .answer
        render()
    }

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
            isChangingCard = false
            // Reads every clip and image, which the card does not have to wait for.
            let missing = await card.missing(in: side)
            if !Task.isCancelled { self.missing = missing }
        }
    }

    /// Waits for the current side. Only tests need this.
    func finishRendering() async { await rendering?.value }
}

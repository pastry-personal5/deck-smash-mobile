import Domain
import Foundation

/// The cards of one deck. For now it goes through them once in deck order, and records nothing.
public actor StudySession {
    private let store: any Store
    private let library: any PackageLibrary
    private let deck: String
    private var cards: [DeckCard]?
    /// Cards of one deck can come from several files.
    private var media: [String: PackageMedia] = [:]

    public init(deck: String, store: any Store, library: any PackageLibrary) {
        self.deck = deck
        self.store = store
        self.library = library
    }

    /// Nothing when the deck has no more cards.
    public func next() throws -> StudyCard? {
        var left = try cards ?? store.read { try $0.cards(in: deck) }.reversed()
        defer { cards = left }
        while let card = left.popLast() {
            // The deck may have changed since its cards were listed.
            guard let (note, type) = try store.read({ try $0.note(of: card) }) else { continue }
            let media = media[card.package] ?? library.media(of: card.package)
            self.media[card.package] = media
            return StudyCard(
                id: card.id, renderer: CardRenderer(note: note, type: type, card: card.id),
                media: media)
        }
        return nil
    }
}

/// A card with all that is needed to show it.
public struct StudyCard: Sendable {
    public struct Missing: Equatable, Sendable {
        public let clips: [String]
        public let images: [String]

        public init(clips: [String], images: [String]) {
            self.clips = clips
            self.images = images
        }
    }

    public let id: CardID
    public let media: PackageMedia
    private let renderer: CardRenderer

    init(id: CardID, renderer: CardRenderer, media: PackageMedia) {
        self.id = id
        self.renderer = renderer
        self.media = media
    }

    @concurrent
    public func render(_ side: CardSide.Kind, look: CardLook) async -> CardSide {
        renderer.render(side, look: look)
    }

    /// The media of a side that cannot be read, each once. Ends early if cancelled, because the
    /// images of the next card wait for the same file.
    @concurrent
    public func missing(in side: CardSide) async -> Missing {
        var clips: [String] = []
        for sound in side.sounds where !clips.contains(sound.file) && !Task.isCancelled {
            if await media.data(sound.file) == nil { clips.append(sound.file) }
        }
        var images: [String] = []
        for image in side.images where !Task.isCancelled {
            if await media.data(image) == nil { images.append(image) }
        }
        return Missing(clips: clips, images: images)
    }
}

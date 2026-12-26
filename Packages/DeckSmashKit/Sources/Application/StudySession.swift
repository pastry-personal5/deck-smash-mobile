import Domain
import Foundation

/// Gives the next card of one deck. For now it records nothing: until there are grades, asking for
/// the next card counts as Easy for the one before, in this session only.
public actor StudySession {
    private let store: any Store
    private let library: any PackageLibrary
    private let deck: String
    private var open: DeckCard?
    /// The schedules that Easy gave.
    private var passed: [CardID: Schedule] = [:]
    /// Cards of one deck can come from several files.
    private var media: [String: PackageMedia] = [:]

    public init(deck: String, store: any Store, library: any PackageLibrary) {
        self.deck = deck
        self.store = store
        self.library = library
    }

    /// Nothing when the deck is done for today.
    public func next(at now: Moment) throws -> StudyCard? {
        if let card = open {
            let today = StudyDay(now)
            passed[card.id] = Schedule(
                state: .review(due: today.advanced(by: 1)),
                started: card.schedule?.started ?? today, studied: today)
            open = nil
        }
        return try store.read { tables in
            let queue = try queue(tables, at: now)
            guard let card = queue.next, let (note, type) = try tables.note(of: card) else {
                return nil
            }
            let media = media[card.package] ?? library.media(of: card.package)
            self.media[card.package] = media
            open = card
            return StudyCard(
                id: card.id, numbers: queue.numbers,
                renderer: CardRenderer(note: note, type: type, card: card.id), media: media)
        }
    }

    private func queue(_ tables: any StoreTables, at now: Moment) throws -> StudyQueue {
        let days = StudyDay.counted(at: now)
        var studied = try tables.studied(on: days)
        // The store does not know the passed cards.
        let cards = try tables.cards(in: deck).map { card in
            guard let schedule = passed[card.id] else { return card }
            if card.schedule == nil, days.contains(schedule.started) { studied.started += 1 }
            if days.contains(schedule.studied) { studied.siblings.insert(card.sibling) }
            var card = card
            card.schedule = schedule
            return card
        }
        return StudyQueue(
            cards, at: now, newPerDay: LogState(try tables.changes()).settings.newCardsPerDay,
            studied: studied)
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
    /// What the deck would give today, with this card.
    public let numbers: StudyNumbers
    public let media: PackageMedia
    private let renderer: CardRenderer

    init(
        id: CardID, numbers: StudyNumbers, renderer: CardRenderer, media: PackageMedia
    ) {
        self.id = id
        self.numbers = numbers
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

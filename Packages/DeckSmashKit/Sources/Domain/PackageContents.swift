/// What a deck file holds. Progress from Anki is only noticed, never read.
public struct PackageContents: Equatable, Sendable {
    /// Decks that have cards, sorted by name.
    public let decks: [Deck]
    /// Note types that have notes.
    public let noteTypes: [NoteType]
    public let notes: [Note]
    /// In deck order.
    public let cards: [Card]
    public let hasProgress: Bool

    public init(
        decks: [Deck], noteTypes: [NoteType], notes: [Note], cards: [Card], hasProgress: Bool
    ) {
        self.decks = decks
        self.noteTypes = noteTypes
        self.notes = notes
        self.cards = cards
        self.hasProgress = hasProgress
    }

    /// Every note, once for each deck that has a card of it.
    public var deckNotes: Set<DeckNote> {
        let notes = Dictionary(uniqueKeysWithValues: notes.map { ($0.id, $0) })
        return Set(
            cards.compactMap { card in
                notes[card.noteID].map {
                    DeckNote(deck: card.deck, guid: $0.guid, modified: $0.modified)
                }
            })
    }
}

/// A note in one deck, by the name that the deck has in its file.
public struct DeckNote: Hashable, Sendable {
    public let deck: String
    public let guid: String
    public let modified: Int64

    public init(deck: String, guid: String, modified: Int64) {
        self.deck = deck
        self.guid = guid
        self.modified = modified
    }
}

public struct Deck: Equatable, Sendable {
    /// Parent decks are joined with `::`.
    public let name: String
    public let autoplay: Bool

    public init(name: String, autoplay: Bool) {
        self.name = name
        self.autoplay = autoplay
    }
}

public struct NoteType: Codable, Equatable, Sendable {
    /// Unique only within one package.
    public let id: Int64
    public let name: String
    public let isCloze: Bool
    public let fields: [String]
    public let templates: [CardTemplate]
    public let css: String

    public init(
        id: Int64, name: String, isCloze: Bool, fields: [String], templates: [CardTemplate],
        css: String
    ) {
        self.id = id
        self.name = name
        self.isCloze = isCloze
        self.fields = fields
        self.templates = templates
        self.css = css
    }
}

public struct CardTemplate: Codable, Equatable, Sendable {
    public let name: String
    public let front: String
    public let back: String

    public init(name: String, front: String, back: String) {
        self.name = name
        self.front = front
        self.back = back
    }
}

public struct Note: Equatable, Sendable {
    /// Unique only within one package. `guid` is the same in every export.
    public let id: Int64
    public let guid: String
    public let noteTypeID: Int64
    /// Seconds since 1970.
    public let modified: Int64
    /// Values, in the order of the note type's fields.
    public let fields: [String]

    public init(id: Int64, guid: String, noteTypeID: Int64, modified: Int64, fields: [String]) {
        self.id = id
        self.guid = guid
        self.noteTypeID = noteTypeID
        self.modified = modified
        self.fields = fields
    }
}

public struct Card: Equatable, Sendable {
    public let deck: String
    public let noteID: Int64
    /// The template's index or, for cloze, the cloze number minus one.
    public let number: Int

    public init(deck: String, noteID: Int64, number: Int) {
        self.deck = deck
        self.noteID = noteID
        self.number = number
    }
}

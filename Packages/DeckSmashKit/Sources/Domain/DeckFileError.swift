/// Why a deck file is refused.
public enum DeckFileError: Error, Equatable {
    case damaged
    case notADeck
    /// Made by a newer version of Anki.
    case tooNew
    case tooLarge
    /// How much room is needed, in bytes.
    case notEnoughSpace(needed: Int64)
}

/// Makes the sibling keys of one deck. Cards with the same key are studied on different days: those
/// of one note, and one word in both directions. Raise `DatabaseTables.version` if a key changes.
public struct Sibling {
    /// The deck's name without its direction. Nothing if it names none.
    private let pair: String?

    public init(deck: String) {
        // The first part takes all it can, so the last direction in the name counts.
        let name = deck.wholeMatch(of: /(.*\P{L}|)(\p{L}+)-to-(\p{L}+)(.*)/)
        pair = name.map { match in
            let (_, start, source, target, end) = match.output
            let languages = [source, target].sorted()
            return ([start] + languages + [end]).joined(separator: Self.separator)
        }
    }

    public func key(guid: String, firstField: String) -> String {
        guard let pair, !firstField.isEmpty else { return guid }
        return pair + Self.separator + firstField
    }

    /// Anki separates fields with it, so neither a field nor a guid contains it.
    private static let separator = "\u{1F}"
}

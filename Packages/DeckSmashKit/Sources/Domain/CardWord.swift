/// The text of the field that the user chose for this kind of note.
public enum CardWord {
    public static func read(_ note: Note, type: NoteType, field: String?) -> String? {
        let chosen = field.flatMap { type.fields.firstIndex(of: $0) } ?? 0
        if chosen > 0, note.fields.indices.contains(chosen) {
            if let word = clean(note.fields[chosen], cloze: type.isCloze) { return word }
        }
        return note.fields.first.flatMap { clean($0, cloze: type.isCloze) }
    }

    private static func clean(_ field: String, cloze: Bool) -> String? {
        let text = field.cut(toBytes: PromptTemplate.textLimit)
        let filled = cloze ? ClozeText.fill(text, number: 1, side: .answer).text : text
        let withoutSound = CardHTML.without("[sound:", "]", in: filled)
        let plain = HTMLText.plain(withoutSound, spaceBetweenBlocks: true)
        let word = HTMLText.decodingEntities(in: plain).split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
        return word.isEmpty ? nil : word
    }
}

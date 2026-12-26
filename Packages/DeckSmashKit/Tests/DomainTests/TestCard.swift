import Domain
import Foundation

/// A renderer for a made-up card. Fields are `F`, `B` and `E`.
func card(
    _ front: String, _ back: String = "", _ values: [String] = ["front", "back", ""],
    css: String = "", isCloze: Bool = false, number: Int = 0, deck: String = "A::B"
) -> CardRenderer {
    let template = CardTemplate(name: "Card One", front: front, back: back)
    let type = NoteType(
        id: 1, name: "Basic & more", isCloze: isCloze, fields: ["F", "B", "E"],
        templates: isCloze ? [template] : Array(repeating: template, count: number + 1), css: css)
    let note = Note(id: 1, guid: "guid", noteTypeID: 1, modified: 1, fields: values)
    return CardRenderer(
        note: note, type: type, card: CardID(deck: deck, guid: "guid", number: number))
}

extension CardRenderer {
    /// What the template made, without the page around it.
    func text(_ side: CardSide.Kind) -> String {
        let html = render(side).html
        guard let start = html.range(of: "<div id=\"qa\">"),
            let end = html.range(of: "</div></body></html>", options: .backwards)
        else { return "no page" }
        return String(html[start.upperBound..<end.lowerBound])
    }
}

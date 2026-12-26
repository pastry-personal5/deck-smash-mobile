import Foundation

/// The page around the text of a card.
enum CardHTML {
    /// Allows only images and fonts of the deck, and inline styles.
    private static let policy =
        "default-src 'none'; img-src deck: data:; font-src deck: data:; "
        + "style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'"

    static func html(
        _ content: String, css: String, number: Int, kind: CardSide.Kind, look: CardLook
    ) -> String {
        // Answers are much longer than questions, so they have their own size.
        let size = kind == .answer ? Double(look.answerSize) : 100
        let percent = Int((min(max(look.textScale, 1), 2) * size).rounded())
        let dark = look.isDark ? " nightMode night_mode" : ""
        // The policy comes before anything from the deck, which could otherwise get around it.
        return """
            <!DOCTYPE html><html class="\(dark.dropFirst())"><head>\
            <meta charset="utf-8">\
            <meta http-equiv="Content-Security-Policy" content="\(policy)">\
            <meta name="viewport" content="width=device-width, initial-scale=1">
            <style>
            html { -webkit-text-size-adjust: \(percent)% !important; \
            color-scheme: \(look.isDark ? "dark" : "light"); }
            \(defaults(isDark: look.isDark))
            </style><style>\(css)</style></head>\
            <body class="card card\(number) mobile\(dark)">\
            <div id="qa">\(content)</div></body></html>
            """
    }

    /// The deck's own styling comes after these and wins. The size of a play button is the
    /// smallest that Apple recommends.
    private static func defaults(isDark: Bool) -> String {
        """
        .card { margin: 20px; font: 20px -apple-system; overflow-wrap: break-word; \
        background: \(isDark ? "#000" : "#fff"); color: \(isDark ? "#fff" : "#000"); }
        img { max-width: 100%; object-fit: contain; }
        .cloze { font-weight: bold; color: \(isDark ? "#4da3ff" : "#0062cc"); }
        .hint summary { color: \(isDark ? "#4da3ff" : "#0062cc"); }
        .replay-button { display: inline-flex; align-items: center; justify-content: center; \
        min-width: 28px !important; min-height: 28px !important; vertical-align: middle; \
        text-decoration: none; color: inherit; }
        .replay-button svg { width: 28px; height: 28px; }
        .replay-button circle { fill: none; stroke: currentColor; stroke-width: 3; }
        .replay-button path { fill: currentColor; }
        """
    }

    static func playButton(_ index: Int) -> String {
        "<a class=\"replay-button\" href=\"play:\(index)\"><svg viewBox=\"0 0 64 64\">"
            + "<circle cx=\"32\" cy=\"32\" r=\"28\"></circle><path d=\"M25 19v26l21-13z\"></path>"
            + "</svg></a>"
    }

    /// Whether a deck sets colours, but none for dark mode.
    static func isMadeForLightMode(_ styling: String) -> Bool {
        var styling = styling.lowercased()
        for mark in ["nightmode", "night_mode", "prefers-color-scheme"]
        where styling.contains(mark) {
            return false
        }
        styling = without("/*", "*/", in: styling)
        return ["color", "background", "background-color"].contains { sets($0, in: styling) }
    }

    /// Without everything between these two marks.
    static func without(_ open: String, _ close: String, in text: String) -> String {
        var output = ""
        var index = text.startIndex
        while let start = text.find(open, from: index) {
            output += text[index..<start.lowerBound]
            index = text.find(close, from: start.upperBound)?.upperBound ?? text.endIndex
        }
        return output + text[index...]
    }

    private static func sets(_ property: String, in styling: String) -> Bool {
        var index = styling.startIndex
        while let match = styling.find(property, from: index) {
            index = match.upperBound
            // Not `border-color` or `--color`.
            let before = styling[..<match.lowerBound].last
            let isWhole = before.map { $0.isWhitespace || "{;\"'".contains($0) } ?? true
            if isWhole, styling[index...].first(where: { !$0.isWhitespace }) == ":" { return true }
        }
        return false
    }
}

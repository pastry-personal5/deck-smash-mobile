import Foundation

/// The little that the renderer has to know about HTML. Nothing here keeps a card safe: the page
/// that shows it does.
enum HTMLText {
    static func escaped(_ text: String) -> String {
        text.replacing("&", with: "&amp;").replacing("<", with: "&lt;")
            .replacing(">", with: "&gt;").replacing("\"", with: "&quot;")
    }

    /// Decodes what Anki writes into file names.
    static func unescaped(_ text: String) -> String {
        guard text.contains("&") else { return text }
        return text.replacing("&lt;", with: "<").replacing("&gt;", with: ">")
            .replacing("&quot;", with: "\"").replacing("&#39;", with: "'")
            .replacing("&nbsp;", with: "\u{A0}").replacing("&amp;", with: "&")
    }

    /// Only spaces, `<br>` and `<div>`, as in Anki.
    static func isEmpty(_ text: String) -> Bool {
        var rest = text[...]
        while let first = rest.first {
            if first.isWhitespace {
                rest.removeFirst()
                continue
            }
            guard let tag = emptyTags.first(where: { rest.prefix($0.count).lowercased() == $0 })
            else { return false }
            rest = rest.dropFirst(tag.count)
        }
        return true
    }

    private static let emptyTags = ["<br>", "</br>", "<br/>", "<br />", "<div>", "</div>"]

    /// Without tags, comments, scripts and styles.
    static func plain(_ text: String, spaceBetweenBlocks: Bool = false) -> String {
        guard text.contains("<") else { return text }
        var output = ""
        var index = text.startIndex
        while let start = text.find("<", from: index) {
            output += text[index..<start.lowerBound]
            if text[start.lowerBound...].hasPrefix("<!--") {
                index = text.find("-->", from: start.upperBound)?.upperBound ?? text.endIndex
            } else if let tag = tag(in: text, at: start.lowerBound) {
                index = tag.end
                if ["script", "style"].contains(tag.name) {
                    let close = text.range(
                        of: "</\(tag.name)>", options: .caseInsensitive,
                        range: index..<text.endIndex)
                    index = close?.upperBound ?? text.endIndex
                } else if spaceBetweenBlocks {
                    let name = tag.name.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
                    if blockTags.contains(name) { output += " " }
                }
            } else {
                output += "<"
                index = start.upperBound
            }
        }
        return output + text[index...]
    }

    private static let blockTags: Set<String> = [
        "address", "article", "aside", "blockquote", "br", "caption", "dd", "div", "dl", "dt",
        "fieldset", "figcaption", "figure", "footer", "form", "h1", "h2", "h3", "h4", "h5", "h6",
        "header", "hr", "li", "main", "nav", "ol", "p", "pre", "section", "table", "tbody",
        "td", "tfoot", "th", "thead", "tr", "ul",
    ]

    static func decodingEntities(in text: String) -> String {
        var output = ""
        var start = text.startIndex
        while let amp = text.find("&", from: start) {
            output += text[start..<amp.lowerBound]
            start = amp.upperBound
            let name = text[start...].prefix {
                $0.isASCII && ($0.isLetter || $0.isNumber || $0 == "#")
            }
            let isTerminated = name.endIndex < text.endIndex && text[name.endIndex] == ";"
            if isTerminated, let value = entity(name) {
                output += value
                start = text.index(after: name.endIndex)
            } else {
                output += "&"
            }
        }
        return output + text[start...]
    }

    private static func entity(_ name: Substring) -> String? {
        switch name {
        case "amp": return "&"
        case "apos": return "'"
        case "gt": return ">"
        case "lt": return "<"
        case "nbsp": return "\u{A0}"
        case "quot": return "\""
        default: break
        }
        guard name.hasPrefix("#") else { return nil }
        let digits = name.dropFirst()
        let hex = digits.first == "x" || digits.first == "X"
        guard let number = UInt32(hex ? digits.dropFirst() : digits, radix: hex ? 16 : 10)
        else { return nil }
        return String(Unicode.Scalar(number == 0 ? 0xFFFD : number) ?? "\u{FFFD}")
    }

    /// Also returns the `src` of every image outside comments, each once. Decks hold plain file
    /// names, but in an address `#` and `%` have a meaning of their own, so names with them are
    /// encoded.
    static func linkingImages(in html: String) -> (html: String, images: [String]) {
        var output = ""
        var copied = html.startIndex
        var images: [String] = []
        var seen: Set<String> = []
        var index = html.startIndex
        var comment = html.find("<!--", from: index)
        while let start = html.findAnyCase("<img", from: index) {
            // One inside the last tag is not a comment.
            if let open = comment, open.lowerBound < index {
                comment = html.find("<!--", from: index)
            }
            if let open = comment, open.lowerBound < start.lowerBound {
                index = html.find("-->", from: open.upperBound)?.upperBound ?? html.endIndex
                continue
            }
            index = start.upperBound
            guard let tag = tag(in: html, at: start.lowerBound) else { continue }
            index = tag.end
            guard tag.name == "img", let source = tag.source, !source.isEmpty,
                source.range(of: "data:", options: [.caseInsensitive, .anchored]) == nil
            else { continue }
            let name = unescaped(String(source))
            let file = name.removingPercentEncoding ?? name
            if seen.insert(file).inserted { images.append(file) }
            // Only a file name. A web address stays as it is.
            guard file.contains(where: { "#%".contains($0) }), !file.contains("/") else { continue }
            if let link = file.addingPercentEncoding(withAllowedCharacters: .alphanumerics) {
                output += html[copied..<source.startIndex] + link
                copied = source.endIndex
            }
        }
        return (output + html[copied...], images)
    }

    private struct Tag {
        let name: String
        let source: Substring?
        let end: String.Index
    }

    /// Reads one tag. A `>` inside quotes does not end it.
    private static func tag(in text: String, at start: String.Index) -> Tag? {
        let scalars = text.unicodeScalars
        var index = scalars.index(after: start)
        func skip(while matches: (Unicode.Scalar) -> Bool) -> Substring {
            let from = index
            while index < scalars.endIndex, matches(scalars[index]) {
                index = scalars.index(after: index)
            }
            return text[from..<index]
        }
        func isSpace(_ scalar: Unicode.Scalar) -> Bool { scalar.properties.isWhitespace }

        guard index < scalars.endIndex,
            scalars[index].properties.isAlphabetic || scalars[index] == "/" || scalars[index] == "!"
        else { return nil }
        let name = skip { !isSpace($0) && $0 != ">" }.lowercased()
        var source: Substring?
        while index < scalars.endIndex, scalars[index] != ">" {
            _ = skip { isSpace($0) || $0 == "/" || $0 == "=" }
            let key = skip { !isSpace($0) && !"=>/".unicodeScalars.contains($0) }
            _ = skip(while: isSpace)
            guard index < scalars.endIndex, scalars[index] == "=" else { continue }
            index = scalars.index(after: index)
            _ = skip(while: isSpace)
            guard index < scalars.endIndex else { break }
            let quote = scalars[index]
            let value: Substring
            if quote == "\"" || quote == "'" {
                index = scalars.index(after: index)
                value = skip { $0 != quote }
                if index < scalars.endIndex { index = scalars.index(after: index) }
            } else {
                value = skip { !isSpace($0) && $0 != ">" }
            }
            if source == nil, key.lowercased() == "src" { source = value }
        }
        // A tag that never ends takes the rest of the text with it, as in a browser.
        let end = index < scalars.endIndex ? scalars.index(after: index) : index
        return Tag(name: name, source: source, end: end)
    }
}

extension String {
    func find(_ text: String, from index: Index) -> Range<Index>? {
        range(of: text, options: .literal, range: index..<endIndex)
    }

    /// Ignores the case of ASCII letters. `text` is in lowercase. Every card is searched for many
    /// marks, and Foundation's own search would take most of the time of an import.
    func findAnyCase(_ text: StaticString, from index: Index) -> Range<Index>? {
        let mark = UnsafeBufferPointer(start: text.utf8Start, count: text.utf8CodeUnitCount)
        func isEqual(_ byte: UInt8, _ other: UInt8) -> Bool {
            byte == other || ((0x41...0x5A).contains(byte) && byte + 0x20 == other)
        }
        var rest = utf8[index...]
        while let start = rest.firstIndex(where: { isEqual($0, mark[0]) }) {
            let candidate = utf8[start...].prefix(mark.count)
            if candidate.count == mark.count, zip(candidate, mark).allSatisfy(isEqual) {
                return start..<candidate.endIndex
            }
            rest = rest[start...].dropFirst()
        }
        return nil
    }

    /// At most this many bytes, without half a character at the end.
    func cut(toBytes count: Int) -> String {
        guard var end = utf8.index(utf8.startIndex, offsetBy: count, limitedBy: utf8.endIndex),
            end != utf8.endIndex
        else { return self }
        while end.samePosition(in: unicodeScalars) == nil { end = utf8.index(before: end) }
        return String(self[..<end])
    }
}

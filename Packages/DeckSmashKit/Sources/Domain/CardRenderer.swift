import Foundation

/// Turns a note into the two sides of one of its cards. Follows Anki's template rules, and runs in
/// a time and size that a harmful deck cannot blow up.
public struct CardRenderer: Sendable {
    /// The most that one side may hold, in bytes.
    static let maxLength = 5_000_000

    private let type: NoteType
    private let card: CardID
    private let template: CardTemplate?
    private let fields: [String: String]

    public init(note: Note, type: NoteType, card: CardID) {
        self.type = type
        self.card = card
        let index = type.isCloze ? 0 : card.number
        template = type.templates.indices.contains(index) ? type.templates[index] : nil
        fields = Dictionary(zip(type.fields, note.fields)) { first, _ in first }
    }

    /// Everything in either side that is not shown as its author meant it.
    public var features: Set<CardFeature> {
        side(.question).features.union(side(.answer).features)
    }

    public func render(_ kind: CardSide.Kind, look: CardLook = CardLook()) -> CardSide {
        let content = side(kind)
        let styling = type.css + "\n" + (template.map { $0.front + $0.back } ?? "")
        let isDark = look.isDark && !CardHTML.isMadeForLightMode(styling)
        let (text, images) = HTMLText.linkingImages(in: content.html)
        return CardSide(
            html: CardHTML.html(
                text, css: type.css, number: card.number + 1, kind: kind,
                look: CardLook(isDark: isDark, textScale: look.textScale)),
            isDark: isDark, sounds: content.sounds, images: images,
            features: content.features)
    }

    // MARK: Sides

    private struct Content {
        var html = ""
        var sounds: [CardSide.Sound] = []
        var features: Set<CardFeature> = []

        /// Returns false when the side is full.
        mutating func append(_ text: some StringProtocol) -> Bool {
            let space = maxLength - html.utf8.count
            guard text.utf8.count > space else {
                html += text
                return true
            }
            html += String(text).cut(toBytes: space)
            features.insert(.longText)
            return false
        }
    }

    private func side(_ kind: CardSide.Kind) -> Content {
        guard let template else { return Content(features: [.brokenTemplate]) }
        guard kind == .answer else { return fill(template.front, .question, question: nil) }
        let question =
            template.back.contains("FrontSide")
            ? fill(template.front, .question, question: nil) : Content()
        return fill(template.back, .answer, question: question)
    }

    private func fill(_ template: String, _ kind: CardSide.Kind, question: Content?) -> Content {
        var filler = Filler(renderer: self, kind: kind, question: question)
        filler.fill(template)
        return Self.finish(filler.content)
    }

    /// Replaces the sounds, and finds what is unsupported in the text.
    private static func finish(_ filled: Content) -> Content {
        var content = Content(sounds: filled.sounds, features: filled.features)
        let html = filled.html
        var index = html.startIndex
        while let start = html.find("[sound:", from: index) {
            guard let end = html.find("]", from: start.upperBound) else { break }
            let button = CardHTML.playButton(content.sounds.count)
            guard content.append(html[index..<start.lowerBound]), content.append(button) else {
                return content
            }
            let file = HTMLText.unescaped(String(html[start.upperBound..<end.lowerBound]))
            content.sounds.append(.init(file: file, isRepeated: false))
            index = end.upperBound
        }
        guard content.append(html[index...]) else { return content }
        if content.html.contains("[anki:tts") {
            content.features.insert(.spokenText)
            content.html = CardHTML.without("[anki:tts", "[/anki:tts]", in: content.html)
        }
        for (feature, marks) in marks
        where marks.contains(where: {
            content.html.findAnyCase($0, from: content.html.startIndex) != nil
        }) {
            content.features.insert(feature)
        }
        return content
    }

    private static let marks: [(CardFeature, [StaticString])] = [
        (.maths, ["\\(", "\\[", "<anki-mathjax"]),
        (.latex, ["[latex]", "[$]", "[$$]"]),
        (.scripts, ["<script"]),
    ]

    // MARK: Templates

    /// Reads a template once, from left to right.
    private struct Filler {
        let renderer: CardRenderer
        let kind: CardSide.Kind
        /// Only on the answer.
        let question: Content?
        var content = Content()
        /// The open conditions, and whether each shows its content.
        private var conditions: [(name: String, isMet: Bool)] = []
        /// How many of them do not.
        private var unmet = 0
        /// The length of all text that fields and filters read so far. Reading a long field again
        /// and again takes time, even if nothing of it is shown.
        private var read = 0

        init(renderer: CardRenderer, kind: CardSide.Kind, question: Content?) {
            self.renderer = renderer
            self.kind = kind
            self.question = question
        }

        mutating func fill(_ template: String) {
            var index = template.startIndex
            var comment = template.find("<!--", from: index)
            while let start = template.find("{{", from: index) {
                // One inside the last tag is not a comment.
                if let open = comment, open.lowerBound < index {
                    comment = template.find("<!--", from: index)
                }
                if let open = comment, open.lowerBound < start.lowerBound {
                    let end = template.find("-->", from: open.upperBound)?.upperBound
                    guard append(template[index..<(end ?? template.endIndex)]), let end else {
                        return
                    }
                    index = end
                    comment = template.find("<!--", from: index)
                    continue
                }
                guard let end = template.find("}}", from: start.upperBound) else {
                    content.features.insert(.brokenTemplate)
                    break
                }
                guard append(template[index..<start.lowerBound]),
                    append(value(of: template[start.upperBound..<end.lowerBound]))
                else { return }
                index = end.upperBound
            }
            _ = append(template[index...])
            if !conditions.isEmpty { content.features.insert(.brokenTemplate) }
        }

        private mutating func append(_ text: some StringProtocol) -> Bool {
            unmet > 0 || content.append(text)
        }

        private mutating func value(of tag: Substring) -> String {
            let tag = tag.trimmingCharacters(in: .whitespacesAndNewlines)
            switch tag.first {
            case "#", "^": openCondition(name(tag), isNegative: tag.first == "^")
            case "/": closeCondition(name(tag))
            // Even an unmet condition hides everything in it.
            default: return unmet > 0 ? "" : replacement(tag)
            }
            return ""
        }

        private func name(_ tag: String) -> String {
            tag.dropFirst().trimmingCharacters(in: .whitespacesAndNewlines)
        }

        private mutating func openCondition(_ name: String, isNegative: Bool) {
            var isMet = false
            if let number = clozeNumber(name) {
                isMet = (number == renderer.card.number + 1) != isNegative
            } else if let value = field(name) {
                isMet = HTMLText.isEmpty(value) == isNegative
            } else {
                content.features.insert(.brokenTemplate)
            }
            conditions.append((name, isMet))
            if !isMet { unmet += 1 }
        }

        /// Of a condition such as `{{#c1}}`.
        private func clozeNumber(_ name: String) -> Int? {
            guard renderer.type.isCloze, renderer.fields[name] == nil, name.first == "c" else {
                return nil
            }
            return Int(name.dropFirst())
        }

        private mutating func closeCondition(_ name: String) {
            guard let last = conditions.last, last.name == name else {
                content.features.insert(.brokenTemplate)
                return
            }
            conditions.removeLast()
            if !last.isMet { unmet -= 1 }
        }

        /// Whether more text may be read. Asked before anything is copied.
        private mutating func canRead() -> Bool {
            if read <= 4 * maxLength { return true }
            content.features.insert(.longText)
            return false
        }

        /// Nothing if there is no such field.
        private mutating func field(_ name: String) -> String? {
            guard canRead() else { return "" }
            let value: String
            if let text = renderer.fields[name] {
                value = text.cut(toBytes: maxLength)
            } else if let text = specialField(name) {
                value = HTMLText.escaped(text.cut(toBytes: maxLength))
            } else {
                return nil
            }
            read += value.utf8.count
            return value
        }

        private mutating func specialField(_ name: String) -> String? {
            let card = renderer.card
            switch name {
            case "Deck": return card.deck
            case "Subdeck": return card.deck.components(separatedBy: "::").last
            case "Card": return renderer.template?.name
            case "Type": return renderer.type.name
            case "CardFlag": return ""
            case "Tags":
                content.features.insert(.tags)
                return ""
            default: return nil
            }
        }

        /// Filters come before the field. The one next to it applies first.
        private mutating func replacement(_ tag: String) -> String {
            let parts = tag.components(separatedBy: ":").map {
                $0.trimmingCharacters(in: .whitespaces)
            }
            let name = parts[parts.count - 1]
            let filters = parts.dropLast()
            if filters.contains("type") {
                content.features.insert(.typedAnswer)
                return ""
            }
            if filters.contains(where: { $0.hasPrefix("tts") }) {
                content.features.insert(.spokenText)
                return ""
            }
            if name == "FrontSide", let question, renderer.fields[name] == nil {
                content.features.formUnion(question.features)
                content.sounds = question.sounds.map { .init(file: $0.file, isRepeated: true) }
                return question.html
            }
            guard var value = field(name) else {
                content.features.insert(.brokenTemplate)
                return ""
            }
            for filter in filters.reversed() {
                // Not the unfiltered text, which can hold the answer.
                guard canRead() else { return "" }
                read += value.utf8.count
                value = apply(filter, to: value, name: name)
            }
            return value
        }

        private mutating func apply(_ filter: String, to value: String, name: String) -> String {
            switch filter {
            case "text": return HTMLText.plain(value)
            case "hint":
                guard !HTMLText.isEmpty(value) else { return "" }
                return "<details class=\"hint\"><summary>\(HTMLText.escaped(name))</summary>"
                    + "\(value)</details>"
            case "cloze":
                let (text, hasOcclusion) = ClozeText.fill(
                    value, number: renderer.card.number + 1, side: kind)
                if hasOcclusion { content.features.insert(.imageOcclusion) }
                return text
            case "furigana", "kana", "kanji": content.features.insert(.furigana)
            default: content.features.insert(.unknownFilter)
            }
            return value
        }
    }
}

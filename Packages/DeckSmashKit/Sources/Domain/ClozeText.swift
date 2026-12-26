import Foundation

/// Anki's cloze deletions: `{{c1::answer::hint}}`. They can be nested, and one can have several
/// numbers.
enum ClozeText {
    /// Far more than anyone writes. Deeper ones stay as they are.
    private static let maxDepth = 8

    private struct Deletion {
        let opening: String
        let numbers: [Int]
        var answer = ""
        var hint: String?

        mutating func append(_ text: some StringProtocol) {
            if hint != nil { hint! += text } else { answer += text }
        }

        /// The first `::` ends the answer.
        mutating func appendText(_ text: Substring) {
            guard hint == nil, let separator = text.range(of: "::", options: .literal) else {
                return append(text)
            }
            answer += text[..<separator.lowerBound]
            hint = String(text[separator.upperBound...])
        }
    }

    static func fill(
        _ text: String, number: Int, side: CardSide.Kind
    ) -> (text: String, hasOcclusion: Bool) {
        var output = ""
        var open: [Deletion] = []
        var hasOcclusion = false
        func append(_ text: some StringProtocol) {
            if open.isEmpty { output += text } else { open[open.count - 1].append(text) }
        }
        func appendText(_ text: Substring) {
            if open.isEmpty { output += text } else { open[open.count - 1].appendText(text) }
        }

        var index = text.startIndex
        var nextOpening = text.find("{{c", from: index)
        var nextClosing = text.find("}}", from: index)
        while nextOpening != nil || (nextClosing != nil && !open.isEmpty) {
            let end = nextClosing?.lowerBound ?? text.endIndex
            if let opening = nextOpening, opening.lowerBound < end {
                appendText(text[index..<opening.lowerBound])
                index = opening.upperBound
                let found = numbers(in: text, at: index)
                index = found?.end ?? index
                let mark = text[opening.lowerBound..<index]
                if let found, open.count < maxDepth {
                    open.append(Deletion(opening: String(mark), numbers: found.numbers))
                } else {
                    append(mark)
                }
                nextOpening = text.find("{{c", from: index)
            } else if let closing = nextClosing {
                if let deletion = open.last {
                    appendText(text[index..<closing.lowerBound])
                    let last = open.removeLast()
                    if last.answer.hasPrefix("image-occlusion:") {
                        hasOcclusion = true
                    } else {
                        append(html(last, isAsked: deletion.numbers.contains(number), side: side))
                    }
                } else {
                    appendText(text[index..<closing.upperBound])
                }
                index = closing.upperBound
                nextClosing = text.find("}}", from: index)
            }
        }
        appendText(text[index...])
        // Never closed, so they are ordinary text.
        while let last = open.popLast() {
            append(last.opening + last.answer + (last.hint.map { "::" + $0 } ?? ""))
        }
        return (output, hasOcclusion)
    }

    private static func html(_ deletion: Deletion, isAsked: Bool, side: CardSide.Kind) -> String {
        guard isAsked else { return "<span class=\"cloze-inactive\">\(deletion.answer)</span>" }
        let text = side == .question ? "[\(deletion.hint ?? "...")]" : deletion.answer
        return "<span class=\"cloze\">\(text)</span>"
    }

    /// Reads `1::` or `1,2::`.
    private static func numbers(
        in text: String, at start: String.Index
    ) -> (numbers: [Int], end: String.Index)? {
        let digits = text.utf8[start...].prefix { (0x30...0x39).contains($0) || $0 == 0x2C }
        let numbers = text[start..<digits.endIndex].split(separator: ",").compactMap { Int($0) }
        guard !numbers.isEmpty, text[digits.endIndex...].hasPrefix("::") else { return nil }
        return (numbers, text.index(digits.endIndex, offsetBy: 2))
    }
}

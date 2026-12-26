import Foundation

public enum PromptApp: String, Sendable {
    case chatGPT = "chatgpt"
}

public struct PromptTemplate: Identifiable, Equatable, Sendable {
    static let textLimit = 10_000

    private enum Part: Equatable, Sendable {
        case text(String)
        case word, selection
    }

    public let name: String
    public let app: PromptApp
    private let parts: [Part]
    public var id: String { "\(app.rawValue)/\(name)" }

    /// A template has at least one slot. Braces are reserved for slots.
    public init?(name: String, app: PromptApp, text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        var rest = text[...]
        var parts: [Part] = []
        var hasSlot = false
        while let brace = rest.firstIndex(where: { $0 == "{" || $0 == "}" }) {
            guard rest[brace] == "{", let end = rest[brace...].firstIndex(of: "}") else {
                return nil
            }
            if brace > rest.startIndex { parts.append(.text(String(rest[..<brace]))) }
            switch rest[rest.index(after: brace)..<end] {
            case "word": parts.append(.word)
            case "selection": parts.append(.selection)
            default: return nil
            }
            hasSlot = true
            rest = rest[rest.index(after: end)...]
        }
        guard hasSlot else { return nil }
        if !rest.isEmpty { parts.append(.text(String(rest))) }
        self.name = name
        self.app = app
        self.parts = parts
    }

    public func fill(word: String, selection: String?) -> String {
        let selected =
            selection?.trimmingCharacters(in: .whitespacesAndNewlines)
            .cut(toBytes: Self.textLimit) ?? ""
        return parts.map { part in
            switch part {
            case .text(let text): text
            case .word: word
            case .selection: selected.isEmpty ? word : selected
            }
        }.joined()
    }
}

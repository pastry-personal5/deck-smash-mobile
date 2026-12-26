import Foundation

/// The same on every device.
public struct CardID: Hashable, Sendable {
    public let deck: String
    public let guid: String
    /// The template's index or, for cloze, the cloze number minus one.
    public let number: Int

    public init(deck: String, guid: String, number: Int) {
        self.deck = deck
        self.guid = guid
        self.number = number
    }
}

public struct Moment: Hashable, Sendable {
    /// Milliseconds since 1970.
    public let time: Int64
    /// Minutes from UTC.
    public let offset: Int

    public init(time: Int64, offset: Int) {
        self.time = time
        self.offset = offset
    }
}

public enum Grade: Int, Sendable {
    case again = 1
    case hard, good, easy
}

/// One grade the user gave.
public struct Review: Hashable, Sendable {
    /// Of its log entry.
    public let id: UUID
    public let card: CardID
    public let moment: Moment
    public let grade: Grade

    public init(id: UUID, card: CardID, moment: Moment, grade: Grade) {
        self.id = id
        self.card = card
        self.moment = moment
        self.grade = grade
    }
}

/// One change. Entries are only ever added, never edited or deleted.
public struct LogEntry: Equatable, Sendable {
    public enum Event: Equatable, Sendable {
        case review(CardID, Grade)
        /// `renamed` maps old deck names to new ones.
        case importPackage(hash: String, file: String, renamed: [String: String])
        /// `replacedBy` holds the packages imported in its place, or none if the user deleted it.
        case removePackage(hash: String, replacedBy: [String] = [])
        case setting(Setting)
    }

    public let id: UUID
    public let moment: Moment
    public let event: Event

    public init(id: UUID = UUID(), moment: Moment, event: Event) {
        self.id = id
        self.moment = moment
        self.event = event
    }

    /// Whether it changes decks or settings, not progress.
    public var isChange: Bool {
        if case .review = event { false } else { true }
    }

    public var stamp: Stamp { Stamp(time: moment.time, id: id.uuidString) }
}

/// Puts entries in the same order on every device.
public struct Stamp: Comparable, Hashable, Sendable {
    public let time: Int64
    public let id: String

    public init(time: Int64, id: String) {
        self.time = time
        self.id = id
    }

    public static func < (left: Stamp, right: Stamp) -> Bool {
        (left.time, left.id) < (right.time, right.id)
    }
}

/// An entry as one line of JSON. The text is kept exactly as it arrived.
public struct LogLine: Equatable, Sendable {
    public let text: String
    public let id: UUID
    public let time: Int64
    public let kind: String
    /// Nothing if this version of the app cannot apply the line. A later one may.
    public let entry: LogEntry?

    /// Nothing if the line is broken.
    public init?(_ text: String) {
        let data = Data(text.utf8)
        // Up to the year 9999, so that adding to a time never overflows.
        guard let header = try? JSONDecoder().decode(Header.self, from: data),
            (0...253_402_300_799_999).contains(header.time)
        else { return nil }
        self.text = text
        id = header.id
        time = header.time
        kind = header.kind
        entry =
            header.version == 1
            ? (try? JSONDecoder().decode(Fields.self, from: data)).flatMap {
                $0.event(kind: header.kind, id: header.id, time: header.time)
            } : nil
    }

    /// Throws `EncodingError` if the entry has a value that the format does not allow.
    public init(_ entry: LogEntry) throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        // swiftlint:disable:next optional_data_string_conversion
        let text = String(decoding: try encoder.encode(Fields(entry)), as: UTF8.self)
        // Read back, because a line that cannot be applied would still be kept forever.
        guard let line = LogLine(text), line.entry == entry else {
            throw EncodingError.invalidValue(
                entry, .init(codingPath: [], debugDescription: "The log cannot hold this entry"))
        }
        self = line
    }
}

private struct Header: Decodable {
    let version: Int
    let id: UUID
    let time: Int64
    let kind: String

    enum CodingKeys: String, CodingKey {
        case version = "v"
        case time = "at"
        case id, kind
    }
}

private struct Fields: Codable {
    enum Value: Codable {
        case number(Int)
        case text(String)
        case nothing

        init(from decoder: any Decoder) throws {
            let container = try decoder.singleValueContainer()
            if let number = try? container.decode(Int.self) {
                self = .number(number)
            } else {
                self = .text(try container.decode(String.self))
            }
        }

        func encode(to encoder: any Encoder) throws {
            var container = encoder.singleValueContainer()
            switch self {
            case .number(let number): try container.encode(number)
            case .text(let text): try container.encode(text)
            case .nothing: try container.encodeNil()
            }
        }
    }

    var version = 1
    let id: UUID
    let time: Int64
    let offset: Int
    let kind: String
    var deck, guid: String?
    var ord, rating: Int?
    var package, file: String?
    var renamed: [String: String]?
    var replacedBy: [String]?
    var key: String?
    var value: Value?

    enum CodingKeys: String, CodingKey {
        case version = "v"
        case time = "at"
        case offset = "tz"
        case id, kind, deck, guid, ord, rating, package, file, renamed, replacedBy, key, value
    }

    init(_ entry: LogEntry) {
        id = entry.id
        time = entry.moment.time
        offset = entry.moment.offset
        switch entry.event {
        case .review(let card, let grade):
            kind = "review"
            (deck, guid, ord, rating) = (card.deck, card.guid, card.number, grade.rawValue)
        case .importPackage(let hash, let name, let names):
            kind = "import"
            (package, file, renamed) = (hash, name, names.isEmpty ? nil : names)
        case .removePackage(let hash, let others):
            kind = "remove"
            (package, replacedBy) = (hash, others.isEmpty ? nil : others)
        case .setting(let setting):
            kind = "setting"
            key = setting.key
            value =
                switch setting {
                case .newCardsPerDay(let count): count.map(Value.number) ?? .nothing
                case .newCardsLimit(let limit): limit.map { .text($0.rawValue) } ?? .nothing
                case .otherSound(let sound): sound.map { .text($0.rawValue) } ?? .nothing
                case .wordField(_, let field): field.map(Value.text) ?? .nothing
                }
        }
    }

    func event(kind: String, id: UUID, time: Int64) -> LogEntry? {
        guard (-1_440...1_440).contains(offset), let event = event else { return nil }
        return LogEntry(id: id, moment: Moment(time: time, offset: offset), event: event)
    }

    private var event: LogEntry.Event? {
        switch kind {
        case "review":
            guard let deck, let guid, let ord, ord >= 0, let grade = rating.flatMap(Grade.init)
            else { return nil }
            return .review(CardID(deck: deck, guid: guid, number: ord), grade)
        case "import":
            guard let package = hash, let file else { return nil }
            return .importPackage(hash: package, file: file, renamed: renamed ?? [:])
        case "remove":
            let others = replacedBy ?? []
            guard let package = hash, others.allSatisfy(Self.isHash) else { return nil }
            return .removePackage(hash: package, replacedBy: others)
        case "setting":
            return setting.map { .setting($0) }
        default:
            return nil
        }
    }

    /// It becomes a file name, so nothing else is let through.
    private var hash: String? { package.flatMap { Self.isHash($0) ? $0 : nil } }

    private static func isHash(_ text: String) -> Bool {
        text.wholeMatch(of: /[0-9a-f]{64}/) != nil
    }

    private var setting: Setting? {
        guard let key else { return nil }
        switch (key, value) {
        case ("newCardsPerDay", nil): return .newCardsPerDay(nil)
        case ("newCardsPerDay", .number(let count)) where count >= 0:
            return .newCardsPerDay(count)
        case ("newCardsLimit", nil): return .newCardsLimit(nil)
        case ("newCardsLimit", .text(let name)):
            return NewCardsLimit(rawValue: name).map { .newCardsLimit($0) }
        case ("otherSound", nil): return .otherSound(nil)
        case ("otherSound", .text(let name)):
            return OtherSound(rawValue: name).map { .otherSound($0) }
        default: break
        }
        guard key.hasPrefix("wordField/"), let noteType = Int64(key.dropFirst(10)) else {
            return nil
        }
        switch value {
        case nil: return .wordField(noteType: noteType, nil)
        case .text(let field): return .wordField(noteType: noteType, field)
        default: return nil
        }
    }
}

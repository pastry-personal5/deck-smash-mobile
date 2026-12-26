/// What other apps' sound does during study.
public enum OtherSound: String, Sendable {
    case pause, lowerMusic, lower
    case leaveAlone = "leave"
}

/// A change to one setting. `nil` restores the default.
public enum Setting: Equatable, Sendable {
    case newCardsPerDay(Int?)
    case otherSound(OtherSound?)
    /// The field that holds the word, for one note type.
    case wordField(noteType: Int64, String?)

    /// Its name in the log.
    var key: String {
        switch self {
        case .newCardsPerDay: "newCardsPerDay"
        case .otherSound: "otherSound"
        case .wordField(let noteType, _): "wordField/\(noteType)"
        }
    }
}

public struct Settings: Equatable, Sendable {
    public private(set) var newCardsPerDay = 20
    public private(set) var otherSound = OtherSound.lowerMusic
    /// Field names by note type ID.
    public private(set) var wordFields: [Int64: String] = [:]

    public init() {}

    public func applying(_ setting: Setting) -> Settings {
        var settings = self
        settings.apply(setting)
        return settings
    }

    mutating func apply(_ setting: Setting) {
        switch setting {
        case .newCardsPerDay(let count): newCardsPerDay = count ?? Settings().newCardsPerDay
        case .otherSound(let sound): otherSound = sound ?? Settings().otherSound
        case .wordField(let noteType, let field): wordFields[noteType] = field
        }
    }
}

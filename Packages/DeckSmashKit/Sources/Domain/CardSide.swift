/// One side of a card, ready to be shown.
public struct CardSide: Equatable, Sendable {
    public enum Kind: Sendable { case question, answer }

    public struct Sound: Hashable, Sendable {
        public let file: String
        /// Comes from the question, so the answer does not play it by itself.
        public let isRepeated: Bool

        public init(file: String, isRepeated: Bool) {
            self.file = file
            self.isRepeated = isRepeated
        }
    }

    /// A whole page. The link `play:<n>` stands for the sound with that index.
    public let html: String
    /// Whether the page is dark. It is light if the deck has its own colours for light mode only.
    public let isDark: Bool
    public let sounds: [Sound]
    /// The files or addresses of its images, each once.
    public let images: [String]
    public let features: Set<CardFeature>
}

/// How the device wants cards to look.
public struct CardLook: Equatable, Sendable {
    public var isDark: Bool
    /// From 1 to 2. Anything else is moved into this range.
    public var textScale: Double
    /// The text size of answers, in percent of the deck's own.
    public var answerSize: Int

    public init(isDark: Bool = false, textScale: Double = 1, answerSize: Int = 85) {
        self.isDark = isDark
        self.textScale = textScale
        self.answerSize = answerSize
    }
}

/// Something in a card that is not shown as its author meant it, in the order it is listed.
public enum CardFeature: Int, CaseIterable, Comparable, Sendable {
    case typedAnswer, spokenText, furigana, maths, latex, imageOcclusion, tags, unknownFilter
    case brokenTemplate, longText, scripts

    public static func < (left: Self, right: Self) -> Bool { left.rawValue < right.rawValue }
}

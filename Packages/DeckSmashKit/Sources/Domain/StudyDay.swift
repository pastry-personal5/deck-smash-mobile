extension Moment {
    /// Local time in milliseconds, set back so that the study day starts at 0:00, not at 04:00.
    public var studyTime: Int64 { time + (Int64(offset) - 4 * 60) * 60_000 }
}

/// A day from 04:00 to 04:00 local time. Days are counted from 1970.
public struct StudyDay: Comparable, Hashable, Sendable {
    public let number: Int

    public init(number: Int) { self.number = number }

    public init(_ moment: Moment) { self.init(studyTime: moment.studyTime) }

    /// Rounds down, also before 1970.
    public init(studyTime: Int64) { number = Int((Double(studyTime) / 86_400_000).rounded(.down)) }

    public func advanced(by days: Int) -> StudyDay { StudyDay(number: number + days) }

    /// The days whose grades count as given today. After a flight west, or with a slightly fast
    /// clock, some are dated tomorrow. Later ones come from a wrong clock.
    public static func counted(at now: Moment) -> ClosedRange<StudyDay> {
        let today = StudyDay(now)
        return today...today.advanced(by: 1)
    }

    public static func < (left: StudyDay, right: StudyDay) -> Bool { left.number < right.number }
}

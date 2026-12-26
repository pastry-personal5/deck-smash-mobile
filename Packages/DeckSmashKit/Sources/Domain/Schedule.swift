/// When a card that was graded comes back.
public struct Schedule: Hashable, Sendable {
    public enum State: Hashable, Sendable {
        /// In steps of minutes, until this time in milliseconds since 1970.
        case learning(until: Int64)
        case review(due: StudyDay)
    }

    public let state: State
    /// The day of the first grade.
    public let started: StudyDay
    /// The day of the last grade.
    public let studied: StudyDay

    public init(state: State, started: StudyDay, studied: StudyDay) {
        self.state = state
        self.started = started
        self.studied = studied
    }
}

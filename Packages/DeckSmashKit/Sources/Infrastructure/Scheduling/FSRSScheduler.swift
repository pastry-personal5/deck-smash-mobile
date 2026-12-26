import Application
import Domain
import FSRS
import Foundation

/// FSRS-6. Raise `DatabaseTables.version` if anything here changes a schedule.
public struct FSRSScheduler: Scheduler {
    /// Written out even where they equal the library's defaults, which an update could change.
    /// Without weights, the library would use FSRS-5.
    private let fsrs = FSRS(
        parameters: FSRSParameters(
            requestRetention: 0.9, w: FSRSDefaults.defaultWv6, enableFuzz: false,
            enableShortTerm: true, learningSteps: ["1m", "10m"], relearningSteps: ["10m"]))

    public init() {}

    public func schedule(_ reviews: [Review]) throws -> Schedule? {
        guard let first = reviews.first else { return nil }
        // The library changes day at midnight UTC, so it gets study times as if they were UTC.
        var time = first.moment.studyTime
        let started = StudyDay(studyTime: time)
        var card = Card(due: Self.date(time))
        var state = Schedule.State.learning(until: first.moment.time)
        for review in reviews {
            // Local time goes back on a flight west. The library refuses that.
            time = max(time, review.moment.studyTime)
            let now = Self.date(time)
            card = try fsrs.next(card: card, now: now, grade: Self.rating(review.grade)).card
            if card.state == .review {
                let day = StudyDay(studyTime: time)
                state = .review(due: day.advanced(by: Int(card.scheduledDays)))
            } else {
                let step = Int64((card.due.timeIntervalSince(now) * 1_000).rounded())
                state = .learning(until: review.moment.time + step)
            }
        }
        return Schedule(state: state, started: started, studied: StudyDay(studyTime: time))
    }

    private static func date(_ studyTime: Int64) -> Date {
        Date(timeIntervalSince1970: Double(studyTime) / 1_000)
    }

    private static func rating(_ grade: Grade) -> Rating {
        switch grade {
        case .again: .again
        case .hard: .hard
        case .good: .good
        case .easy: .easy
        }
    }
}

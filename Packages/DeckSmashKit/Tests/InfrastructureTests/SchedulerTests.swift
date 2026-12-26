import Domain
import Foundation
import Infrastructure
import Testing

@Suite struct SchedulerTests {
    private static let minute: Int64 = 60_000
    private static let day: Int64 = 86_400_000
    /// Noon in Seoul.
    private static let start: Int64 = 1_798_254_000_000

    private func schedule(_ reviews: [(moment: Moment, grade: Grade)]) throws -> Schedule {
        let card = CardID(deck: "A", guid: "a", number: 0)
        return try #require(
            try FSRSScheduler().schedule(
                reviews.map { Review(id: UUID(), card: card, moment: $0.moment, grade: $0.grade) }))
    }

    /// Grades at these times after the start, in Seoul.
    private func schedule(_ reviews: [(Int64, Grade)]) throws -> Schedule {
        try schedule(reviews.map { (Moment(time: Self.start + $0.0, offset: 540), $0.1) })
    }

    @Test func nothingWithoutReviews() throws {
        #expect(try FSRSScheduler().schedule([]) == nil)
    }

    /// An updated library that changes any due date fails here. Both devices must then change
    /// together, and `DatabaseTables.version` must rise.
    @Test func everyCardAndGrade() throws {
        enum Wait: Equatable {
            case minutes(Int64)
            case days(Int)
        }
        struct Row {
            let before: [(Int64, Grade)]
            let time: Int64
            let waits: [Wait]
        }
        let table = [
            Row(before: [], time: 0, waits: [.minutes(1), .minutes(6), .minutes(10), .days(8)]),
            Row(
                before: [(0, .again)], time: Self.minute,
                waits: [.minutes(1), .minutes(6), .minutes(10), .days(1)]),
            Row(
                before: [(0, .good)], time: 10 * Self.minute,
                waits: [.minutes(1), .minutes(6), .days(2), .days(4)]),
            Row(
                before: [(0, .easy)], time: 8 * Self.day,
                waits: [.minutes(10), .days(27), .days(39), .days(66)]),
            Row(
                before: [(0, .easy), (8 * Self.day, .again)],
                time: 8 * Self.day + 10 * Self.minute,
                waits: [.minutes(10), .minutes(15), .days(1), .days(2)]),
        ]
        for row in table {
            let waits = try [Grade.again, .hard, .good, .easy].map { grade -> Wait in
                let schedule = try schedule(row.before + [(row.time, grade)])
                let day = StudyDay(Moment(time: Self.start + row.time, offset: 540))
                #expect(schedule.studied == day)
                #expect(schedule.started == StudyDay(Moment(time: Self.start, offset: 540)))
                return switch schedule.state {
                case .learning(let until): .minutes((until - Self.start - row.time) / Self.minute)
                case .review(let due): .days(due.number - day.number)
                }
            }
            #expect(waits == row.waits, "after \(row.before)")
        }
    }

    /// Local time goes back 14 hours, so the second grade counts as given on the first one's day.
    @Test func flightWest() throws {
        let first = (Moment(time: Self.start, offset: 540), Grade.good)
        let later = Self.start + 3 * 60 * Self.minute
        let flown = try schedule([first, (Moment(time: later, offset: -480), .good)])
        let stayed = try schedule([first, (Moment(time: later, offset: 540), .good)])
        #expect(flown == stayed)
        let step = try schedule([first, (Moment(time: later, offset: -480), .again)])
        #expect(step.state == .learning(until: later + Self.minute))
    }

    /// At 09:00 in Seoul, the day changes in UTC, but not here.
    @Test func localDaysNotUTCDays() throws {
        let hour = 60 * Self.minute
        func schedule(_ hours: [Int64]) throws -> Schedule {
            try self.schedule(hours.map { ($0 * hour, .good) })
        }
        // 10:00 on five days, then 08:00 or noon the next day.
        let history = (0..<5).map { Int64($0) * 24 - 2 }
        #expect(try schedule(history + [5 * 24 - 4]) == schedule(history + [5 * 24]))
        // 08:00 and 10:00 on one day are the same as noon and 13:00.
        #expect(try schedule([-4, -2]) == schedule([0, 1]))
    }

    @Test func randomHistories() throws {
        var random = SystemRandomNumberGenerator()
        let gaps = [0, 1, Self.minute, 10 * Self.minute, Self.day, 9 * Self.day, 3_650 * Self.day]
        for _ in 0..<200 {
            var time = Int64.random(in: 0...Self.start, using: &random)
            var reviews: [(moment: Moment, grade: Grade)] = []
            for _ in 0..<30 {
                time += gaps.randomElement(using: &random)!
                let offset = Int.random(in: -1_440...1_440, using: &random)
                let grade = Grade(rawValue: .random(in: 1...4, using: &random))!
                reviews.append((Moment(time: time, offset: offset), grade))
            }
            let schedule = try schedule(reviews)
            switch schedule.state {
            case .learning(let until):
                #expect((Self.minute...15 * Self.minute).contains(until - time), "\(reviews)")
            case .review(let due): #expect(due > schedule.studied, "\(reviews)")
            }
        }
    }
}

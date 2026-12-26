import Domain
import Foundation
import Testing

@testable import DeckSmash

@MainActor @Suite struct ReminderPlanTests {
    private static let seoul = "Asia/Seoul"
    private static let newYork = "America/New_York"

    private func calendar(_ zone: String) throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: zone))
        return calendar
    }

    private func date(_ text: String, _ zone: String = seoul) throws -> Date {
        try Date.ISO8601FormatStyle(timeZone: #require(TimeZone(identifier: zone)))
            .year().month().day().dateTimeSeparator(.space).time(includingFractionalSeconds: false)
            .parse(text)
    }

    /// The reminders as "month-day hour:minute". `first` counts from the study day of `now`.
    private func reminders(
        at now: String, _ zone: String = seoul, time: (Int, Int), first: Int? = 0,
        expiry: String? = nil
    ) throws -> [String] {
        let calendar = try calendar(zone)
        let now = try date(now, zone)
        let plan = ReminderPlan.notifications(
            at: now, calendar: calendar, minutes: time.0 * 60 + time.1,
            firstDay: first.map {
                StudyDay(Moment(now, in: calendar.timeZone)).advanced(by: $0)
            }, expiry: try expiry.map { try date($0, zone) })
        #expect(Set(plan.map(\.id)).count == plan.count)
        return plan.compactMap {
            guard case .clock(let parts) = $0.time else { return nil }
            #expect($0.title == "Time to study" && $0.text == "Your cards are ready.")
            return String(
                format: "%d-%d %02d:%02d", parts.month ?? 0, parts.day ?? 0, parts.hour ?? 0,
                parts.minute ?? 0)
        }
    }

    @Test func oneADayFromTheFirstDayUntilExpiry() throws {
        let end = "2027-01-03 08:00:00"
        // Today's time is still to come.
        #expect(
            try reminders(at: "2026-12-30 07:59:00", time: (8, 0), expiry: end)
                == ["12-30 08:00", "12-31 08:00", "1-1 08:00", "1-2 08:00"])
        // It is now or has passed.
        #expect(
            try reminders(at: "2026-12-30 08:00:00", time: (8, 0), expiry: end).first
                == "12-31 08:00")
        // This deck is done for today, or for longer.
        #expect(
            try reminders(at: "2026-12-30 07:00:00", time: (8, 0), first: 1, expiry: end).first
                == "12-31 08:00")
        #expect(
            try reminders(at: "2026-12-30 07:00:00", time: (8, 0), first: 3, expiry: end)
                == ["1-2 08:00"])
        #expect(try reminders(at: "2026-12-30 07:00:00", time: (8, 0), first: nil).isEmpty)
        // The last one can come just before expiry.
        #expect(
            try reminders(at: "2026-12-30 07:00:00", time: (7, 59), expiry: end).last
                == "1-3 07:59")
    }

    /// Before 04:00, it is still the study day before.
    @Test func studyDaysStartAtFour() throws {
        let noon = "2026-12-30 12:00:00"
        let end = "2027-01-02 12:00:00"
        #expect(try reminders(at: noon, time: (3, 59), expiry: end).first == "12-31 03:59")
        #expect(try reminders(at: noon, time: (3, 59), first: 1, expiry: end).first == "1-1 03:59")
        #expect(try reminders(at: noon, time: (4, 0), first: 1, expiry: end).first == "12-31 04:00")
        // Done after midnight, so the next cards come at 04:00.
        let night = "2026-12-30 01:00:00"
        #expect(
            try reminders(at: night, time: (3, 0), first: 1, expiry: end).first == "12-31 03:00")
        #expect(
            try reminders(at: night, time: (8, 0), first: 1, expiry: end).first == "12-30 08:00")
    }

    @Test func limits() throws {
        let now = "2026-12-01 12:00:00"
        let unknown = try reminders(at: now, time: (8, 0))
        #expect(unknown.count == 7 && unknown.last == "12-8 08:00")
        let distant = try reminders(at: now, time: (8, 0), expiry: "2027-11-01 12:00:00")
        #expect(distant.count == 30 && distant.last == "12-31 08:00")
    }

    @Test func summerTime() throws {
        // 02:30 does not exist on 14 March 2027.
        let spring = try reminders(at: "2027-03-12 12:00:00", Self.newYork, time: (2, 30))
        #expect(spring.prefix(3) == ["3-13 02:30", "3-14 03:00", "3-15 02:30"])
        // 01:30 comes twice on 7 November 2027.
        let autumn = try reminders(at: "2027-11-05 12:00:00", Self.newYork, time: (1, 30))
        #expect(autumn.prefix(3) == ["11-6 01:30", "11-7 01:30", "11-8 01:30"])
        #expect(
            try reminders(at: "2027-03-12 12:00:00", Self.newYork, time: (8, 0)).count == 7)
    }

    @Test func warning() throws {
        let expiry = try date("2027-01-03 01:52:00")
        let time = expiry.addingTimeInterval(-48 * 3_600)
        let calendar = try calendar(Self.seoul)
        func plan(
            _ now: Date, minutes: Int? = nil, first: StudyDay? = nil, expiry: Date?
        ) -> [PlannedNotification] {
            ReminderPlan.notifications(
                at: now, calendar: calendar, minutes: minutes, firstDay: first, expiry: expiry)
        }
        // With the reminder off, and with it on but no cards.
        for minutes in [nil, 480] {
            let planned = plan(time.addingTimeInterval(-1), minutes: minutes, expiry: expiry)
            #expect(planned.map(\.time) == [.instant(time)])
            #expect(planned.first?.text.contains(Words.dayAndTime(expiry)) == true)
        }
        #expect(plan(time, expiry: expiry).isEmpty)
        #expect(plan(time.addingTimeInterval(-1), expiry: nil).isEmpty)
        let today = StudyDay(number: 0)
        let both = plan(time.addingTimeInterval(-1), minutes: 480, first: today, expiry: expiry)
        #expect(both.count == 3)
        // On the last day, Problems still shows it.
        let late = expiry.addingTimeInterval(-3_600)
        #expect(plan(late, minutes: 480, first: today, expiry: expiry).isEmpty)
        let app = AppModel(open: { throw CancellationError() }, startFresh: {}, expiry: expiry)
        #expect(app.hasProblems(at: late))
    }
}

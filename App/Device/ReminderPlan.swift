import Domain
import Foundation

/// A notification for iOS to show later.
struct PlannedNotification: Equatable {
    enum Time: Equatable {
        /// By the clock of the device, wherever it is then.
        case clock(DateComponents)
        /// The same instant everywhere.
        case instant(Date)
    }

    /// Planning the same one again replaces it.
    let id: String
    let time: Time
    let title, text: String
}

/// All notifications to plan. iOS runs no code when one appears, so everything is decided before.
@MainActor
enum ReminderPlan {
    /// No reminders without `minutes`, after midnight, or without a `firstDay` that has cards.
    static func notifications(
        at now: Date, calendar: Calendar, minutes: Int?, firstDay: StudyDay?, expiry: Date?
    ) -> [PlannedNotification] {
        var planned: [PlannedNotification] = []
        if let minutes, let firstDay {
            planned = reminders(
                at: now, calendar: calendar, minutes: minutes, firstDay: firstDay, expiry: expiry)
        }
        if let expiry {
            let time = expiry.addingTimeInterval(-AppExpiry.warning)
            let words = Words.expiryWarning(expiry)
            if time > now {
                planned.append(
                    PlannedNotification(
                        id: "expiry", time: .instant(time), title: words.title, text: words.advice))
            }
        }
        return planned
    }

    private static func reminders(
        at now: Date, calendar: Calendar, minutes: Int, firstDay: StudyDay, expiry: Date?
    ) -> [PlannedNotification] {
        // Without a known expiry, the app could stop opening after a week. iOS keeps 64 at most.
        let days = expiry == nil ? 7 : 30
        guard let last = calendar.date(byAdding: .day, value: days, to: now) else { return [] }
        return (0...days).compactMap { day in
            guard let date = calendar.date(byAdding: .day, value: day, to: now),
                // Later if summer time skips it, and the first if it comes twice.
                let time = calendar.date(
                    bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: date),
                time > now, time <= last, expiry.map({ time < $0 }) ?? true,
                StudyDay(Moment(time, in: calendar.timeZone)) >= firstDay
            else { return nil }
            // Without the year, which would depend on the kind of calendar.
            let parts = calendar.dateComponents([.month, .day, .hour, .minute], from: time)
            return PlannedNotification(
                id: "reminder-\(parts.month ?? 0)-\(parts.day ?? 0)", time: .clock(parts),
                title: Words.reminder.title, text: Words.reminder.advice)
        }
    }
}

import Application
import Domain
import Foundation
import Observation

/// The daily reminder, and planning it together with the warning before the app expires. Each
/// device keeps its own switch and time.
@MainActor @Observable
final class ReminderModel {
    private static let onKey = "reminder"
    private static let minutesKey = "reminderMinutes"

    private(set) var isOn: Bool
    /// After midnight. A `Date` would move with the time zone.
    private(set) var minutes: Int
    /// Nothing until iOS was asked for the first time.
    private var isAllowed: Bool?
    private var isAsking = false

    @ObservationIgnored var browse: BrowseLibrary?
    @ObservationIgnored var expiry: Date?
    private let centre: NotificationCentre
    private let defaults: UserDefaults
    private var isRequested = false
    private var running: Task<Void, Never>?

    init(centre: NotificationCentre = .none, defaults: UserDefaults = .standard) {
        self.centre = centre
        self.defaults = defaults
        isOn = defaults.bool(forKey: Self.onKey)
        minutes = defaults.object(forKey: Self.minutesKey) as? Int ?? 8 * 60
    }

    /// Whether the reminder is on but iOS does not show it.
    var needsPermission: Bool { isOn && !isAsking && isAllowed == false }

    /// The time on a day in GMT, which has no summer time.
    static func date(minutes: Int) -> Date {
        Date(timeIntervalSinceReferenceDate: Double(minutes) * 60)
    }

    /// The only place that asks for permission.
    func turn(on isOn: Bool) async {
        self.isOn = isOn
        defaults.set(isOn, forKey: Self.onKey)
        if isOn {
            isAsking = true
            isAllowed = await centre.ask()
            isAsking = false
        }
        replace()
    }

    func choose(minutes: Int) {
        self.minutes = minutes
        defaults.set(minutes, forKey: Self.minutesKey)
        replace()
    }

    /// The user can change it in iOS at any time.
    func loadPermission() async { isAllowed = await centre.isAllowed() }

    /// Plans everything again, or once more after the run that may have used old settings.
    func replace() {
        isRequested = true
        if running == nil { running = Task { await run() } }
    }

    func finish() async { await running?.value }

    private func run() async {
        while isRequested {
            isRequested = false
            await replaceAll()
        }
        running = nil
    }

    private func replaceAll() async {
        await loadPermission()
        var planned: [PlannedNotification] = []
        if isAllowed == true {
            var firstDay: StudyDay?
            if isOn {
                // If the decks cannot be read, the old plan is better than none.
                guard let browse else { return }
                do { firstDay = try await browse.firstStudyDay(at: .now) } catch { return }
            }
            planned = ReminderPlan.notifications(
                at: .now, calendar: .current, minutes: isOn ? minutes : nil, firstDay: firstDay,
                expiry: expiry)
        }
        // Added first, so that nothing is lost if iOS stops the app halfway.
        for notification in planned { await centre.add(notification) }
        let ids = Set(planned.map(\.id))
        centre.remove(await centre.pending().filter { !ids.contains($0) })
    }
}

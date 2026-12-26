import UserNotifications

/// What the app needs from iOS notifications.
@MainActor
struct NotificationCentre {
    var isAllowed: () async -> Bool
    /// iOS shows its question only the first time.
    var ask: () async -> Bool
    var pending: () async -> [String]
    var add: (PlannedNotification) async -> Void
    var remove: ([String]) -> Void

    /// For tests of other parts.
    static let none = NotificationCentre(
        isAllowed: { false }, ask: { false }, pending: { [] }, add: { _ in }, remove: { _ in })

    static let iOS = NotificationCentre(
        isAllowed: {
            await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
                == .authorized
        },
        ask: {
            (try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound])) ?? false
        },
        pending: {
            await UNUserNotificationCenter.current().pendingNotificationRequests()
                .map(\.identifier)
        },
        // Fails only without permission, which the next replacement finds out.
        add: { try? await UNUserNotificationCenter.current().add(request(for: $0)) },
        remove: {
            UNUserNotificationCenter.current().removePendingNotificationRequests(
                withIdentifiers: $0)
        })

    static func request(for planned: PlannedNotification) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = planned.title
        content.body = planned.text
        content.sound = .default
        let trigger: UNNotificationTrigger =
            switch planned.time {
            case .clock(let parts):
                UNCalendarNotificationTrigger(dateMatching: parts, repeats: false)
            case .instant(let date):
                // iOS refuses 0.
                UNTimeIntervalNotificationTrigger(
                    timeInterval: max(1, date.timeIntervalSinceNow), repeats: false)
            }
        return UNNotificationRequest(identifier: planned.id, content: content, trigger: trigger)
    }
}

/// Without `willPresent`, iOS shows nothing while the app is open. Without any delegate, it would.
final class SilenceWhileOpen: NSObject, UNUserNotificationCenterDelegate {}

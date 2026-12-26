import UIKit

/// Asks iOS not to suspend the app until this ends.
@MainActor
final class BackgroundTime {
    private var task = UIBackgroundTaskIdentifier.invalid

    init(_ name: String, onExpiration: @escaping @MainActor () -> Void = {}) {
        task = UIApplication.shared.beginBackgroundTask(withName: name) { [weak self] in
            onExpiration()
            // iOS closes the app if this comes late.
            self?.end()
        }
    }

    func end() {
        guard task != .invalid else { return }
        UIApplication.shared.endBackgroundTask(task)
        task = .invalid
    }
}

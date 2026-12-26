import Domain

public struct ChangeSetting: Sendable {
    private let store: any Store
    private let journal: Journal

    public init(store: any Store, journal: Journal) {
        self.store = store
        self.journal = journal
    }

    @concurrent
    public func settings() async throws -> Settings {
        try store.read { LogState(try $0.changes()).settings }
    }

    /// Records nothing if the value is already in force, because entries stay in the log forever.
    @concurrent
    public func change(_ setting: Setting, at moment: Moment) async throws {
        let settings = try await settings()
        guard settings.applying(setting) != settings else { return }
        try await journal.record([.setting(setting)], at: moment)
    }
}

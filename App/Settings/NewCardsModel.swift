import Application
import Domain
import Observation

/// The daily limit, what it counts, and what the user is typing.
@MainActor @Observable
final class NewCardsModel {
    /// The value in force.
    private(set) var limit = Settings().newCardsPerDay
    private(set) var text = "\(Settings().newCardsPerDay)"
    private(set) var counting = Settings().newCardsLimit
    /// While a choice is being saved.
    private(set) var isChoosing = false
    /// Whether the user is typing. Until that ends, nothing is saved or replaced.
    private var isEditing = false
    /// So that a load that began before a save does not bring the old value back.
    private var saves = 0

    @ObservationIgnored var setting: ChangeSetting?
    @ObservationIgnored var onSaved: () -> Void = {}
    @ObservationIgnored var onNotSaved: () -> Void = {}

    /// Also after a sync, because another device can have changed it.
    func load() async {
        let before = saves
        guard let settings = try? await setting?.settings(), before == saves else { return }
        limit = settings.newCardsPerDay
        counting = settings.newCardsLimit
        if !isEditing { text = "\(limit)" }
    }

    func choose(_ new: NewCardsLimit) async {
        guard let setting, !isChoosing, new != counting else { return }
        isChoosing = true
        defer { isChoosing = false }
        // Before waiting, because a sync can hold up the save.
        let old = counting
        counting = new
        saves += 1
        do {
            try await setting.change(.newCardsLimit(new), at: .now)
            saves += 1
            // A load can have brought the old one back meanwhile.
            counting = new
            onSaved()
        } catch {
            counting = old
            onNotSaved()
        }
    }

    /// Three digits at most. Nothing is saved yet, because every entry stays in the log forever.
    func type(_ new: String) {
        guard new != text else { return }
        isEditing = true
        text = String(new.filter { "0"..."9" ~= $0 }.prefix(3))
    }

    /// When the user is done, closes the screen or leaves the app. An empty field changes nothing.
    func save(at moment: Moment = .now) async {
        guard isEditing else { return }
        // Before waiting, so that a second call saves nothing.
        isEditing = false
        let old = limit
        let new = Int(text) ?? old
        text = "\(new)"
        guard new != old, let setting else { return }
        limit = new
        saves += 1
        do {
            try await setting.change(.newCardsPerDay(new), at: moment)
            saves += 1
            // Settings can have loaded the old value meanwhile.
            await load()
            onSaved()
        } catch {
            if limit == new { limit = old }
            if !isEditing { text = "\(limit)" }
            onNotSaved()
        }
    }
}

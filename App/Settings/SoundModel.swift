import Application
import Domain
import Observation

@MainActor @Observable
final class SoundModel {
    private(set) var choice = Settings().otherSound
    private(set) var isSaving = false
    private var revision = 0
    @ObservationIgnored var setting: ChangeSetting?
    @ObservationIgnored var onSaved: () -> Void = {}
    @ObservationIgnored var onNotSaved: () -> Void = {}

    func load() async {
        guard let setting, !isSaving else { return }
        revision += 1
        let started = revision
        if let settings = try? await setting.settings(), started == revision {
            choice = settings.otherSound
        }
    }

    func choose(_ value: OtherSound) async {
        guard let setting, !isSaving, choice != value else { return }
        revision += 1
        let started = revision
        isSaving = true
        // Before waiting, because a sync can hold up the save and the user can go back to the card.
        let old = choice
        choice = value
        do {
            try await setting.change(.otherSound(value), at: .now)
            guard started == revision else { return }
            isSaving = false
            onSaved()
        } catch {
            guard started == revision else { return }
            choice = old
            isSaving = false
            onNotSaved()
        }
        await load()
    }

    func disconnect() {
        revision += 1
        setting = nil
        choice = Settings().otherSound
        isSaving = false
    }
}

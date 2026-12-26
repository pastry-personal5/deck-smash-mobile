import Application
import Domain
import Observation

@MainActor @Observable
final class AskAIModel {
    private(set) var types: [BrowseLibrary.WordFields] = []
    private(set) var wordFields: [Int64: String] = [:]
    private(set) var isSaving = false
    private var revision = 0

    @ObservationIgnored var browse: BrowseLibrary?
    @ObservationIgnored var setting: ChangeSetting?
    @ObservationIgnored var onSaved: () -> Void = {}
    @ObservationIgnored var onNotSaved: () -> Void = {}

    func load() async {
        guard let browse, let setting, !isSaving else { return }
        revision += 1
        let started = revision
        async let types = try? browse.noteTypes()
        async let settings = try? setting.settings()
        let (typesResult, settingsResult) = await (types, settings)
        guard started == revision else { return }
        if let typesResult { self.types = typesResult }
        if let settingsResult { wordFields = settingsResult.wordFields }
    }

    func field(for type: BrowseLibrary.WordFields) -> String? {
        type.field(chosen: wordFields[type.id])
    }

    func choose(_ field: String, for type: BrowseLibrary.WordFields, at now: Moment = .now) async {
        guard let setting, !isSaving, type.fields.contains(field), self.field(for: type) != field
        else { return }
        revision += 1
        let started = revision
        isSaving = true
        let old = wordFields[type.id]
        wordFields[type.id] = field
        do {
            try await setting.change(.wordField(noteType: type.id, field), at: now)
            guard started == revision else { return }
            isSaving = false
            await load()
            onSaved()
        } catch {
            guard started == revision else { return }
            wordFields[type.id] = old
            isSaving = false
            onNotSaved()
        }
    }

    func disconnect() {
        revision += 1
        browse = nil
        setting = nil
        types = []
        wordFields = [:]
        isSaving = false
    }
}

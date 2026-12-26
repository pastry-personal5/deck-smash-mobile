import Application
import Domain
import Testing

@Suite struct ChangeSettingTests {
    @Test func recordsOnlyRealChanges() async throws {
        let library = try TestLibrary()
        let journal = try await library.openJournal()
        let change = ChangeSetting(store: library.store, journal: journal)
        #expect(try await change.settings().newCardsPerDay == 20)
        // The default is in force without an entry.
        for (index, count) in [20, 0, 0, 999, 999, 20].enumerated() {
            try await change.change(.newCardsPerDay(count), at: moment(Int64(index)))
            #expect(try await change.settings().newCardsPerDay == count)
        }
        #expect(try library.store.read { try $0.changes() }.count == 3)
    }
}

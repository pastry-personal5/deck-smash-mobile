import Domain
import Foundation
import Testing

@Suite struct SettingsTests {
    private func settings(_ changes: (time: Int64, Setting)...) -> Settings {
        LogState(
            changes.map {
                LogEntry(moment: Moment(time: $0.time, offset: 0), event: .setting($0.1))
            }
            .shuffled()
        ).settings
    }

    @Test func startsWithTheDefaults() {
        let settings = settings()
        #expect(settings.newCardsPerDay == 20)
        #expect(settings.newCardsLimit == .perDeck)
        #expect(settings.otherSound == .lowerMusic)
        #expect(settings.wordFields.isEmpty)
    }

    @Test func latestChangeWinsForEachKey() {
        let settings = settings(
            (1, .newCardsPerDay(5)), (3, .newCardsPerDay(7)), (2, .newCardsPerDay(6)),
            (2, .otherSound(.pause)), (1, .wordField(noteType: 1, "Word")),
            (2, .wordField(noteType: 2, "Front")))
        #expect(settings.newCardsPerDay == 7)
        #expect(settings.otherSound == .pause)
        #expect(settings.wordFields == [1: "Word", 2: "Front"])
    }

    @Test func removingASettingRestoresTheDefault() {
        let settings = settings(
            (1, .newCardsPerDay(5)), (2, .newCardsPerDay(nil)),
            (1, .newCardsLimit(.allDecks)), (2, .newCardsLimit(nil)),
            (1, .wordField(noteType: 1, "Word")), (2, .wordField(noteType: 1, nil)))
        #expect(settings == Settings())
    }

    @Test func applyingChangesACopy() {
        let settings = Settings().applying(.newCardsPerDay(0))
        #expect(settings.newCardsPerDay == 0 && Settings().newCardsPerDay == 20)
        #expect(settings.applying(.newCardsPerDay(nil)) == Settings())
    }
}

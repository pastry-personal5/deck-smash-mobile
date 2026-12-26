import Domain
import Testing

@testable import DeckSmash

@MainActor @Suite struct SoundModelTests {
    @Test func savesAndRetries() async throws {
        let sample = try await SampleDeck()
        let app = AppModel(open: { sample.services }, startFresh: {})
        await app.start()
        #expect(app.sound.choice == .lowerMusic)
        await app.sound.choose(.pause)
        let reopened = AppModel(open: { try await sample.reopen() }, startFresh: {})
        await reopened.start()
        #expect(reopened.sound.choice == .pause)
        try sample.lock(true)
        await app.sound.choose(.lower)
        #expect(app.sound.choice == .pause)
        #expect(app.unsaved == .setting)
        try sample.lock(false)
        await app.sound.choose(.lower)
        #expect(app.sound.choice == .lower)
    }
    @Test func appliesBeforeTheSaveEnds() async throws {
        let sample = try await SampleDeck()
        let app = AppModel(open: { sample.services }, startFresh: {})
        await app.start()
        try sample.lock(true)
        let saving = Task.immediate { await app.sound.choose(.pause) }
        #expect(app.sound.choice == .pause)
        await saving.value
        #expect(app.sound.choice == .lowerMusic)
        #expect(app.unsaved == .setting)
        try sample.lock(false)
    }
}

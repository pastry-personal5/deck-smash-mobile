import Domain
import Testing

@testable import DeckSmash

@MainActor @Suite struct AskAIModelTests {
    @Test func updatesAFieldAndRestoresItIfSavingFails() async throws {
        let sample = try await SampleDeck()
        let app = AppModel(open: { sample.services }, startFresh: {})
        await app.start()
        let model = app.askAI
        await model.load()
        let type = try #require(model.types.first { $0.fields.count > 1 })
        let first = try #require(type.fields.first)
        let second = type.fields[1]
        #expect(model.field(for: type) == first)
        await model.choose(second, for: type)
        #expect(model.field(for: type) == second)
        #expect(try await sample.services.changeSetting.settings().wordFields[type.id] == second)

        try sample.lock(true)
        await model.choose(first, for: type)
        #expect(model.field(for: type) == second)
        #expect(app.unsaved == .setting)
        try sample.lock(false)
    }
}

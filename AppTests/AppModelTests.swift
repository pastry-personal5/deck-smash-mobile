import Application
import Domain
import Foundation
import Infrastructure
import Testing

@testable import DeckSmash

@MainActor @Suite struct AppModelTests {
    @Test func startsWithAnEmptyLibrary() async {
        let folder = URL.temporaryDirectory.appending(path: "test-\(UUID().uuidString)")
        defer { try? FileManager.default.removeItem(at: folder) }
        let model = AppModel(open: { try await Services.open(in: folder) }, startFresh: {})
        await model.start()
        #expect(model.state == .ready)
        #expect(model.decks.isEmpty)
    }

    @Test func homeLoadsItsNumbersAgain() async throws {
        let sample = try await SampleDeck()
        let model = AppModel(open: { sample.services }, startFresh: {})
        await model.start()
        #expect(model.decks.map(\.numbers.new) == [12, 10, 8])
        #expect(model.decks.allSatisfy { $0.numbers.learning == 0 && $0.numbers.due == 0 })
        let url = try #require(Bundle(for: SampleDeck.self).resourceURL)
            .appending(path: "Decks/legacy1.apkg")
        let file = try await sample.services.importDeck.read(url)
        try await sample.services.importDeck.save([file], renames: [:], at: .now)
        #expect(model.decks.count == 3)
        await model.loadDecks()
        #expect(model.decks.count == 5)
    }

    @Test func eachProblemHasItsScreen() {
        #expect(StartupProblem(StoreError.damaged) == .damaged)
        #expect(StartupProblem(StoreError.madeByNewerApp) == .madeByNewerApp)
        #expect(StartupProblem(StoreError.full) == .full)
        #expect(StartupProblem(DeckFileError.notEnoughSpace(needed: 1)) == .full)
        #expect(StartupProblem(CocoaError(.fileWriteOutOfSpace)) == .full)
        #expect(StartupProblem(StoreError.unavailable("")) == .other)
        #expect(StartupProblem(CocoaError(.fileReadNoPermission)) == .other)
    }

    @Test func freshStartKeepsTheDamagedData() async throws {
        let parent = URL.temporaryDirectory.appending(path: "test-\(UUID().uuidString)")
        let folder = parent.appending(path: "Data")
        defer { try? FileManager.default.removeItem(at: parent) }
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let damage = Data(repeating: 7, count: 5_000)
        try damage.write(to: folder.appending(path: "database.sqlite"))

        let model = AppModel(
            open: { try await Services.open(in: folder) },
            startFresh: { try DataFolder(folder).startFresh() })
        await model.start()
        #expect(model.state == .failed(.damaged))
        await model.startOver()
        #expect(model.state == .ready)

        let folders = try FileManager.default.contentsOfDirectory(atPath: parent.path)
        let old = try #require(folders.first { $0 != "Data" })
        #expect(try Data(contentsOf: parent.appending(path: "\(old)/database.sqlite")) == damage)
    }
}

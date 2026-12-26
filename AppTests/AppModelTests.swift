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
